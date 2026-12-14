extends RefCounted
## Grid espacial para consultas de proximidad (targeting, colisiones, separación).

var celda := 48.0
var _g := {}

func _init(tam := 48.0) -> void:
	celda = tam

func limpiar() -> void:
	_g.clear()

func clave(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / celda), floori(pos.y / celda))

func insertar(o, pos: Vector2) -> void:
	var k := clave(pos)
	if not _g.has(k):
		_g[k] = []
	_g[k].append(o)

## Objetos cuyo círculo (o.radio) toca el círculo (pos, r)
func consultar(pos: Vector2, r: float) -> Array:
	var res := []
	var c0 := clave(pos - Vector2(r, r))
	var c1 := clave(pos + Vector2(r, r))
	for x in range(c0.x - 1, c1.x + 2):
		for y in range(c0.y - 1, c1.y + 2):
			var k := Vector2i(x, y)
			if _g.has(k):
				for o in _g[k]:
					if o.global_position.distance_to(pos) <= r + o.radio:
						res.append(o)
	return res

func celdas() -> Dictionary:
	return _g
