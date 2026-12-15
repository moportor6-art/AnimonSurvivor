extends RefCounted
## Meta-progresión guardada entre partidas (user://meta.json): dinero, tienda permanente,
## logros originales de LumenTale (data/logros.json), desbloqueos y Animonpedia.
## Script con datos estáticos (sin autoload) para que llegue por parche.

const RUTA := "user://meta.json"

static var datos := {}
static var defs := {}
static var logros_def: Array = []
static var _cargado := false
static var nuevos: Array = []  # logros conseguidos y aún no mostrados

static func _asegurar() -> void:
	if _cargado:
		return
	_cargado = true
	defs = JSON.parse_string(FileAccess.get_file_as_string("res://data/meta.json"))
	logros_def = JSON.parse_string(FileAccess.get_file_as_string("res://data/logros.json"))["logros"]
	datos = {}
	if FileAccess.file_exists(RUTA):
		var d = JSON.parse_string(FileAccess.get_file_as_string(RUTA))
		if d is Dictionary:
			datos = d
	for k in ["dinero"]:
		if not datos.has(k):
			datos[k] = 0
	for k in ["tienda", "contadores", "logros", "especies"]:
		if not datos.has(k):
			datos[k] = {}

static func guardar() -> void:
	_asegurar()
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(datos))

static func reiniciar() -> void:
	datos = {}
	_cargado = false
	if FileAccess.file_exists(RUTA):
		DirAccess.remove_absolute(RUTA)
	_asegurar()

## 1.1 (desarrollador): borra TODO el avance (dinero, tienda, logros, personajes, misiones, desafíos, historia,
## afecto, Aniespacio y partidas guardadas). No toca las opciones (gráficos, sonido, controles, HUD, menú).
static func borrar_todo() -> void:
	reiniciar()
	nuevos = []
	var G = load("res://scripts/meta/guardado.gd")
	for n in range(1, 10):
		G.borrar(n)
	G.cargar_al_iniciar = {}
	G.extras_elegidos = []
	G.ranura_activa = 1
	var C = load("res://scripts/meta/contratos.gd")
	C.defs = {}
	C.personaje = "trey"
	C.desafio = ""
	var H = load("res://scripts/historia/historia.gd")
	H.combate = {}
	H.resultado = ""
	Data.starter = "cadedro"

## 1.1 (desarrollador): con esto activo todos los personajes y Animon iniciales quedan desbloqueados
static func dev_todo() -> bool:
	_asegurar()
	return bool(datos.get("dev_todo", false))

static func dev_poner_todo(b: bool) -> void:
	_asegurar()
	datos["dev_todo"] = b
	guardar()

# ---------------------------------------------------------------- dinero y tienda
static func dinero() -> int:
	_asegurar()
	return int(datos["dinero"])

static func sumar_dinero(n: int) -> void:
	_asegurar()
	datos["dinero"] = dinero() + n

static func tienda() -> Array:
	_asegurar()
	return defs["tienda"]

static func def_tienda(id: String) -> Dictionary:
	for t in tienda():
		if t["id"] == id:
			return t
	return {}

static func nivel(id: String) -> int:
	_asegurar()
	return int(datos["tienda"].get(id, 0))

static func coste(id: String) -> int:
	var t := def_tienda(id)
	return int(round(float(t["coste"]) * pow(float(t["crece"]), nivel(id))))

static func puede_comprar(id: String) -> bool:
	var t := def_tienda(id)
	return not t.is_empty() and nivel(id) < int(t["max"]) and dinero() >= coste(id)

static func comprar(id: String) -> bool:
	if not puede_comprar(id):
		return false
	datos["dinero"] = dinero() - coste(id)
	datos["tienda"][id] = nivel(id) + 1
	guardar()
	return true

## Multiplicador de una mejora (1 + nivel·valor). "dano" y "dinero" suman además los bonos de la Animonpedia.
static func bono(id: String) -> float:
	var t := def_tienda(id)
	var b := 1.0
	if not t.is_empty():
		b += nivel(id) * float(t["valor"])
	var A: Dictionary = defs["animonpedia"]
	if id == "dano":
		b += especies_registradas() * float(A["dano_por_especie"])
	elif id == "dinero":
		b += estrellas() * float(A["dinero_por_estrella"])
	return b

static func extra(id: String) -> int:
	var t := def_tienda(id)
	return nivel(id) * int(t.get("valor", 0)) if not t.is_empty() else 0

# ---------------------------------------------------------------- afecto (1.0, BaseAffection del original)
## Puntos de afecto de una especie: suben al pelear juntos (minutos en el equipo y victorias)
static func afecto(id: String) -> int:
	_asegurar()
	return int(datos.get("afecto", {}).get(id, 0))

## Nivel de afecto 0-5 (balance.json > afecto > umbrales)
static func nivel_afecto(id: String) -> int:
	var u: Array = Config.g("afecto", "umbrales", [10, 40, 90, 160, 250])
	var p := afecto(id)
	var n := 0
	for x in u:
		if p >= int(x):
			n += 1
	return n

static func sumar_afecto(id: String, n: int) -> int:
	_asegurar()
	if not datos.has("afecto"):
		datos["afecto"] = {}
	var antes := nivel_afecto(id)
	datos["afecto"][id] = afecto(id) + n
	return nivel_afecto(id) - antes

# ---------------------------------------------------------------- contadores, Animonpedia
static func contador(k: String) -> int:
	_asegurar()
	return int(datos["contadores"].get(k, 0))

static func sumar(k: String, n := 1) -> void:
	_asegurar()
	datos["contadores"][k] = contador(k) + n

static func maximo(k: String, v: int) -> void:
	_asegurar()
	datos["contadores"][k] = max(contador(k), v)

static func especie(id: String) -> Dictionary:
	_asegurar()
	if not datos["especies"].has(id):
		datos["especies"][id] = {"vistos": 0, "derrotados": 0, "capturados": 0}
	return datos["especies"][id]

static func registrado(id: String) -> bool:
	_asegurar()
	var e: Dictionary = datos["especies"].get(id, {})
	return int(e.get("vistos", 0)) + int(e.get("derrotados", 0)) + int(e.get("capturados", 0)) > 0

static func ver(id: String) -> void:
	var e := especie(id)
	e["vistos"] = int(e["vistos"]) + 1

static func registrar_derrota(id: String) -> void:
	var e := especie(id)
	e["derrotados"] = int(e["derrotados"]) + 1
	if int(e["vistos"]) == 0:
		e["vistos"] = 1

## contar=false: especie conseguida sin captura (inicial o evolución): solo la registra en la Animonpedia
static func registrar_captura(id: String, contar := true) -> void:
	var e := especie(id)
	if contar or int(e["capturados"]) == 0:
		e["capturados"] = int(e["capturados"]) + 1
	if int(e["vistos"]) == 0:
		e["vistos"] = 1
	if contar:
		sumar("capturas")
	# tipos y líneas distintas capturadas
	var tipos := {}
	var lineas := {}
	for k in datos["especies"]:
		if int(datos["especies"][k]["capturados"]) > 0 and Data.animon.has(k):
			for t in Data.animon[k]["tipos"]:
				if int(t) > 0:
					tipos[int(t)] = true
			lineas[Data.animon[k]["linea"]] = true
	maximo("tipos_capturados", tipos.size())
	maximo("lineas_capturadas", lineas.size())
	maximo("especies_registradas", especies_registradas())

## Especies "registradas": capturadas (o conseguidas por evolución)
static func especies_registradas() -> int:
	_asegurar()
	var n := 0
	for k in datos["especies"]:
		if int(datos["especies"][k]["capturados"]) > 0:
			n += 1
	return n

static func estrellas() -> int:
	_asegurar()
	var n := 0
	var lim := int(defs["animonpedia"]["derrotas_para_estrella"])
	for k in datos["especies"]:
		var e: Dictionary = datos["especies"][k]
		if int(e["capturados"]) > 0 and int(e["derrotados"]) >= lim:
			n += 1
	return n

static func total_lineas() -> int:
	var l := {}
	for id in Data.animon:
		l[Data.animon[id]["linea"]] = true
	return l.size()

# ---------------------------------------------------------------- logros
static func objetivo(l: Dictionary) -> int:
	var o := int(l["objetivo"])
	if o >= 0:
		return o
	match l["contador"]:
		"lineas_capturadas": return total_lineas()
		"especies_registradas": return Data.animon.size()
		"logros": return logros_def.size() - 1
		"misiones": return load("res://scripts/meta/contratos.gd").total_misiones()
		"personajes": return load("res://scripts/meta/contratos.gd").personajes().size()
	return 1

static func progreso(l: Dictionary) -> int:
	if l["contador"] == "logros":
		return conseguidos()
	return contador(l["contador"])

static func logrado(id: String) -> bool:
	_asegurar()
	return datos["logros"].has(id)

static func conseguidos() -> int:
	_asegurar()
	return datos["logros"].size()

## Revisa logros; devuelve los nuevos y paga su recompensa
static func revisar() -> Array:
	_asegurar()
	var res := []
	for pasada in 2:
		for l in logros_def:
			if logrado(l["id"]):
				continue
			if progreso(l) >= objetivo(l):
				datos["logros"][l["id"]] = Time.get_unix_time_from_system()
				var r: Array = defs["recompensa_logro"]
				sumar_dinero(int(r[clampi(int(l["rareza"]), 0, r.size() - 1)]))
				res.append(l)
				nuevos.append(l)
	if not res.is_empty():
		guardar()
	return res

static func recompensa(l: Dictionary) -> int:
	var r: Array = defs["recompensa_logro"]
	return int(r[clampi(int(l["rareza"]), 0, r.size() - 1)])

# ---------------------------------------------------------------- desbloqueos
static func inicial_desbloqueado(id: String) -> bool:
	_asegurar()
	var D: Dictionary = defs["desbloqueos"]
	if not bool(D["activos"]) or bool(datos.get("dev_todo", false)):
		return true
	var req: String = D["iniciales"].get(id, "")
	return req == "" or logrado(req)

static func requisito_inicial(id: String) -> Dictionary:
	var req: String = defs["desbloqueos"]["iniciales"].get(id, "")
	for l in logros_def:
		if l["id"] == req:
			return l
	return {}

# ---------------------------------------------------------------- fin de partida
## Dinero ganado en una partida (s = estadísticas de la partida)
static func dinero_partida(s: Dictionary) -> int:
	_asegurar()
	var D: Dictionary = defs["dinero"]
	var v := float(s.get("derrotados", 0)) * float(D["por_derrotado"])
	v += float(s.get("elites", 0)) * float(D["por_elite"])
	v += float(s.get("jefes", 0)) * float(D["por_jefe"])
	v += float(s.get("capturas", 0)) * float(D["por_captura"])
	v += float(s.get("minutos", 0.0)) * float(D["por_minuto"])
	if s.get("victoria", false):
		v += float(D["victoria"])
	# 0.18.1: tope suave por partida; lo que pase del tope cuenta solo en parte
	var tope := float(D.get("tope_suave", 0.0))
	if tope > 0.0 and v > tope:
		v = tope + (v - tope) * float(D.get("tope_exceso", 1.0))
	return int(round(v * bono("dinero")))

static func icono(nombre: String) -> Texture2D:
	if nombre.begins_with("res://"):
		return load(nombre)
	for ruta in ["res://assets/ui/meta/%s.png", "res://assets/ui/hud/%s.png"]:
		if ResourceLoader.exists(ruta % nombre):
			return load(ruta % nombre)
	return null
