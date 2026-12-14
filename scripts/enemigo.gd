extends Node2D
## Animon salvaje.

var id := ""
var nivel := 1
var pv := 10.0
var pv_max := 10.0
var vel := 50.0
var dano_contacto := 8.0
var radio := 12.0
var jefe := false
var empuje := Vector2.ZERO
var _spr: AnimatedSprite2D
var _golpe := 0.0
var celda := Vector2i.ZERO

func setup(especie: String, nv: int, es_jefe := false) -> void:
	id = especie
	nivel = nv
	jefe = es_jefe
	var st: Array = Data.animon[id]["stats"]
	pv_max = float(st[0]) * (0.4 + nv * 0.26)
	vel = 40.0 + float(st[5]) * 0.3 + nv * 0.6
	dano_contacto = 5.0 + nv * 0.35
	if jefe:
		pv_max *= 45.0
		vel *= 0.85
		dano_contacto *= 2.0
		scale = Vector2(2.2, 2.2)
	pv = pv_max
	radio = 12.0 * scale.x
	_spr = AnimatedSprite2D.new()
	_spr.centered = false
	_spr.sprite_frames = Data.frames(id)
	_spr.offset = Data.offset(id)
	_spr.play("down")
	_spr.frame = randi() % 4
	add_child(_spr)

func _draw() -> void:
	draw_set_transform(Vector2(0, -2), 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 12, Color(0, 0, 0, 0.28))
	if jefe:
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		var w := 40.0
		draw_rect(Rect2(-w / 2, 6, w, 4), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-w / 2, 6, w * pv / pv_max, 4), Color(1, 0.25, 0.3))

func paso(obj: Vector2, delta: float) -> void:
	var d := obj - global_position
	var v := d.normalized() * vel + empuje
	empuje = empuje.move_toward(Vector2.ZERO, 600.0 * delta)
	global_position += v * delta
	var an := "down"
	if abs(d.x) > abs(d.y):
		an = "left" if d.x < 0 else "right"
	else:
		an = "up" if d.y < 0 else "down"
	if _spr.animation != an:
		_spr.play(an)
	if _golpe > 0.0:
		_golpe -= delta
		_spr.modulate = Color(4, 4, 4) if _golpe > 0.0 else Color(1, 1, 1)

func herir(d: float, dir: Vector2) -> bool:
	pv -= d
	_golpe = 0.08
	if not jefe:
		empuje += dir * 140.0
	if jefe:
		queue_redraw()
	return pv <= 0.0
