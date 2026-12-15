extends RefCounted
## 0.15: estado del modo Historia (capítulo 1 de LumenTale: Pueblo Iris / Borgo Iride).
## Guarda en Meta.datos["historia"]: paso actual, nodo donde se reanuda, variables de los eventos y misiones.

const Meta := preload("res://scripts/meta/meta.gd")

static var datos := {}
static var combate := {}        # combate pendiente de la historia (se juega como partida survivor)
static var resultado := ""      # "victoria" / "derrota" al volver de la partida

static func _asegurar() -> void:
	if datos.is_empty():
		datos = JSON.parse_string(FileAccess.get_file_as_string("res://data/historia_datos.json"))
	Meta._asegurar()
	if not Meta.datos.has("historia"):
		Meta.datos["historia"] = {"paso": 0, "nodo": "", "vars": {}, "misiones": {}, "visto": false}

static func estado() -> Dictionary:
	_asegurar()
	return Meta.datos["historia"]

static func pasos() -> Array:
	_asegurar()
	return datos["pasos"]

static func evento(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/eventos/%s.json" % id))

static func reiniciar() -> void:
	_asegurar()
	Meta.datos["historia"] = {"paso": 0, "nodo": "", "vars": {}, "misiones": {}, "visto": true}
	combate = {}
	resultado = ""
	Meta.guardar()

static func guardar() -> void:
	Meta.guardar()

static func var_g(k: String):
	return estado()["vars"].get(k, 0)

static func var_p(k: String, v) -> void:
	estado()["vars"][k] = v

## Fondo de una escena según el lugar del evento original
static func fondo(paso_id: String, lugar := "") -> String:
	var l := lugar.to_lower()
	if l.contains("anispace"):
		return "res://assets/historia/fondo/cielo.jpg"
	if l.contains("bosco") or l.contains("percorso"):
		return "res://assets/historia/fondo/bosque.jpg"
	if l.contains("kapan") or l.contains("lab"):
		return "res://assets/historia/fondo/interior.jpg"
	if l.contains("borgo") or l.contains("iride"):
		return "res://assets/historia/fondo/pueblo.jpg"
	if paso_id.contains("_bid") or paso_id.contains("bidp"):
		return "res://assets/historia/fondo/pueblo_destruido.jpg"
	if paso_id.contains("_br_") or paso_id.begins_with("br_") or paso_id.contains("_pc_"):
		return "res://assets/historia/fondo/bosque.jpg"
	return "res://assets/historia/fondo/pueblo.jpg"

## Mapa survivor donde se juega cada combate de la historia
static func mapa_combate(paso_id: String) -> String:
	if paso_id.contains("_bid"):
		return "ruta5"
	return "ruta1"

static func capitulo_completo() -> bool:
	return int(estado()["paso"]) >= pasos().size()

static func progreso_texto() -> String:
	return "%d/%d escenas" % [mini(int(estado()["paso"]), pasos().size()), pasos().size()]
