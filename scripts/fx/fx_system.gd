extends Node
## FxSystem: ondas y textos flotantes con pooling.

const Efecto := preload("res://scripts/fx/efecto.gd")
const Pool := preload("res://scripts/core/pool.gd")

var _pool
var textos_activos := 0

func setup(mundo: Node2D) -> void:
	_pool = Pool.new(func(): return Efecto.new(), mundo)

func _iniciar(pos: Vector2, tipo: String, color: Color, dur: float):
	var fx = _pool.obtener()
	fx.global_position = pos
	fx.tipo = tipo
	fx.color = color
	fx.dur = dur
	fx.reiniciar(self)
	return fx

func onda(pos: Vector2, color: Color, radio: float) -> void:
	var fx = _iniciar(pos, "onda", color, 0.35)
	fx.radio = radio

func texto(pos: Vector2, t: String, color: Color, dur := 0.55) -> void:
	if textos_activos >= Config.i("fx", "max_textos"):
		return
	textos_activos += 1
	var fx = _iniciar(pos, "texto", color, dur)
	fx.texto = t

func icono(pos: Vector2, nombre: String, color := Color.WHITE, dur := 0.7, escala := 0.35, t := "") -> void:
	if textos_activos >= Config.i("fx", "max_textos"):
		return
	textos_activos += 1
	var fx = _iniciar(pos, "icono", color, dur)
	fx.textura = _tex(nombre)
	fx.escala = escala
	fx.texto = t

func anillo(pos: Vector2, color: Color) -> void:
	var fx = _iniciar(pos, "anillo", color, 0.35)
	fx.textura = _tex("eficacia")
	fx.escala = 0.45

func captura(pos: Vector2, color := Color(1, 0.6, 0.2)) -> void:
	var fx = _iniciar(pos, "captura", color, 1.0)
	fx.textura = _tex("holoken_contorno")
	fx.textura2 = _tex("holoken_lleno")

var _texturas := {}
func _tex(n: String) -> Texture2D:
	if not _texturas.has(n):
		_texturas[n] = load("res://assets/ui/hud/%s.png" % n)
	return _texturas[n]

func terminado(fx) -> void:
	if fx.tipo == "texto" or fx.tipo == "icono":
		textos_activos -= 1
	_pool.liberar(fx)
