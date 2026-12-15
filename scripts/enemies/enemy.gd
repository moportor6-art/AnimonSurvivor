extends Node2D
## EnemyBase: Animon salvaje configurable por datos (normal, élite o jefe). Reutilizable por pool.

const Estados := preload("res://scripts/combat/estados.gd")

## multiplicador global de velocidad (clima: nieve)
static var vel_global := 1.0
var mapa = null
var id := ""
var nivel := 1
var clase := "normal"  # normal | elite | jefe
var pv := 10.0
var pv_max := 10.0
var vel := 50.0
var dano_contacto := 8.0
var radio := 12.0
var empuje := Vector2.ZERO
var activo := false
var tipo_ataque := 0
var skill_ataque := {}
var repertorio: Array = []   # 0.18: sus skills originales de daño a su nivel (hasta 3), se van turnando
var rep_i := 0
var skill_t := 0.0
var aturdido := 0.0
var holoken_combo := 0
# 0.10: arquetipo, comportamiento, forma, variantes y jefe con fases
var arquetipo := ""      # rapido | resistente | curandero | distancia | explosivo | invocador
var comportamiento := "" # manada | ladron | huye | pasivo
var forma := ""
var perdido := false
var evanescente := false
var segador := false
var atributo := ""
var enojado := false
var robado := 0
var hab_t := 0.0
var huir_t := 0.0
var vida_t := 0.0
var fase := 1
var fases := 1
var rasgo_jefe := ""
var cambio_fase := false
var dano_mult := 1.0
var defensa := 0.0      # 0.18.1: fracción de daño que ignora (élites y jefes)
var fase_t := 0.0       # 0.18.1: segundos en la fase actual del jefe
var fase_min := 0.0     # 0.18.1: duración mínima de cada fase
var _wander := Vector2.ZERO
var estados = Estados.new()
var _spr: AnimatedSprite2D
var _golpe := 0.0
var _t := 0.0

func _ready() -> void:
	_spr = AnimatedSprite2D.new()
	_spr.centered = false
	add_child(_spr)

func setup(especie: String, nv: int, p_clase := "normal", op := {}) -> void:
	id = especie
	nivel = nv
	clase = p_clase
	activo = true
	estados.limpiar()
	aturdido = 0.0
	holoken_combo = 0
	arquetipo = op.get("arquetipo", "")
	comportamiento = op.get("comportamiento", "")
	forma = op.get("forma", "")
	perdido = op.get("perdido", false)
	evanescente = op.get("evanescente", false)
	segador = op.get("segador", false)
	atributo = op.get("atributo", "")
	enojado = false
	robado = 0
	hab_t = randf_range(1.0, 3.0)
	huir_t = 0.0
	vida_t = 0.0
	fase = 1
	fases = int(op.get("fases", 1))
	rasgo_jefe = op.get("rasgo_jefe", "")
	cambio_fase = false
	dano_mult = 1.0
	defensa = 0.0
	fase_t = 0.0
	fase_min = 0.0
	_wander = Vector2.RIGHT.rotated(randf() * TAU)
	var st: Array = Data.animon[id]["stats"]
	var E := Config.seccion("enemigos")
	pv_max = float(st[0]) * (float(E["pv_base"]) + nv * float(E["pv_por_nivel"]))
	vel = float(E["vel_base"]) + float(st[5]) * float(E["vel_por_stat"]) + nv * float(E["vel_por_nivel"])
	dano_contacto = float(E["dano_base"]) + nv * float(E["dano_por_nivel"])
	var esc := 1.0
	if clase != "normal":
		var C := Config.seccion(clase)
		pv_max *= float(C["pv_mult"])
		vel *= float(C["vel_mult"])
		dano_contacto *= float(C["dano_mult"])
		esc = float(C["escala"])
	var A: Dictionary = Config.seccion("arquetipos").get(arquetipo, {})
	pv_max *= float(A.get("pv_mult", 1.0))
	vel *= float(A.get("vel_mult", 1.0))
	dano_contacto *= float(A.get("dano_mult", 1.0))
	esc *= float(A.get("escala", 1.0))
	if segador:
		var S := Config.seccion("segador")
		pv_max = 1e12
		vel = float(S["vel"])
		dano_contacto = float(S["dano"])
		esc = float(S["escala"])
	scale = Vector2(esc, esc)
	pv = pv_max
	radio = float(E["radio_base"]) * esc
	# tipo de su ataque = el de su skill de daño más fuerte a su nivel (dato original)
	var sk: Array = Data.skills_activas(id, nv, 1)
	tipo_ataque = int(sk[0]["tipo"]) if not sk.is_empty() else 0
	skill_ataque = sk[0] if not sk.is_empty() else {}
	repertorio = Data.skills_activas(id, nv, 3)
	rep_i = randi() % max(1, repertorio.size())
	skill_t = randf_range(1.5, 4.0)
	empuje = Vector2.ZERO
	_golpe = 0.0
	_spr.sprite_frames = Data.frames_variante(id, forma, perdido)
	_spr.offset = Data.offset(id)
	_spr.play("down")
	_spr.frame = randi() % 4
	_spr.modulate = Color(1, 1, 1)
	_spr.self_modulate = Color(1.25, 1.05, 0.7) if clase == "elite" else Color(A.get("color", "ffffff"))
	if segador:
		_spr.self_modulate = Color(0.25, 0.2, 0.35)
	modulate.a = 1.0
	queue_redraw()

func es_jefe() -> bool:
	return clase == "jefe"

func _process(delta: float) -> void:
	if clase == "jefe":
		fase_t += delta
	if clase == "elite" or perdido or segador or evanescente or arquetipo != "":
		_t += delta
		queue_redraw()
	if evanescente:
		modulate.a = 0.25 + 0.45 * (0.5 + 0.5 * sin(_t * 2.2))

## Evanescente: intangible en su punto más transparente
func intangible() -> bool:
	return evanescente and modulate.a < 0.35

func _draw() -> void:
	draw_set_transform(Vector2(0, -2), 0, Vector2(1, 0.4))
	if clase == "elite":
		var p := 0.6 + 0.4 * sin(_t * 5.0)
		draw_circle(Vector2.ZERO, 17, Color(1, 0.8, 0.2, 0.25 * p))
		draw_arc(Vector2.ZERO, 16, 0, TAU, 32, Color(1, 0.85, 0.3, 0.9 * p), 2.0)
	draw_circle(Vector2.ZERO, 12, Color(0, 0, 0, 0.28))
	if perdido:
		var q := 0.6 + 0.4 * sin(_t * 4.0)
		draw_arc(Vector2.ZERO, 15, 0, TAU, 32, Color(0.9, 0.7, 1.0, 0.9 * q), 2.0)
	if segador:
		draw_circle(Vector2.ZERO, 22, Color(0.25, 0.0, 0.3, 0.45))
	if arquetipo != "" and clase == "normal":
		var col := Color(Config.seccion("arquetipos")[arquetipo].get("color", "ffffff"))
		draw_arc(Vector2.ZERO, 13, 0, TAU, 20, Color(col.r, col.g, col.b, 0.7), 1.5)
	if clase == "elite":
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		var w := 26.0
		draw_rect(Rect2(-w / 2, 5, w, 3), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-w / 2, 5, w * pv / pv_max, 3), Color(1, 0.8, 0.25))

func paso(obj: Vector2, delta: float) -> void:
	if not activo:
		return
	var d := obj - global_position
	if aturdido > 0.0:
		aturdido -= delta
		global_position = _mov(global_position + empuje * delta)
		empuje = empuje.move_toward(Vector2.ZERO, 600.0 * delta)
		_spr.modulate = Color(0.75, 0.85, 1.2)
		return
	var dir := d.normalized()
	var dist := d.length()
	vida_t += delta
	# comportamientos y arquetipos
	if huir_t > 0.0:
		huir_t -= delta
		dir = -dir
	elif comportamiento == "pasivo" and not enojado:
		if randf() < delta * 0.5:
			_wander = _wander.rotated(randf_range(-1.2, 1.2))
		dir = _wander * 0.45
	elif comportamiento == "ladron" and robado > 0:
		dir = -dir
	elif arquetipo == "distancia":
		var cerca := Config.f("arquetipos_ia", "distancia_min")
		var lejos := Config.f("arquetipos_ia", "distancia_max")
		if dist < cerca:
			dir = -dir
		elif dist < lejos:
			dir = dir.orthogonal() * (1.0 if get_instance_id() % 2 == 0 else -1.0) * 0.6
	if segador:
		vel += Config.f("segador", "aceleracion") * delta
	var v := dir * vel * estados.mult(Estados.AGI) * vel_global + empuje
	empuje = empuje.move_toward(Vector2.ZERO, 600.0 * delta)
	global_position = _mov(global_position + v * delta)
	var an := "down"
	if abs(d.x) > abs(d.y):
		an = "left" if d.x < 0 else "right"
	else:
		an = "up" if d.y < 0 else "down"
	if _spr.animation != an:
		_spr.play(an)
	if _golpe > 0.0:
		_golpe -= delta
		_spr.modulate = Color(4, 4, 4) if _golpe > 0.0 else Color(1, 1, 1)
	elif _spr.modulate != Color(1, 1, 1):
		_spr.modulate = Color(1, 1, 1)

## Devuelve true si muere
func herir(d: float, dir: Vector2) -> bool:
	if segador or intangible():
		return false
	enojado = true
	pv -= d * (1.0 - defensa)
	# 0.18.1: cada barra del jefe dura un mínimo (balance.json > jefe > fase_min_seg / fase_min_seg_final); el daño de más se pierde
	# y nunca se salta una barra entera de un golpe
	if fase_min > 0.0:
		var hasta := fase if fase_t < fase_min else fase + 1
		if hasta <= fases:
			pv = maxf(pv, pv_max * float(fases - hasta) / float(max(1, fases)) + 1.0)
	# jefe con fases (BossData: ExtraHealthBars): al cruzar cada tramo cambia de fase
	if fases > 1 and pv > 0.0:
		var nueva := fases - int(ceil(pv / pv_max * fases)) + 1
		if nueva > fase:
			fase = nueva
			fase_t = 0.0
			cambio_fase = true
	if comportamiento == "huye" and pv > 0.0 and pv < pv_max * Config.f("arquetipos_ia", "huir_umbral") and huir_t <= 0.0:
		huir_t = Config.f("arquetipos_ia", "huir_seg")
	_golpe = 0.08
	if clase == "normal":
		empuje += dir * Config.f("enemigos", "empuje_golpe")
	elif clase == "elite":
		empuje += dir * Config.f("enemigos", "empuje_golpe") * 0.3
	return pv <= 0.0

## Colisión con el mapa horneado (0.11). Desde 0.11.1 los enemigos cruzan los bordes (escalones, vallas de la
## pista, acantilados bajos) para poder alcanzar a Trey: balance.json > mapa > colision_enemigos.
func _mov(nueva: Vector2) -> Vector2:
	if mapa == null or not mapa.activo or intangible() or not Config.g("mapa", "colision_enemigos", false):
		return nueva
	return mapa.mover(global_position, nueva)
