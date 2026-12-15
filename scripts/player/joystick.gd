extends Control
## Joystick virtual táctil.
## Modo flotante: aparece donde tocas (mitad izquierda o derecha según Opciones).
## Modo fijo: base en la pieza "joystick" del HUD (editable con el editor de HUD).

var hud
var activo := false
var origen := Vector2.ZERO
var actual := Vector2.ZERO
var idx := -1
const RADIO := 70.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func radio() -> float:
	if Opciones.g("joy_modo") == "fijo" and hud:
		return hud.radio_joystick() * 0.8
	return RADIO * float(Opciones.g("joy_tam"))

func vector() -> Vector2:
	if not activo:
		return Vector2.ZERO
	var d := actual - origen
	return (d / radio()).limit_length(1.0)

func _en_zona(pos: Vector2) -> bool:
	if hud and hud.has_method("toca_boton") and hud.toca_boton(pos):
		return false
	if Opciones.g("joy_modo") == "fijo" and hud:
		return pos.distance_to(hud.centro_joystick()) <= hud.radio_joystick() * 1.6
	var w := get_viewport_rect().size.x
	if Opciones.g("joy_lado") == "derecha":
		return pos.x > w * 0.4
	return pos.x < w * 0.6

func _input(event: InputEvent) -> void:
	if get_tree().paused or (hud and hud.modo_edicion):
		activo = false
		idx = -1
		return
	if event is InputEventScreenTouch:
		if event.pressed and idx == -1 and _en_zona(event.position):
			idx = event.index
			activo = true
			origen = hud.centro_joystick() if (Opciones.g("joy_modo") == "fijo" and hud) else event.position
			actual = event.position
		elif not event.pressed and event.index == idx:
			idx = -1
			activo = false
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == idx:
		actual = event.position
		queue_redraw()

func _draw() -> void:
	if not activo:
		return
	var o := origen - global_position
	var r := radio()
	draw_circle(o, r, Color(1, 1, 1, 0.12))
	draw_arc(o, r, 0, TAU, 48, Color(1, 1, 1, 0.35), 3)
	draw_circle(o + vector() * r, r * 0.43, Color(1, 1, 1, 0.45))
