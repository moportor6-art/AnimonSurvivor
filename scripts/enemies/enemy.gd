extends Node2D
## EnemyBase: Animon salvaje configurable por datos (normal, élite o jefe). Reutilizable por pool.

const Estados := preload("res://scripts/combat/estados.gd")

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
var aturdido := 0.0
var holoken_combo := 0
var estados = Estados.new()
var _spr: AnimatedSprite2D
var _golpe := 0.0
var _t := 0.0

func _ready() -> void:
	_spr = AnimatedSprite2D.new()
	_spr.centered = false
	add_child(_spr)

func setup(especie: String, nv: int, p_clase := "normal") -> void:
	id = especie
	nivel = nv
	clase = p_clase
	activo = true
	estados.limpiar()
	aturdido = 0.0
	holoken_combo = 0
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
	scale = Vector2(esc, esc)
	pv = pv_max
	radio = float(E["radio_base"]) * esc
	# tipo de su ataque = el de su skill de daño más fuerte a su nivel (dato original)
	var sk: Array = Data.skills_activas(id, nv, 1)
	tipo_ataque = int(sk[0]["tipo"]) if not sk.is_empty() else 0
	empuje = Vector2.ZERO
	_golpe = 0.0
	_spr.sprite_frames = Data.frames(id)
	_spr.offset = Data.offset(id)
	_spr.play("down")
	_spr.frame = randi() % 4
	_spr.modulate = Color(1, 1, 1)
	_spr.self_modulate = Color(1.25, 1.05, 0.7) if clase == "elite" else Color(1, 1, 1)
	queue_redraw()

func es_jefe() -> bool:
	return clase == "jefe"

func _process(delta: float) -> void:
	if clase == "elite":
		_t += delta
		queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(0, -2), 0, Vector2(1, 0.4))
	if clase == "elite":
		var p := 0.6 + 0.4 * sin(_t * 5.0)
		draw_circle(Vector2.ZERO, 17, Color(1, 0.8, 0.2, 0.25 * p))
		draw_arc(Vector2.ZERO, 16, 0, TAU, 32, Color(1, 0.85, 0.3, 0.9 * p), 2.0)
	draw_circle(Vector2.ZERO, 12, Color(0, 0, 0, 0.28))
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
		global_position += empuje * delta
		empuje = empuje.move_toward(Vector2.ZERO, 600.0 * delta)
		_spr.modulate = Color(0.75, 0.85, 1.2)
		return
	var v := d.normalized() * vel * estados.mult(Estados.AGI) + empuje
	empuje = empuje.move_toward(Vector2.ZERO, 600.0 * delta)
	global_position += v * delta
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
	pv -= d
	_golpe = 0.08
	if clase == "normal":
		empuje += dir * Config.f("enemigos", "empuje_golpe")
	elif clase == "elite":
		empuje += dir * Config.f("enemigos", "empuje_golpe") * 0.3
	return pv <= 0.0
