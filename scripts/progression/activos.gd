extends Node
## Objetos activos y habilidades de Trey (botones temporales del HUD), desbloqueados en la tienda con el
## dinero del juego (nada de dinero real):
##  - Holotabla (objeto clave original): Trey va mucho más rápido unos segundos. Sin Holoken encima, como en
##    el original (salvo la mejora "Equilibrio Lumen"). Desde nivel 3 atropella y aturde.
##  - Codificador de EXP (original): más experiencia durante un rato.
##  - Reliquia mística (original): revive a todo el equipo (cargas por partida).
##  - Modo bilia (modo original del Holoken): lanza la mejor Bilia de la bolsa a un enemigo aturdido.
##  - Control del Holoken: fija el poder del Holoken o vuelve a alternarlos.
##  - Moka (0.18, solo Ales, como en el original: ALES_TUTORIAL_2): lanza a su robot Moka; al aterrizar se
##    enciende y distrae a los Animon de alrededor, que van a por él, y Ales pasa desapercibido un momento.
##  - Manipular Anivis (1.0, solo Nada, su poder original: MANIPULATOR_TUTORIAL): da forma al Anivis con cualquier
##    poder elemental. Activa los objetos del mapa de alrededor (cristales, bombas, ventiladores, candados,
##    teletransportes) sin el poder de su tipo y lanza una onda de Anivis que daña y empuja.
## Todo en balance.json > activos y > bilias.

signal cambio
signal capturado(id: String, nivel: int, bilia: String)

const Meta := preload("res://scripts/meta/meta.gd")
const Contratos := preload("res://scripts/meta/contratos.gd")
const ORDEN := ["moka", "anivis", "sincronia", "holotabla", "codificador", "reliquia", "bilia", "poder"]
const TIENDA := {"holotabla": "holotabla", "codificador": "codificador", "reliquia": "reliquia", "bilia": "trey_modo_bilia", "poder": "trey_elegir_poder"}
const NOMBRE := {"holotabla": "Holotabla", "codificador": "Codificador de EXP", "reliquia": "Reliquia mística", "bilia": "Modo bilia", "poder": "Poder del Holoken", "moka": "Moka", "anivis": "Manipular Anivis", "sincronia": "Sincronía"}

var disponibles: Array = []
var cds := {}
var activo_t := {}
var cargas := {}
var usos := {}
var tamer
var companions
var xp_sys
var holoken
var spawner
var combat
var capture
var objetos
var fx
var run
var _vel_extra := 1.0
var moka: Node2D = null
var _moka_desde := Vector2.ZERO
var _moka_hasta := Vector2.ZERO
var _moka_t := 0.0
var _moka_fase := ""

func setup(p_tamer, p_companions, p_xp, p_holoken, p_spawner, p_combat, p_capture, p_objetos, p_fx, p_run) -> void:
	tamer = p_tamer
	companions = p_companions
	xp_sys = p_xp
	holoken = p_holoken
	spawner = p_spawner
	combat = p_combat
	capture = p_capture
	objetos = p_objetos
	fx = p_fx
	run = p_run
	for id in ORDEN:
		if id == "sincronia" or (id == "moka" and tiene_moka()) or (id == "anivis" and habilidad_pj() == "anivis") or (TIENDA.has(id) and Meta.nivel(TIENDA[id]) > 0):
			disponibles.append(id)
			cds[id] = 0.0
			activo_t[id] = 0.0
			usos[id] = 0
	cargas["sincronia"] = int(c("sincronia", "cargas"))
	if disponibles.has("reliquia"):
		cargas["reliquia"] = Meta.nivel("reliquia")

func c(id: String, k: String) -> float:
	return float(Config.seccion("activos")[id][k])

func nivel(id: String) -> int:
	if not TIENDA.has(id):
		return 1
	return Meta.nivel(TIENDA[id])

static func tiene_moka() -> bool:
	return habilidad_pj() == "moka"

static func habilidad_pj() -> String:
	return str(Contratos.pj(Contratos.personaje).get("habilidad", ""))

func icono(id: String) -> String:
	match id:
		"moka": return "res://assets/personajes/moka_icono.png"
		"anivis": return "res://assets/personajes/nada_icono.png"
		"sincronia": return "res://assets/ui/original/sincronia.png"
		"holotabla": return "res://assets/items/obj/holoboard.png"
		"codificador": return "res://assets/items/obj/cifratore_esp.png"
		"reliquia": return "res://assets/items/obj/cimelio_mistico.png"
		"bilia":
			var b := mejor_bilia()
			return Data.objetos[b]["icono"] if b != "" else "res://assets/items/obj/bilia.png"
		"poder":
			return "res://assets/ui/tipos/%d.png" % holoken.poder_fijo if holoken.poder_fijo > 0 else "res://assets/trey/holoken.png"
	return ""

func puede(id: String) -> bool:
	if not disponibles.has(id) or run.terminada:
		return false
	match id:
		"reliquia":
			if int(cargas.get("reliquia", 0)) <= 0:
				return false
			for m in companions.equipo:
				if m.caido:
					return true
			return false
		"poder":
			return true
		"sincronia":
			return int(cargas.get("sincronia", 0)) > 0 and activo_t[id] <= 0.0 and not companions.activos().is_empty()
	return cds[id] <= 0.0 and activo_t[id] <= 0.0

func texto(id: String) -> String:
	if id == "reliquia":
		return "x%d" % int(cargas.get("reliquia", 0))
	if id == "sincronia":
		return ("%.0f" % ceil(activo_t[id])) if activo_t.get(id, 0.0) > 0.0 else "x%d" % int(cargas.get("sincronia", 0))
	if id == "poder":
		return "Fijo" if holoken.poder_fijo > 0 else "Alterna"
	if activo_t.get(id, 0.0) > 0.0:
		return "%.0f" % ceil(activo_t[id])
	if cds.get(id, 0.0) > 0.0:
		return "%d" % ceil(cds[id])
	return ""

func usar(id: String) -> bool:
	if not puede(id):
		return false
	var ok := true
	match id:
		"holotabla": _holotabla()
		"codificador": _codificador()
		"reliquia": ok = _reliquia()
		"bilia": ok = _bilia()
		"poder": _ciclar_poder()
		"moka": ok = _lanzar_moka()
		"anivis": _anivis()
		"sincronia": _sincronia()
	if ok:
		usos[id] = int(usos.get(id, 0)) + 1
		cambio.emit()
	return ok

# ---------------------------------------------------------------- Sincronía (1.0, Icona_Syncro del original)
## Una vez por partida (y otra por cada jefe derrotado): todo el equipo se sincroniza con Trey; más potencia según
## su afecto, y recupera algo de vida.
func _sincronia() -> void:
	cargas["sincronia"] = int(cargas.get("sincronia", 0)) - 1
	var activos_eq: Array = companions.activos()
	var af := 0.0
	for m in activos_eq:
		af += Meta.nivel_afecto(m.id)
	af /= maxf(1.0, activos_eq.size())
	var pot := c("sincronia", "potencia") + af * c("sincronia", "potencia_por_afecto")
	for m in activos_eq:
		m.estados.agregar("potencia", pot, c("sincronia", "seg"), true)
		m.curar(m.pv_max * c("sincronia", "cura_pct"))
	fx.onda(tamer.global_position, Color(1.0, 0.85, 0.35, 0.8), 220.0)
	fx.texto(tamer.global_position + Vector2(0, -74), "¡Sincronía! ×%.2f" % pot, Color(1, 0.9, 0.45), 1.2)
	Audio.sfx("sincronia")
	activo_t["sincronia"] = c("sincronia", "seg")
	cds["sincronia"] = 0.0

func cargar_sincronia() -> void:
	if disponibles.has("sincronia"):
		cargas["sincronia"] = int(cargas.get("sincronia", 0)) + int(c("sincronia", "carga_por_jefe"))
		cambio.emit()

# ---------------------------------------------------------------- Manipular Anivis (Nada)
const PODER_OBJETO := {"cristal": 5, "bomba": 9, "ventilador": 3}

func _anivis() -> void:
	var r := c("anivis", "radio")
	var p: Vector2 = tamer.global_position
	tamer.animar_poder(c("anivis", "anim"))
	fx.onda(p, Color(1.0, 0.55, 0.9, 0.75), r)
	fx.onda(p, Color(0.6, 1.0, 0.95, 0.5), r * 0.6)
	Audio.sfx("holoken_power_aura02_sparknlinglight")
	# objetos del mapa: el Anivis toma la forma del poder que cada uno necesita
	var mapa = tamer.mapa
	if mapa != null and mapa.activo:
		for it in mapa.interactuables.duplicate():
			if not it["vivo"] or it["pos"].distance_to(p) > c("anivis", "radio_objetos"):
				continue
			var poder := int(it.get("poder", PODER_OBJETO.get(it["tipo"], 0)))
			if poder > 0:
				mapa.golpe_holoken(it["pos"], 10.0, poder)
	# onda de Anivis: daño según el Holoken y empuje
	var d: float = holoken.dano() * c("anivis", "dano_mult")
	for e in spawner.consultar(p, r):
		if not e.activo or e.segador:
			continue
		combat.golpear_directo(e, d)
		if not e.es_jefe():
			e.empuje += (e.global_position - p).normalized() * c("anivis", "empuje")
			e.aturdido = maxf(e.aturdido, c("anivis", "aturdir"))
	activo_t["anivis"] = c("anivis", "anim")
	cds["anivis"] = c("anivis", "cd")

# ---------------------------------------------------------------- Moka (Ales)
## Destino: el grupo de enemigos más denso al alcance; si no hay, hacia donde mira Ales
func _destino_moka() -> Vector2:
	var alc := c("moka", "alcance")
	var mejor := Vector2.INF
	var max_n := 0
	for e in spawner.consultar(tamer.global_position, alc):
		if not e.activo:
			continue
		var n: int = spawner.consultar(e.global_position, c("moka", "radio") * 0.6).size()
		if n > max_n:
			max_n = n
			mejor = e.global_position
	if mejor == Vector2.INF:
		var dir: Vector2 = tamer.mirada if tamer.mirada != Vector2.ZERO else Vector2.RIGHT
		mejor = tamer.global_position + dir.normalized() * alc * 0.7
	var d: Vector2 = mejor - tamer.global_position
	if d.length() > alc:
		mejor = tamer.global_position + d.normalized() * alc
	return mejor

func _lanzar_moka() -> bool:
	if moka != null and is_instance_valid(moka):
		return false
	moka = Node2D.new()
	moka.z_index = 20
	moka.scale = Vector2(1.4, 1.4)
	var sp := Sprite2D.new()
	sp.name = "sp"
	sp.texture = load("res://assets/personajes/moka.png")
	sp.region_enabled = true
	sp.region_rect = Rect2(0, 0, 64, 64)
	sp.offset = Vector2(0, -22)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	moka.add_child(sp)
	var sombra := Sprite2D.new()
	sombra.name = "sombra"
	moka.add_child(sombra)
	tamer.get_parent().add_child(moka)
	_moka_desde = tamer.global_position
	_moka_hasta = _destino_moka()
	moka.global_position = _moka_desde
	_moka_t = 0.0
	_moka_fase = "vuelo"
	activo_t["moka"] = c("moka", "vuelo") + c("moka", "dur")
	tamer.sigilo = max(tamer.sigilo, c("moka", "sigilo"))
	Audio.sfx("holoken_lanzar")
	return true

func _actualizar_moka(delta: float) -> void:
	if moka == null or not is_instance_valid(moka):
		return
	_moka_t += delta
	var sp: Sprite2D = moka.get_node("sp")
	if _moka_fase == "vuelo":
		var k: float = clampf(_moka_t / c("moka", "vuelo"), 0.0, 1.0)
		moka.global_position = _moka_desde.lerp(_moka_hasta, k)
		sp.position.y = -sin(k * PI) * 46.0
		sp.rotation = k * TAU
		if k >= 1.0:
			_moka_fase = "activo"
			_moka_t = 0.0
			sp.rotation = 0.0
			sp.position.y = 0.0
			fx.onda(moka.global_position, Color(0.45, 1.0, 0.35, 0.7), c("moka", "radio"))
			Audio.sfx("moka_happy")
			spawner.senuelos.append([moka, c("moka", "radio")])
	elif _moka_fase == "activo":
		# flota (Moka_Floating) y emite ondas verdes como el original
		sp.position.y = -4.0 - sin(_moka_t * 5.0) * 3.0
		if fmod(_moka_t, 1.2) < delta:
			fx.onda(moka.global_position, Color(0.45, 1.0, 0.35, 0.45), c("moka", "radio"))
		if _moka_t >= c("moka", "dur"):
			_moka_fase = "apagado"
			_moka_t = 0.0
			sp.region_rect = Rect2(320, 0, 64, 64)  # Moka_Shutdown
			_quitar_senuelo()
	elif _moka_fase == "apagado":
		moka.modulate.a = 1.0 - _moka_t / 0.5
		if _moka_t >= 0.5:
			moka.queue_free()
			moka = null
			_moka_fase = ""
			cds["moka"] = c("moka", "cd")
			activo_t["moka"] = 0.0
			cambio.emit()

func _quitar_senuelo() -> void:
	for i in range(spawner.senuelos.size() - 1, -1, -1):
		if spawner.senuelos[i][0] == moka:
			spawner.senuelos.remove_at(i)

# ---------------------------------------------------------------- Holotabla
func _holotabla() -> void:
	var n := nivel("holotabla")
	activo_t["holotabla"] = c("holotabla", "dur") + (n - 1) * c("holotabla", "dur_por_nivel")
	_vel_extra = c("holotabla", "vel_mult") + (n - 1) * c("holotabla", "vel_por_nivel")
	tamer.velocidad *= _vel_extra
	tamer.en_tabla = true
	Audio.bucle("holotabla")
	fx.onda(tamer.global_position, Color(0.35, 0.95, 1, 0.6), 36.0)

func _fin_holotabla() -> void:
	tamer.velocidad /= _vel_extra
	_vel_extra = 1.0
	tamer.en_tabla = false
	Audio.bucle("")
	var n := nivel("holotabla")
	cds["holotabla"] = max(4.0, c("holotabla", "cd") + (n - 1) * c("holotabla", "cd_por_nivel"))
	cambio.emit()

func _atropellar() -> void:
	var A: Dictionary = Config.seccion("activos")["holotabla"]
	for e in spawner.consultar(tamer.global_position, float(A["atropellar_radio"])):
		if e.activo and e.clase != "jefe" and e.aturdido <= 0.0:
			var dir: Vector2 = (e.global_position - tamer.global_position).normalized()
			e.empuje += dir * float(A["atropellar_empuje"])
			e.aturdido = float(A["atropellar_aturdir"])
			combat.golpear(e, holoken.dano() * 0.5, 0, dir, {"categoria": 0, "holoken": true})

# ---------------------------------------------------------------- Codificador y Reliquia
func _codificador() -> void:
	var n := nivel("codificador")
	activo_t["codificador"] = c("codificador", "seg")
	cds["codificador"] = c("codificador", "cd")
	xp_sys.mult_temporal(c("codificador", "mult") + (n - 1) * c("codificador", "mult_por_nivel"), c("codificador", "seg"))
	fx.texto(tamer.global_position + Vector2(0, -74), "Codificador de EXP", Color(0.6, 0.9, 1), 1.0)

func _reliquia() -> bool:
	var hay := false
	for m in companions.equipo:
		if m.caido:
			m.reanimaciones -= 1
			m.reanimar(c("reliquia", "frac_pv"))
			hay = true
	if hay:
		cargas["reliquia"] = int(cargas["reliquia"]) - 1
		fx.onda(tamer.global_position, Color(0.8, 0.6, 1, 0.7), 120.0)
		fx.texto(tamer.global_position + Vector2(0, -74), "Reliquia mística", Color(0.85, 0.7, 1), 1.2)
	return hay

# ---------------------------------------------------------------- Modo bilia
## Mejor Bilia de la bolsa para ese objetivo (sin objetivo: la mejor general)
func mejor_bilia(obj = null) -> String:
	var B := Config.seccion("bilias")
	var mejor := ""
	var mx := 1.0
	for id in objetos.inv:
		if objetos.inv[id] > 0 and B.has(id) and not id.ends_with("_normal"):
			var v := mult_para(id, obj) if obj != null else float(B[id]) if id != "bilia_lost" else 0.0
			if v > mx:
				mx = v
				mejor = id
	return mejor

func mult_para(b: String, obj) -> float:
	var B := Config.seccion("bilias")
	var mb := mult_bilia(b if b != "" else "bilia")
	if b.begins_with("bilia_") and b.trim_prefix("bilia_") == obj.atributo:
		mb = Config.f("atributos", "bilia_atributo_mult")
	if b == "bilia_lost":
		mb = float(B["bilia_lost"]) if obj.perdido else float(B["bilia_lost_normal"])
	elif obj.perdido:
		mb *= float(B["perdido_sin_bilia_perdida"])
	return mb

func mult_bilia(id: String) -> float:
	var B := Config.seccion("bilias")
	if id == "bilia_velox":
		return float(B["bilia_velox"]) if run.minuto() < float(B["bilia_velox_min"]) else 1.0
	return float(B.get(id, 1.0))

func _bilia() -> bool:
	var A: Dictionary = Config.seccion("activos")["bilia"]
	var obj = null
	var md := float(A["radio"])
	for e in spawner.consultar(tamer.global_position, float(A["radio"])):
		if not e.activo or e.clase == "jefe":
			continue
		if bool(A["solo_aturdidos"]) and e.aturdido <= 0.0:
			continue
		var d: float = e.global_position.distance_to(tamer.global_position)
		if d < md:
			md = d
			obj = e
	if obj == null:
		fx.texto(tamer.global_position + Vector2(0, -70), "Aturde primero con el Holoken", Color(0.8, 0.8, 0.85), 0.9)
		return false
	cds["bilia"] = float(A["cd"])
	# Bilias de atributo: mucho mejores si coinciden con el atributo del Animon; Bilia perdida: solo para perdidos
	var b := mejor_bilia(obj)
	if b != "":
		objetos._consumir(b)
	var mb := mult_para(b, obj)
	var prob: float = min(float(A["prob_max"]), max(float(A["prob_base"]), capture.probabilidad(obj.id) * 6.0) * mb * (0.5 if obj.clase == "elite" else 1.0))
	fx.captura(obj.global_position + Vector2(0, -20), Data.TIPO_COLOR[int(Data.animon[obj.id]["tipos"][1])])
	tamer.animar_lanzamiento((obj.global_position - tamer.global_position).normalized())
	if randf() < prob:
		var id: String = obj.id
		var nv: int = obj.nivel
		if b == "bilia_experience":
			nv += int(Config.seccion("bilias")["bilia_experience_niveles"])
		var era_perdido: bool = obj.perdido
		spawner.liberar(obj)
		capturado.emit(id, nv, "perdido" if era_perdido else b)
	else:
		# como en el original: si falla, el Animon se enfurece
		obj.estados.agregar("stat", float(A["enfurecer_atq"]), 8.0, true, 1)
		obj.aturdido = 0.0
		fx.texto(obj.global_position + Vector2(0, -36), "¡Se escapó y se enfureció!", Color(1, 0.5, 0.4), 0.9)
	return true

# ---------------------------------------------------------------- Control del Holoken
func _ciclar_poder() -> void:
	var disp: Array = holoken.poderes_disponibles()
	var opciones := [0] + disp
	var i := opciones.find(holoken.poder_fijo)
	holoken.poder_fijo = opciones[(i + 1) % opciones.size()]
	var t := "Holoken: alterna poderes" if holoken.poder_fijo == 0 else "Holoken: poder de %s" % holoken.NOMBRE_PODER[holoken.poder_fijo]
	fx.texto(tamer.global_position + Vector2(0, -74), t, Color(0.85, 0.95, 1), 0.9)

# ---------------------------------------------------------------- bucle
## Manipular Anivis (Nada) se lanza solo cuando está listo y hay algo a lo que servir:
## al menos N enemigos en el radio, o un objeto del mapa que pida un poder.
func _anivis_util() -> bool:
	var p: Vector2 = tamer.global_position
	if spawner.consultar(p, c("anivis", "radio") * 0.8).size() >= int(c("anivis", "auto_enemigos")):
		return true
	var mapa = tamer.mapa
	if mapa != null and mapa.activo:
		for it in mapa.interactuables:
			if it["vivo"] and it["pos"].distance_to(p) <= c("anivis", "radio_objetos") * 0.8 \
					and int(it.get("poder", PODER_OBJETO.get(it["tipo"], 0))) > 0:
				return true
	return false

func actualizar(delta: float) -> void:
	_actualizar_moka(delta)
	if disponibles.has("anivis") and bool(Opciones.g("anivis_auto")) and puede("anivis") and _anivis_util():
		usar("anivis")
	for id in disponibles:
		if id == "moka" and _moka_fase != "":
			continue
		if activo_t[id] > 0.0:
			activo_t[id] -= delta
			if id == "holotabla":
				if nivel("holotabla") >= int(c("holotabla", "atropellar_nivel")):
					_atropellar()
				if activo_t[id] <= 0.0:
					_fin_holotabla()
		elif cds[id] > 0.0:
			cds[id] -= delta
