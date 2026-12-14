extends Node
## Parámetros de balance cargados desde data/balance.json.
## Uso: Config.g("enemigos", "pv_base")

var d: Dictionary = {}

func _ready() -> void:
	cargar()

func cargar() -> void:
	var fa := FileAccess.open("res://data/balance.json", FileAccess.READ)
	if fa == null:
		push_error("No se pudo abrir data/balance.json")
		return
	d = JSON.parse_string(fa.get_as_text())

func g(seccion: String, clave: String, defecto = null):
	if d.has(seccion) and d[seccion].has(clave):
		return d[seccion][clave]
	push_warning("Config faltante: %s.%s" % [seccion, clave])
	return defecto

func f(seccion: String, clave: String) -> float:
	return float(g(seccion, clave, 0.0))

func i(seccion: String, clave: String) -> int:
	return int(g(seccion, clave, 0))

func seccion(nombre: String) -> Dictionary:
	return d.get(nombre, {})
