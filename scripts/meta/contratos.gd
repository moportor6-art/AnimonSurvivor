extends RefCounted
## 0.16: personajes jugables, misiones por mapa y desafíos (data/contratos.json).
## El progreso se guarda en Meta (contadores "mision_<id>", "misiones", "desafio_<id>_<mapa>", "desafios_superados").

const Meta := preload("res://scripts/meta/meta.gd")

static var defs := {}
static var personaje := "trey"   # elegido para la próxima partida
static var desafio := ""         # "" = sin desafío

static func _asegurar() -> void:
	if not defs.is_empty():
		return
	defs = JSON.parse_string(FileAccess.get_file_as_string("res://data/contratos.json"))
	Meta._asegurar()
	personaje = str(Meta.datos.get("personaje", "trey"))
	if not desbloqueado(personaje):
		personaje = "trey"
	Meta.maximo("personajes", n_personajes())

# ---------------------------------------------------------------- personajes
static func actual() -> String:
	_asegurar()
	return personaje

static func personajes() -> Array:
	_asegurar()
	return defs["personajes"]

static func pj(id: String) -> Dictionary:
	for p in personajes():
		if p["id"] == id:
			return p
	return personajes()[0]

static func desbloqueado(id: String) -> bool:
	_asegurar()
	if Meta.dev_todo():
		return true
	var d: Dictionary = pj(id).get("desbloqueo", {})
	if d.is_empty():
		return true
	if d.has("mision"):
		return completada(str(d["mision"]))
	if d.has("misiones"):
		return Meta.contador("misiones") >= int(d["misiones"])
	if d.has("desafios"):
		return Meta.contador("desafios_superados") >= int(d["desafios"])
	return false

static func requisito(id: String) -> String:
	var d: Dictionary = pj(id).get("desbloqueo", {})
	if d.has("mision"):
		var m := mision(str(d["mision"]))
		return "Misión «%s» (%s): %s" % [m.get("nombre", "?"), Data.mapa_def(m.get("mapa", "")).get("nombre", "?"), m.get("desc", "")]
	if d.has("misiones"):
		return "Completa %d misiones (%d/%d)" % [int(d["misiones"]), Meta.contador("misiones"), int(d["misiones"])]
	if d.has("desafios"):
		return "Supera %d desafíos (%d/%d)" % [int(d["desafios"]), Meta.contador("desafios_superados"), int(d["desafios"])]
	return ""

static func elegir_personaje(id: String) -> void:
	if not desbloqueado(id):
		return
	personaje = id
	Meta.datos["personaje"] = id
	Meta.guardar()

static func n_personajes() -> int:
	var n := 0
	for p in personajes():
		if desbloqueado(p["id"]):
			n += 1
	return n

## Multiplicador o suma de la pasiva del personaje elegido
## 0.19: beneficios temporales de la partida (campamento conquistado): {clave: multiplicador}
static var temporales := {}

static func temporal(k: String) -> float:
	return float(temporales.get(k, 1.0))

static func pasiva(k: String, def := 1.0) -> float:
	return float(pj(personaje).get("pasiva", {}).get(k, def))

# ---------------------------------------------------------------- misiones
static func misiones(mapa: String) -> Array:
	_asegurar()
	var r := []
	for m in defs["misiones"].get(mapa, []):
		var c: Dictionary = m.duplicate()
		c["mapa"] = mapa
		r.append(c)
	return r

static func mision(id: String) -> Dictionary:
	_asegurar()
	for mapa in defs["misiones"]:
		for m in defs["misiones"][mapa]:
			if m["id"] == id:
				var c: Dictionary = m.duplicate()
				c["mapa"] = mapa
				return c
	return {}

static func total_misiones() -> int:
	_asegurar()
	var n := 0
	for mapa in defs["misiones"]:
		n += defs["misiones"][mapa].size()
	return n

static func completada(id: String) -> bool:
	return Meta.contador("mision_" + id) > 0

static func completadas(mapa: String) -> int:
	var n := 0
	for m in misiones(mapa):
		if completada(m["id"]):
			n += 1
	return n

## Marca la misión; devuelve los personajes que se desbloquean con ella
static func completar(id: String) -> Array:
	if completada(id):
		return []
	var antes := []
	for p in personajes():
		if not desbloqueado(p["id"]):
			antes.append(p["id"])
	Meta.maximo("mision_" + id, 1)
	Meta.sumar("misiones")
	var m := mision(id)
	Meta.sumar_dinero(int(m.get("dinero", 0)))
	var nuevos := []
	for pid in antes:
		if desbloqueado(pid):
			nuevos.append(pj(pid))
	Meta.maximo("personajes", n_personajes())
	Meta.guardar()
	return nuevos

# ---------------------------------------------------------------- desafíos
static func desafios() -> Array:
	_asegurar()
	return defs["desafios"]

static func dz(id: String) -> Dictionary:
	for d in desafios():
		if d["id"] == id:
			return d
	return {}

static func activo(id: String) -> bool:
	return desafio == id

static func superado(id: String, mapa: String) -> bool:
	return Meta.contador("desafio_%s_%s" % [id, mapa]) > 0

## Registra el desafío superado en un mapa; devuelve el dinero de la primera vez (0 si ya estaba)
static func bloqueados() -> Array:
	var r := []
	for p in personajes():
		if not desbloqueado(p["id"]):
			r.append(p["id"])
	return r

static func superar(id: String, mapa: String) -> int:
	if superado(id, mapa):
		return 0
	Meta.maximo("desafio_%s_%s" % [id, mapa], 1)
	Meta.sumar("desafios_superados")
	Meta.maximo("personajes", n_personajes())
	var p := int(dz(id).get("primera", 0))
	Meta.sumar_dinero(p)
	Meta.guardar()
	return p
