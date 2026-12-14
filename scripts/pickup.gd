extends Node2D
## Objetos en el suelo: experiencia (Lumen), Bilia (captura) y curación.

var tipo := "xp"  # xp | bilia | cura
var valor := 1.0
var especie := ""
var nivel := 1
var atraido := false
var _spr: Sprite2D
var _t := 0.0

func _ready() -> void:
	_spr = Sprite2D.new()
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	match tipo:
		"xp":
			_spr.texture = Data.tex("res://assets/items/exp.png")
			_spr.scale = Vector2.ONE * (0.32 if valor < 5 else 0.48)
			if valor >= 20:
				_spr.modulate = Color(1.0, 0.8, 0.3)
		"bilia":
			_spr.texture = Data.tex("res://assets/items/bilia.png")
			_spr.scale = Vector2.ONE * 0.38
		"cura":
			_spr.texture = Data.tex("res://assets/items/heal.png")
			_spr.scale = Vector2.ONE * 0.55
	add_child(_spr)
	_t = randf() * 6.0

func _process(delta: float) -> void:
	_t += delta
	_spr.position.y = -4.0 + sin(_t * 4.0) * 2.0
	if tipo == "bilia":
		_spr.rotation = sin(_t * 3.0) * 0.2
