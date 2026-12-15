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
## 0.16: personaje jugable (Trey u otro con sus sprites originales de 4 direcciones)
var personaje := "trey"
var _pj: Sprite2D
var _pj_frames: Array = []
var _pj_fila := 0
var _pj_t := 0.0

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
		_dibujar_tabla()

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
		_tabla.position.y = -10.0 + 2.0 * sin(Time.get_ticks_msec() / 160.0)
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
	if _pj != null:
		_animar_pj(v, delta)
	if global_position.distance_to(_ultimo_trail) > 4.0:
		_ultimo_trail = global_position
		trail.push_front(global_position)
		trail.pop_back()

func usar_personaje(id: String) -> void:
	personaje = id
	if id == "trey" or not FileAccess.file_exists("res://assets/personajes/%s.json" % id):
		personaje = "trey"
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/personajes/%s.json" % id))
	_pj = Sprite2D.new()
	_pj.texture = Data.tex("res://assets/personajes/%s.png" % id)
	_pj.hframes = int(d["columnas"])
	_pj.vframes = (d["frames"] as Array).size()  # 8 filas; 12 si trae la animación de poder (Nada)
	_pj_frames = d["frames"]
	var celda: Array = d["celda"]
	var esc := 1.0
	for p in JSON.parse_string(FileAccess.get_file_as_string("res://data/contratos.json"))["personajes"]:
		if p["id"] == id:
			esc = float(p.get("escala", 1.0))
	_pj.scale = Vector2(esc, esc)
	_pj.centered = false
	_pj.offset = Vector2(-float(celda[0]) * 0.5, -float(celda[1]) + 2.0)
	add_child(_pj)

var _pj_poder_t := 0.0

## Animación de usar su poder (filas 8-11 de la hoja, si el personaje la tiene)
func animar_poder(seg: float) -> void:
	_pj_poder_t = seg
	_pj_t = 0.0

## Animación del personaje no-Trey: filas 0-3 andar (abajo, arriba, izq, der), 4-7 reposo
func _animar_pj(v: Vector2, delta: float) -> void:
	_spr.visible = false
	_idle.visible = false
	_lanzar.visible = false
	_tabla.visible = false
	_pj.visible = true
	_pj.modulate.a = _spr.modulate.a
	var anda := v.length() > 0.1 and not en_tabla
	if v.length() > 0.1:
		_pj_fila = _fila_idle(v)
	var fila := _pj_fila + (0 if anda else 4)
	# 1.0: animación de poder original (Nada_Powers_*) mientras dura la habilidad
	if _pj_poder_t > 0.0 and _pj_frames.size() >= 12:
		_pj_poder_t -= delta
		fila = 8 + _pj_fila
	var n := maxi(1, int(_pj_frames[fila]))
	_pj_t += delta * (9.0 if anda else 6.0)
	_pj.frame = fila * _pj.hframes + (int(_pj_t) % n)
	_pj.position.y = (-10.0 + 2.0 * sin(Time.get_ticks_msec() / 160.0)) if en_tabla else 0.0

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

## Holotabla: tabla holográfica (color del HoloboardLineMaterial original) orientada según la marcha, en perspectiva,
## con estela. Trey va subido encima (el sprite se eleva unos píxeles), así que la tabla siempre se ve.
func _dibujar_tabla() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var p := 0.8 + 0.2 * sin(t * 11.0)
	var ang := mirada.angle()
	# perspectiva 3/4: lo que va hacia arriba/abajo se acorta
	var dir := Vector2(cos(ang), sin(ang) * 0.55)
	var lado := Vector2(-sin(ang), cos(ang) * 0.55) * 10.0
	var largo := 28.0
	var c := Vector2(0, -20)
	# estela de luz detrás
	for i in range(1, 5):
		var o := c - dir * (largo * 0.6 + i * 9.0)
		draw_line(o - lado * 0.6, o + lado * 0.6, Color(0.35, 1.0, 1.0, 0.25 / i), 3.0)
	# sombra y halo
	draw_set_transform(Vector2(0, -2), 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 30, Color(0.3, 0.95, 1.0, 0.18 * p))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	# tabla (rombo redondeado) con borde y líneas holográficas
	var a := c + dir * largo
	var b := c - dir * largo
	var pts := PackedVector2Array([a, c + lado, b, c - lado])
	var curva := PackedVector2Array()
	for i in 4:
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[(i + 1) % 4]
		for k in 5:
			curva.append(p0.lerp(p1, k / 5.0) + (c - p0.lerp(p1, k / 5.0)) * (0.12 * sin(PI * k / 5.0)))
	draw_colored_polygon(curva, Color(0.06, 0.22, 0.32, 0.92))
	curva.append(curva[0])
	draw_polyline(curva, Color(0.45, 1.0, 1.0, p), 2.5)
	for k in [-0.5, 0.0, 0.5]:
		var q: Vector2 = c + dir * largo * k
		draw_line(q - lado * (1.0 - abs(k)) * 0.8, q + lado * (1.0 - abs(k)) * 0.8, Color(0.4, 1.0, 1.0, 0.55 * p), 1.5)
