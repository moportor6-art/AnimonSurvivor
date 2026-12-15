extends Control
## Rastreador de misiones como el del original (1.0): arriba a la izquierda, rombo naranja con «!» para la misión
## principal y escudo turquesa para las secundarias, con el título y el objetivo en una cápsula oscura.
## En una partida normal muestra las misiones del mapa que faltan (secundarias); en un combate de historia, la
## misión principal del capítulo.

const Contratos := preload("res://scripts/meta/contratos.gd")

var misiones = null       # scripts/progression/misiones.gd
var principal := {}       # {titulo, objetivo} en los combates de historia
var _filas: Array = []    # [{icono: "principal"/"secundaria", titulo, objetivo}]
var _t := 0.0
var _fuente: Font
var _ic_principal: Texture2D = preload("res://assets/ui/original/mision_principal.png")
var _ic_secundaria: Texture2D = preload("res://assets/ui/original/mision_icono.png")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuente = get_theme_default_font()

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	_filas.clear()
	if not principal.is_empty():
		_filas.append({"icono": "principal", "titulo": str(principal.get("titulo", "")), "objetivo": str(principal.get("objetivo", ""))})
	if misiones != null:
		var n := 0
		for m in misiones.lista:
			if Contratos.completada(m["id"]) or str(m["tipo"]) in ["desafio"]:
				continue
			var obj := str(m.get("desc", ""))
			if str(m["tipo"]) != "ganar":
				var p: Array = misiones.progreso(m)
				obj += "  %d/%d" % [mini(int(p[0]), int(p[1])), int(p[1])]
			_filas.append({"icono": "secundaria", "titulo": str(m.get("nombre", "")), "objetivo": obj})
			n += 1
			if n >= (1 if not principal.is_empty() else 2):
				break
	queue_redraw()

func _draw() -> void:
	var y := 0.0
	for f in _filas:
		var c := Vector2(14, y + 16)
		# punto blanco a la izquierda y el icono de la misión
		draw_circle(Vector2(3, c.y), 3.5, Color(0.95, 0.95, 0.95))
		var ic := c + Vector2(18, 0)
		# iconos originales: rombo naranja (principal) y escudo con «!» teñido de turquesa (secundaria)
		if f["icono"] == "principal":
			draw_texture_rect(_ic_principal, Rect2(ic - Vector2(16, 16), Vector2(32, 32)), false)
			draw_string(_fuente, ic + Vector2(-2.5, 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
		else:
			draw_texture_rect(_ic_secundaria, Rect2(ic - Vector2(11, 15), Vector2(22, 30)), false, Color(0.35, 0.95, 0.85))
		# título y cápsula con el objetivo
		draw_string_outline(_fuente, Vector2(44, c.y + 7), str(f["titulo"]), HORIZONTAL_ALIGNMENT_LEFT, size.x - 44, 20, 4, Color(0, 0, 0, 0.7))
		draw_string(_fuente, Vector2(44, c.y + 7), str(f["titulo"]), HORIZONTAL_ALIGNMENT_LEFT, size.x - 44, 20, Color.WHITE)
		var obj := str(f["objetivo"])
		if obj != "":
			var w: float = minf(size.x - 40, _fuente.get_string_size(obj, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20)
			draw_rect(Rect2(40, c.y + 14, w, 24), Color(0.08, 0.1, 0.14, 0.78))
			draw_string(_fuente, Vector2(50, c.y + 31), obj, HORIZONTAL_ALIGNMENT_LEFT, w - 16, 15, Color(0.95, 0.95, 0.95))
		y += 58.0
