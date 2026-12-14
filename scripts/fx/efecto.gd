extends Node2D
## Onda expansiva o texto flotante (reutilizable por pool).

static var FUENTE: Font

var tipo := "onda"
var color := Color.WHITE
var radio := 40.0
var dur := 0.35
var texto := ""
var textura: Texture2D
var escala := 1.0
var textura2: Texture2D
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
	if tipo == "texto" or tipo == "icono":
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
	elif tipo == "icono":
		# icono original (StatUp/StatDown, EffectivenessRing, NoEffect, Reflect) con texto opcional
		var a: float = 1.0 - k * k
		var tam: Vector2 = textura.get_size() * escala * (1.0 + 0.25 * (1.0 - min(k * 4.0, 1.0)))
		draw_texture_rect(textura, Rect2(-tam / 2.0, tam), false, Color(color, a))
		if texto != "":
			draw_string_outline(FUENTE, Vector2(tam.x / 2.0 + 2, 5), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0, 0, 0, a))
			draw_string(FUENTE, Vector2(tam.x / 2.0 + 2, 5), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, a))
	elif tipo == "anillo":
		# EffectivenessRing original que se expande
		var tam2: Vector2 = textura.get_size() * escala * (0.6 + k)
		draw_texture_rect(textura, Rect2(-tam2 / 2.0, tam2), false, Color(color, 1.0 - k))
	elif tipo == "captura":
		# Holoken original: contorno que gira, se llena y aparece el icono de capturado
		var t1: float = clamp(k / 0.7, 0.0, 1.0)
		var tam3 := Vector2(52, 52)
		draw_set_transform(Vector2.ZERO, t1 * TAU * 0.5, Vector2.ONE)
		draw_texture_rect(textura, Rect2(-tam3 / 2.0, tam3), false, Color(1, 1, 1, 1.0 - max(0.0, k - 0.8) * 5.0))
		draw_texture_rect(textura2, Rect2(-tam3 / 2.0 * t1, tam3 * t1), false, Color(color, t1 * (1.0 - max(0.0, k - 0.8) * 5.0)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif tipo == "texto":
		var c := Color(color, 1.0 - k * k)
		draw_string_outline(FUENTE, Vector2(-20, 0), texto, HORIZONTAL_ALIGNMENT_CENTER, 40, 13, 3, Color(0, 0, 0, c.a))
		draw_string(FUENTE, Vector2(-20, 0), texto, HORIZONTAL_ALIGNMENT_CENTER, 40, 13, c)
