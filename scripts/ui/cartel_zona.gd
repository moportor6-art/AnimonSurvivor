extends Control
## Cartel con el nombre de la zona al entrar (1.0), como en el original: letras grandes espaciadas abajo a la
## izquierda con una línea debajo que se dibuja, y se desvanece a los pocos segundos.

var texto := ""
var _t := -1.0
const DUR := 4.5
var _fuente: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuente = get_theme_default_font()

func mostrar(nombre: String) -> void:
	texto = " ".join(nombre.to_upper().split(""))
	_t = 0.0

func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	if _t > DUR:
		_t = -1.0
	queue_redraw()

func _draw() -> void:
	if _t < 0.0 or texto == "":
		return
	var a := clampf(_t / 0.5, 0.0, 1.0) * clampf((DUR - _t) / 0.8, 0.0, 1.0)
	var col := Color(0.92, 0.92, 0.88, a)
	draw_string_outline(_fuente, Vector2(0, size.y * 0.6), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, 6, Color(0, 0, 0, 0.45 * a))
	draw_string(_fuente, Vector2(0, size.y * 0.6), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, col)
	var largo := clampf(_t / 1.2, 0.0, 1.0) * size.x
	draw_line(Vector2(0, size.y * 0.85), Vector2(largo, size.y * 0.85), col, 3.0)
