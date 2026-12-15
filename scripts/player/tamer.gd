extends Node2D
## TamerController: Trey, movimiento en 8 direcciones con su sprite original de carrera.

signal murio

var mapa = null
var mirada := Vector2.DOWN
var velocidad := 120.0
var pv_max := 100.0
var pv := 100.0
var invuln := 0.0
var dir_input := Vector2.ZERO
var regen := 0.0
var _spr: Sprite2D
var _idle: Sprite2D
var _t_idle := 0.0
var _dir_idle := 0
var _lanzar: Sprite2D
var _t_lanzar := 0.0
var _fila_lanzar := 0
var sigilo := 0.0
var en_tabla := false
var _tabla: Sprite2D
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
	# reposo original: idle_trey_front (con mochila) y bagless_idle_trey_back/left/right (las únicas que existen)
	_idle = Sprite2D.new()
	_idle.texture = Data.tex("res://assets/trey/trey_idle.png")
	_idle.hframes = 7
	_idle.vframes = 4
	_idle.centered = false
	_idle.offset = Vector2(-16, -62)
	_idle.visible = false
	add_child(_idle)
	# lanzamiento original del Holoken (Trey_Holoken_Launch_Still: frente, espalda, izquierda; derecha = espejo)
	_lanzar = Sprite2D.new()
	_lanzar.texture = Data.tex("res://assets/trey/trey_lanzar.png")
	_lanzar.hframes = 5
	_lanzar.vframes = 4
	_lanzar.centered = false
	_lanzar.offset = Vector2(-20, -66)
	_lanzar.visible = false
	add_child(_lanzar)
	# Holotabla original (Trey_Holoboard_*: 8 direcciones x 3 frames). La tabla en sí es un efecto 3D en el original:
	# aquí se dibuja como una línea holográfica bajo los pies (alternativa documentada).
	_tabla = Sprite2D.new()
	_tabla.texture = Data.tex("res://assets/trey/trey_holotabla.png")
	_tabla.hframes = 8
	_tabla.vframes = 3
	_tabla.centered = false
	_tabla.offset = Vector2(-20, -70)
	_tabla.visible = false
	add_child(_tabla)
	for i in 120:
		trail.append(global_position)

func _draw() -> void:
	draw_set_transform(Vector2(0, -2), 0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, 0.3))
	if en_tabla:
		# Holotabla: tabla holográfica bajo los pies (color del HoloboardLineMaterial)
		var p := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 90.0)
		draw_set_transform(Vector2(0, -7), 0, Vector2(1, 0.38))
		draw_circle(Vector2.ZERO, 19, Color(0.3, 0.95, 1.0, 0.22 * p))
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		var w := 17.0
		draw_line(Vector2(-w, -7), Vector2(w, -7), Color(0.12, 0.2, 0.3), 6.0)
		draw_line(Vector2(-w, -7), Vector2(w, -7), Color(0.35, 0.95, 1.0, p), 3.0)
		draw_line(Vector2(-w + 3, -4), Vector2(w - 3, -4), Color(0.3, 0.9, 1.0, 0.35 * p), 2.0)

func _process(delta: float) -> void:
	var v := dir_input
	if v.length() > 1.0:
		v = v.normalized()
	var nueva := position + v * velocidad * delta
	position = mapa.mover(position, nueva) if mapa != null else nueva
	if invuln > 0.0:
		invuln -= delta
		_spr.modulate.a = 0.4 if int(invuln * 20) % 2 == 0 else 1.0
	else:
		_spr.modulate.a = 1.0
	if sigilo > 0.0:
		sigilo -= delta
		_spr.modulate.a = 0.45
	_idle.modulate.a = _spr.modulate.a
	_lanzar.modulate.a = _spr.modulate.a
	if regen > 0.0:
		pv = min(pv_max, pv + regen * delta)
	if v.length() > 0.1:
		mirada = v.normalized()
		_col = _dir_col(v)
		_t += delta * (6.0 + 8.0 * v.length())
		_frame = int(_t) % 6
		_spr.visible = true
		_idle.visible = false
		_spr.frame = _frame * 8 + _col
		_dir_idle = _fila_idle(v)
		_t_idle = 0.0
	else:
		_t = 0.0
		_t_idle += delta * 7.0
		_spr.visible = false
		_idle.visible = true
		_idle.frame = _dir_idle * 7 + int(_t_idle) % 7
	if en_tabla:
		_spr.visible = false
		_idle.visible = false
		_lanzar.visible = false
		_tabla.visible = true
		if v.length() > 0.1:
			_col = _dir_col(v)
		_tabla.frame = (int(Time.get_ticks_msec() / 110) % 3) * 8 + _col
		_tabla.modulate.a = _spr.modulate.a
		queue_redraw()
	elif _t_lanzar > 0.0:
		_t_lanzar -= delta
		_spr.visible = false
		_idle.visible = false
		_lanzar.visible = true
		_lanzar.frame = _fila_lanzar * 5 + clampi(int((1.0 - _t_lanzar / 0.32) * 5.0), 0, 4)
	else:
		_lanzar.visible = false
	if not en_tabla and _tabla.visible:
		_tabla.visible = false
		queue_redraw()
	if global_position.distance_to(_ultimo_trail) > 4.0:
		_ultimo_trail = global_position
		trail.push_front(global_position)
		trail.pop_back()

func _dir_col(v: Vector2) -> int:
	var a := fposmod(rad_to_deg(v.angle()), 360.0)
	# 0 = derecha, 90 = abajo
	var sector := int(round(a / 45.0)) % 8
	return [3, 7, 1, 4, 2, 5, 0, 6][sector]

## Pose de lanzamiento del Holoken hacia una dirección
func animar_lanzamiento(dir: Vector2) -> void:
	_fila_lanzar = _fila_idle(dir)
	_dir_idle = _fila_lanzar
	_t_lanzar = 0.32

func curar(v: float) -> void:
	pv = min(pv_max, pv + v)

## Fila del reposo: 0 abajo, 1 arriba, 2 izquierda, 3 derecha (diagonales a la más cercana)
func _fila_idle(v: Vector2) -> int:
	if abs(v.x) > abs(v.y) * 1.1:
		return 2 if v.x < 0 else 3
	return 1 if v.y < 0 else 0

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

func dir_mirada() -> Vector2:
	return mirada
