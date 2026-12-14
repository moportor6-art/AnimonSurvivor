extends Node2D
## TamerController: Trey, movimiento en 8 direcciones con su sprite original de carrera.

signal murio

var velocidad := 120.0
var pv_max := 100.0
var pv := 100.0
var invuln := 0.0
var dir_input := Vector2.ZERO
var regen := 0.0
var _spr: Sprite2D
var _col := 1
var _t := 0.0
var _frame := 0
var trail: Array[Vector2] = []
var _ultimo_trail := Vector2.INF

# columnas de la hoja: 0 arriba,1 abajo,2 izq,3 der,4 abajo-izq,5 arriba-izq,6 arriba-der,7 abajo-der
func _ready() -> void:
	velocidad = Config.f("tamer", "velocidad")
	pv_max = Config.f("tamer", "pv")
	pv = pv_max
	_spr = Sprite2D.new()
	_spr.texture = Data.tex("res://assets/trey/trey_run.png")
	_spr.hframes = 8
	_spr.vframes = 6
	_spr.centered = false
	_spr.offset = Vector2(-32, -66)
	add_child(_spr)
	for i in 120:
		trail.append(global_position)

func _draw() -> void:
	draw_set_transform(Vector2(0, -2), 0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, 0.3))

func _process(delta: float) -> void:
	var v := dir_input
	if v.length() > 1.0:
		v = v.normalized()
	position += v * velocidad * delta
	if invuln > 0.0:
		invuln -= delta
		_spr.modulate.a = 0.4 if int(invuln * 20) % 2 == 0 else 1.0
	else:
		_spr.modulate.a = 1.0
	if regen > 0.0:
		pv = min(pv_max, pv + regen * delta)
	if v.length() > 0.1:
		_col = _dir_col(v)
		_t += delta * (6.0 + 8.0 * v.length())
		_frame = int(_t) % 6
	else:
		_frame = 0
		_t = 0.0
	_spr.frame = _frame * 8 + _col
	if global_position.distance_to(_ultimo_trail) > 4.0:
		_ultimo_trail = global_position
		trail.push_front(global_position)
		trail.pop_back()

func _dir_col(v: Vector2) -> int:
	var a := fposmod(rad_to_deg(v.angle()), 360.0)
	# 0 = derecha, 90 = abajo
	var sector := int(round(a / 45.0)) % 8
	return [3, 7, 1, 4, 2, 5, 0, 6][sector]

func curar(v: float) -> void:
	pv = min(pv_max, pv + v)

func recibir_dano(d: float) -> void:
	if invuln > 0.0 or pv <= 0.0:
		return
	pv -= d
	invuln = Config.f("tamer", "invuln_seg")
	if pv <= 0.0:
		pv = 0.0
		murio.emit()

func punto_trail(dist: float) -> Vector2:
	var i: int = clamp(int(dist / 4.0), 0, trail.size() - 1)
	return trail[i]
