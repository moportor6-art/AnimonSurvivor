extends Control
## Joystick virtual táctil (mitad izquierda de la pantalla).

var activo := false
var origen := Vector2.ZERO
var actual := Vector2.ZERO
var idx := -1
const RADIO := 70.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func vector() -> Vector2:
	if not activo:
		return Vector2.ZERO
	var d := actual - origen
	return (d / RADIO).limit_length(1.0)

func _input(event: InputEvent) -> void:
	if get_tree().paused:
		activo = false
		return
	if event is InputEventScreenTouch:
		if event.pressed and idx == -1 and event.position.x < get_viewport_rect().size.x * 0.6:
			idx = event.index
			activo = true
			origen = event.position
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
	draw_circle(o, RADIO, Color(1, 1, 1, 0.12))
	draw_arc(o, RADIO, 0, TAU, 48, Color(1, 1, 1, 0.35), 3)
	draw_circle(o + vector() * RADIO, 30, Color(1, 1, 1, 0.45))
