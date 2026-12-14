extends Node2D
## Onda expansiva o texto flotante (reutilizable por pool).

static var FUENTE: Font

var tipo := "onda"
var color := Color.WHITE
var radio := 40.0
var dur := 0.35
var texto := ""
var _t := 0.0
var _sistema

func _ready() -> void:
	z_index = 2
	if FUENTE == null:
		FUENTE = load("res://assets/fonts/SairaCondensed-Bold.ttf")

func reiniciar(sistema) -> void:
	_sistema = sistema
	_t = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	if tipo == "texto":
		position.y -= 30.0 * delta
	if _t >= dur:
		_sistema.terminado(self)
		return
	queue_redraw()

func _draw() -> void:
	var k: float = clamp(_t / dur, 0.0, 1.0)
	if tipo == "onda":
		draw_circle(Vector2.ZERO, radio * k, Color(color, 0.25 * (1.0 - k)))
		draw_arc(Vector2.ZERO, radio * k, 0, TAU, 40, Color(color, 1.0 - k), 3.0)
	elif tipo == "texto":
		var c := Color(color, 1.0 - k * k)
		draw_string_outline(FUENTE, Vector2(-20, 0), texto, HORIZONTAL_ALIGNMENT_CENTER, 40, 13, 3, Color(0, 0, 0, c.a))
		draw_string(FUENTE, Vector2(-20, 0), texto, HORIZONTAL_ALIGNMENT_CENTER, 40, 13, c)
