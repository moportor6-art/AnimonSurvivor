extends Node
## Objetos activos y habilidades de Trey (botones temporales del HUD), desbloqueados en la tienda con el
## dinero del juego (nada de dinero real):
##  - Holotabla (objeto clave original): Trey va mucho más rápido unos segundos. Sin Holoken encima, como en
##    el original (salvo la mejora "Equilibrio Lumen"). Desde nivel 3 atropella y aturde.
##  - Codificador de EXP (original): más experiencia durante un rato.
##  - Reliquia mística (original): revive a todo el equipo (cargas por partida).
##  - Modo bilia (modo original del Holoken): lanza la mejor Bilia de la bolsa a un enemigo aturdido.
##  - Control del Holoken: fija el poder del Holoken o vuelve a alternarlos.
## Todo en balance.json > activos y > bilias.

signal cambio
signal capturado(id: String, nivel: int, bilia: String)

const Meta := preload("res://scripts/meta/meta.gd")
const ORDEN := ["holotabla", "codificador", "reliquia", "bilia", "poder"]
const TIENDA := {"holotabla": "holotabla", "codificador": "codificador", "reliquia": "reliquia", "bilia": "trey_modo_bilia", "poder": "trey_elegir_poder"}
const NOMBRE := {"holotabla": "Holotabla", "codificador": "Codificador de EXP", "reliquia": "Reliquia mística", "bilia": "Modo bilia", "poder": "Poder del Holoken"}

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
		if Meta.nivel(TIENDA[id]) > 0:
			disponibles.append(id)
			cds[id] = 0.0
			activo_t[id] = 0.0
			usos[id] = 0
	if disponibles.has("reliquia"):
		cargas["reliquia"] = Meta.nivel("reliquia")

func c(id: String, k: String) -> float:
	return float(Config.seccion("activos")[id][k])

func nivel(id: String) -> int:
	return Meta.nivel(TIENDA[id])

func icono(id: String) -> String:
	match id:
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
	return cds[id] <= 0.0 and activo_t[id] <= 0.0

func texto(id: String) -> String:
	if id == "reliquia":
		return "x%d" % int(cargas.get("reliquia", 0))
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
	if ok:
		usos[id] = int(usos.get(id, 0)) + 1
		cambio.emit()
	return ok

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
func actualizar(delta: float) -> void:
	for id in disponibles:
		if activo_t[id] > 0.0:
			activo_t[id] -= delta
			if id == "holotabla":
				if nivel("holotabla") >= int(c("holotabla", "atropellar_nivel")):
					_atropellar()
				if activo_t[id] <= 0.0:
					_fin_holotabla()
		elif cds[id] > 0.0:
			cds[id] -= delta
