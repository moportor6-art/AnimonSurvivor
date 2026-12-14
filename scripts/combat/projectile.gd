extends Node2D
## Proyectil de skill (color según el tipo). Reutilizable por pool.

var vel := Vector2.ZERO
var dano := 10.0
var tipo := 0
var perfora := 0
var area := 0.0
var vida := 1.6
var radio := 7.0
var color := Color.WHITE
var golpeados := {}
var skill := {}
var autor = null
var _t := 0.0

func _ready() -> void:
	z_index = 1

func reiniciar() -> void:
	golpeados.clear()
	_t = 0.0

func _process(delta: float) -> void:
	position += vel * delta
	vida -= delta
	_t += delta
	rotation = vel.angle()
	queue_redraw()

func _draw() -> void:
	var r := radio * (1.0 + 0.15 * sin(_t * 30.0))
	draw_circle(Vector2(-radio * 1.2, 0), r * 0.55, Color(color, 0.25))
	draw_circle(Vector2.ZERO, r * 1.5, Color(color, 0.25))
	draw_circle(Vector2.ZERO, r, color)
	draw_circle(Vector2.ZERO, r * 0.45, Color(1, 1, 1, 0.9))
