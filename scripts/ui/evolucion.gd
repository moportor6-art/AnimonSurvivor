extends Control
## Escena de evolución con recursos originales (Icona_Syncro, CircleOutline, iconos y cartas de los Animon).
## Adaptación: el original usa una escena 3D (evolutionscene); aquí se compone en 2D con sus texturas. Toca para saltar.

signal terminado

const Kit := preload("res://scripts/ui/ui_kit.gd")
const DUR := 2.8

var viejo := ""
var nuevo := ""
var _t := 0.0
var _syncro: TextureRect
var _circulo: TextureRect
var _icono: TextureRect
var _carta: TextureRect
var _texto: Label
var _cambiado := false

func abrir(v: String, n: String) -> void:
	viejo = v
	nuevo = n
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fondo := ColorRect.new()
	fondo.color = Color(Kit.MARINO, 0.9)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	_carta = _imagen(Data.tex(Data.animon[nuevo].get("carta", "")), Vector2(300, 420))
	_carta.modulate.a = 0.0
	_syncro = _imagen(Kit.tex("syncro"), Vector2(420, 420))
	_syncro.modulate = Color(Kit.NARANJA, 0.55)
	_circulo = _imagen(Kit.tex("circulo"), Vector2(200, 200))
	_circulo.modulate = Color(Kit.CREMA, 0.0)
	_icono = _imagen(Data.icono(viejo), Vector2(200, 200))
	_texto = Kit.label(34)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_texto.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_texto.position.y = -110
	_texto.text = "¡%s está evolucionando!" % Data.animon[viejo]["nombre"]
	add_child(_texto)

func _imagen(t: Texture2D, tam: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.size = tam
	r.pivot_offset = tam / 2.0
	r.set_anchors_preset(Control.PRESET_CENTER)
	r.position = -tam / 2.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r

func _process(delta: float) -> void:
	_t += delta
	var vp := get_viewport_rect().size
	position = Vector2.ZERO
	size = vp
	get_child(0).size = vp
	for n in [_carta, _syncro, _circulo, _icono]:
		n.position = vp / 2.0 - n.size / 2.0 + Vector2(0, -30)
	_syncro.rotation += delta * (2.0 + _t * 3.0)
	if _t < 1.3:
		var b: float = 1.0 + 2.5 * (_t / 1.3) * (0.5 + 0.5 * sin(_t * 18.0))
		_icono.modulate = Color(b, b, b)
	elif not _cambiado:
		_cambiado = true
		_icono.texture = Data.icono(nuevo)
		_icono.modulate = Color(3, 3, 3)
		_texto.text = "¡%s evolucionó a %s!" % [Data.animon[viejo]["nombre"], Data.animon[nuevo]["nombre"]]
		_texto.add_theme_color_override("font_color", Kit.NARANJA)
	else:
		var k: float = clamp((_t - 1.3) / 0.6, 0.0, 1.0)
		_icono.modulate = Color(3, 3, 3).lerp(Color.WHITE, k)
		_circulo.scale = Vector2.ONE * (1.0 + k * 1.6)
		_circulo.modulate.a = (1.0 - k) * 0.9
		_carta.modulate.a = k * 0.35
	if _t >= DUR:
		set_process(false)
		terminado.emit()

func _gui_input(ev: InputEvent) -> void:
	if (ev is InputEventMouseButton or ev is InputEventScreenTouch) and ev.pressed and _t > 0.4:
		_t = DUR
