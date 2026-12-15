extends Node2D
## Objeto en el suelo: experiencia (Lumen), Bilia (captura) o curación. Reutilizable por pool.

var tipo := "xp"  # xp | bilia | cura | objeto | cofre
var valor := 1.0
var especie := ""
var nivel := 1
var atraido := false
var _spr: Sprite2D
var _t := 0.0

func _ready() -> void:
	_spr = Sprite2D.new()
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_spr)

func setup(p_tipo: String, p_valor: float, p_especie := "", p_nivel := 1) -> void:
	tipo = p_tipo
	valor = p_valor
	especie = p_especie
	nivel = p_nivel
	atraido = false
	_t = randf() * 6.0
	_spr.rotation = 0.0
	_spr.modulate = Color.WHITE
	match tipo:
		"xp":
			_spr.texture = Data.tex("res://assets/items/exp.png")
			_actualizar_xp()
		"bilia":
			# valor 1 = Bilia de un Animon perdido (icono original de la Bilia perdida)
			_spr.texture = Data.tex("res://assets/items/obj/bilia_lost.png" if valor > 0.5 else "res://assets/items/bilia.png")
			_spr.scale = Vector2.ONE * (0.42 if valor > 0.5 else 0.38)
		"cura":
			_spr.texture = Data.tex("res://assets/items/heal.png")
			_spr.scale = Vector2.ONE * 0.55
		"objeto":
			_spr.texture = Data.tex(Data.objetos[especie]["icono"]) if Data.objetos.has(especie) and Data.objetos[especie]["icono"] != "" else Data.tex("res://assets/items/heal.png")
			_spr.scale = Vector2.ONE * 0.45
		"cofre":
			_spr.texture = Data.tex("res://assets/items/cofres/%s.png" % especie)
			_spr.scale = Vector2.ONE * (0.6 if especie == "jefe" else 0.45)

func sumar_xp(v: float) -> void:
	valor += v
	_actualizar_xp()

func _actualizar_xp() -> void:
	_spr.scale = Vector2.ONE * (0.32 if valor < 5 else 0.48)
	_spr.modulate = Color(1.0, 0.8, 0.3) if valor >= 20 else Color.WHITE

func _process(delta: float) -> void:
	_t += delta
	_spr.position.y = -4.0 + sin(_t * 4.0) * 2.0
	if tipo == "bilia" or tipo == "cofre":
		_spr.rotation = sin(_t * 3.0) * (0.2 if tipo == "bilia" else 0.06)
