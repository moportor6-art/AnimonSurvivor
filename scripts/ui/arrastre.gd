extends Node
## Desplazamiento táctil global (0.18): arrastrar con el dedo (o el ratón) sobre cualquier ScrollContainer,
## también empezando encima de un botón. Si el gesto fue un arrastre, el botón no se pulsa al soltar.
## Tiene inercia suave. Lo crea el autoload Opciones, así funciona en todos los menús.

const ZONA_MUERTA := 12.0
const FRENADO := 5.0

var _sc: ScrollContainer = null
var _inicio := Vector2.ZERO
var _arrastrando := false
var _toque := false
var _vel := Vector2.ZERO
var _inercia: ScrollContainer = null
var _ultimo_t := 0
var _bloq := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.index != 0:
			return
		if e.pressed:
			_toque = true
			_bloq = false
		elif _arrastrando:
			_bloq = true
		_boton(e.pressed, e.position)
	elif e is InputEventScreenDrag:
		if e.index == 0:
			_mover(e.position, e.relative)
	elif _toque:
		# eventos de ratón emulados del toque: el soltar tras un arrastre no debe pulsar el botón
		if e is InputEventMouseButton and not e.pressed:
			if _bloq:
				get_viewport().set_input_as_handled()
			_toque = false
			_bloq = false
		elif e is InputEventMouseMotion and _arrastrando:
			get_viewport().set_input_as_handled()
		return
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_boton(e.pressed, e.position)
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_mover(e.position, e.relative)

func _boton(pulsado: bool, pos: Vector2) -> void:
	if pulsado:
		_sc = scroll_en(get_tree().root, pos)
		if _sc != null and _sobre_control_propio(_sc, pos):
			_sc = null
		_inicio = pos
		_arrastrando = false
		_vel = Vector2.ZERO
		_inercia = null
	else:
		if _arrastrando:
			get_viewport().set_input_as_handled()
			if _sc != null and is_instance_valid(_sc) and _vel.length() > 60.0:
				_inercia = _sc
		_sc = null
		_arrastrando = false

func _mover(pos: Vector2, rel: Vector2) -> void:
	if _sc == null or not is_instance_valid(_sc):
		return
	if not _arrastrando and pos.distance_to(_inicio) > ZONA_MUERTA:
		_arrastrando = true
		var pulsado := get_viewport().gui_get_focus_owner()
		if pulsado is BaseButton:
			pulsado.release_focus()
	if _arrastrando:
		var r := _local(_sc, rel)
		desplazar(_sc, -r)
		var ahora := Time.get_ticks_msec()
		var dt: float = max(0.008, (ahora - _ultimo_t) / 1000.0)
		_ultimo_t = ahora
		_vel = _vel.lerp(-r / dt, 0.5)
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if _inercia == null:
		return
	if not is_instance_valid(_inercia) or not _inercia.is_visible_in_tree():
		_inercia = null
		return
	desplazar(_inercia, _vel * delta)
	_vel = _vel.lerp(Vector2.ZERO, clampf(FRENADO * delta, 0.0, 1.0))
	if _vel.length() < 20.0:
		_inercia = null

## Pasa un desplazamiento en pantalla a las coordenadas del contenedor (por si está escalado)
static func _local(sc: Control, rel: Vector2) -> Vector2:
	var esc := sc.get_global_transform_with_canvas().get_scale()
	return Vector2(rel.x / maxf(esc.x, 0.01), rel.y / maxf(esc.y, 0.01))

static func desplazar(sc: ScrollContainer, d: Vector2) -> void:
	if sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		sc.scroll_vertical = int(round(sc.scroll_vertical + d.y))
	if sc.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		sc.scroll_horizontal = int(round(sc.scroll_horizontal + d.x))

static func puede(sc: ScrollContainer) -> bool:
	if sc.get_child_count() == 0:
		return false
	var c := sc.get_child(0) as Control
	if c == null:
		return false
	var m := c.get_combined_minimum_size()
	return m.y > sc.size.y + 1.0 or m.x > sc.size.x + 1.0

## El ScrollContainer visible y desplazable bajo el punto (el de la capa más alta y más interior)
static func scroll_en(root: Node, pos: Vector2) -> ScrollContainer:
	var mejor: ScrollContainer = null
	var capa_mejor := -1000000
	for n in root.find_children("*", "ScrollContainer", true, false):
		var sc := n as ScrollContainer
		if not sc.is_visible_in_tree() or not puede(sc):
			continue
		var t := sc.get_global_transform_with_canvas()
		var r := Rect2(t.origin, sc.size * t.get_scale())
		if not r.has_point(pos):
			continue
		var capa := _capa(sc)
		if capa >= capa_mejor:
			capa_mejor = capa
			mejor = sc
	return mejor

## Deslizadores y campos de texto conservan su propio arrastre
static func _sobre_control_propio(sc: Node, pos: Vector2) -> bool:
	for n in sc.find_children("*", "Control", true, false):
		if not (n is Slider or n is TextEdit or n is LineEdit or n is ScrollBar):
			continue
		var c := n as Control
		if not c.is_visible_in_tree():
			continue
		var t := c.get_global_transform_with_canvas()
		if Rect2(t.origin, c.size * t.get_scale()).has_point(pos):
			return true
	return false

static func _capa(n: Node) -> int:
	var p := n
	while p != null:
		if p is CanvasLayer:
			return (p as CanvasLayer).layer
		p = p.get_parent()
	return 0
