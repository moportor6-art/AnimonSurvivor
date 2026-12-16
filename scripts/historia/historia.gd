extends RefCounted
## 0.15: estado del modo Historia (capítulo 1 de LumenTale: Pueblo Iris / Borgo Iride).
## Guarda en Meta.datos["historia"]: paso actual, nodo donde se reanuda, variables de los eventos y misiones.

const Meta := preload("res://scripts/meta/meta.gd")

static var datos := {}
static var combate := {}        # combate pendiente de la historia (se juega como partida survivor)
static var modo_nivel := ""     # 1.13: mapa desde el que se entró a la historia ("" = historia seguida desde el menú)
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

## 1.1: la historia tiene capítulos. 1 = Pueblo Iris (datos["pasos"]), 2 = Magnolia (datos["cap2"]["pasos"]).
const CAPITULOS := {1: "Pueblo Iris", 2: "Magnolia", 3: "Costa Linda", 4: "Mirasilva", 5: "Paradine", 6: "Speranova", 7: "Voltar", 8: "Altipetra", 9: "Arsilia", 10: "Memorenia"}

static func capitulo() -> int:
	return int(estado().get("capitulo", 1))

static func nombre_capitulo(n := 0) -> String:
	return str(CAPITULOS.get(n if n > 0 else capitulo(), ""))

static func pasos_de(n: int) -> Array:
	_asegurar()
	if n >= 2 and datos.has("cap%d" % n):
		return datos["cap%d" % n]["pasos"]
	return datos["pasos"]

static func pasos() -> Array:
	return pasos_de(capitulo())

static func hay_siguiente() -> bool:
	_asegurar()
	return datos.has("cap%d" % (capitulo() + 1))

## Pasa al capítulo siguiente (las variables de la historia se conservan, como en el original)
static func avanzar_capitulo() -> void:
	var est := estado()
	var comp: Array = est.get("completos", [])
	if not comp.has(capitulo()):
		comp.append(capitulo())
	est["completos"] = comp
	est["capitulo"] = capitulo() + 1
	est["paso"] = 0
	est["nodo"] = ""
	est["visto"] = false
	guardar()

static func evento(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/eventos/%s.json" % id))

static func reiniciar() -> void:
	_asegurar()
	var ant: Dictionary = Meta.datos.get("historia", {})
	var cap: int = int(ant.get("capitulo", 1))
	Meta.datos["historia"] = {"paso": 0, "nodo": "", "vars": {}, "misiones": {}, "visto": true, "capitulo": cap, "completos": ant.get("completos", [])}
	if cap > 1:   # el capítulo 2 sigue al 1: conserva las variables para no repetir lo ya contado
		Meta.datos["historia"]["vars"] = ant.get("vars", {})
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
	# 1.5: el fondo es una captura del mapa horneado del lugar real (tools/historia/fondo_mapa.gd)
	var dir := "res://assets/historia/fondo/mapa_%s.jpg"
	var clave := paso_id + " " + l
	if paso_id.begins_with("mg_main"):   # Magnolia
		if clave.contains("aari"):
			return dir % "magnolia7"
		if clave.contains("stadium"):
			return dir % "magnolia6"
		if clave.contains("club"):
			return dir % "magnolia5"
		for k in ["ander", "memories", "trey1", "blanco", "lab"]:
			if clave.contains(k):
				return "res://assets/historia/fondo/interior.jpg"
		return dir % "magnolia1"
	if paso_id.begins_with("ms_main"):   # Mirasilva
		if clave.contains("fightbaza") or clave.contains("castle"):
			return dir % "mirasilva3"
		if clave.contains("club"):
			return dir % "mirasilva4"
		for k in ["grotto", "grotta", "casa", "gym"]:
			if clave.contains(k):
				return "res://assets/historia/fondo/interior.jpg"
		return dir % "mirasilva1"
	if paso_id.begins_with("pd_main") or paso_id.begins_with("new_pd_main"):   # Paradine
		for k in ["club", "barracks", "caserma", "edenheart", "house", "casa"]:
			if clave.contains(k):
				return "res://assets/historia/fondo/interior.jpg"
		if clave.contains("agriculture"):
			return dir % "paradine2"
		if clave.contains("industrial"):
			return dir % "paradine3"
		if clave.contains("residential"):
			return dir % "paradine4"
		return dir % "paradine1"
	if paso_id.begins_with("sp_main"):   # Speranova: el exterior es la ciudad blanca; lo demás son interiores
		for k in ["lab", "generator", "server", "cathedral", "cattedrale", "room", "door", "club", "kentaress", "zero"]:
			if clave.contains(k):
				return "res://assets/historia/fondo/interior.jpg"
		return dir % "speranova1"
	if paso_id.begins_with("vl_main"):   # Voltar: parque de atracciones
		for k in ["generator", "secsys", "blumester"]:
			if clave.contains(k):
				return "res://assets/historia/fondo/interior.jpg"
		return dir % "voltar1"
	if paso_id.begins_with("ap_main"):   # Altipetra: ciudad interior para las escenas internas, exterior el resto
		for k in ["innercity", "rite", "lacuna", "elodie", "morsiver"]:
			if clave.contains(k):
				return dir % "altipetra2"
		return dir % "altipetra1"
	if paso_id.begins_with("al_main"):   # Arsilia: el exterior es la ciudad del río; prisión, tribunal y archivo son interiores
		for k in ["prison", "court", "archive", "museum", "perpetuum", "gearandhelix", "lift", "council", "malice", "dinner"]:
			if clave.contains(k):
				return "res://assets/historia/fondo/interior.jpg"
		return dir % "arsilia1"
	if paso_id.begins_with("mr_main"):   # Memorenia: isla exterior; templo, fuente y subsuelo son interiores
		for k in ["temple", "theatre", "anivis", "underground", "findtech"]:
			if clave.contains(k):
				return "res://assets/historia/fondo/interior.jpg"
		return dir % "memorenia1"
	if paso_id.begins_with("cl_main"):   # Costa Linda
		if clave.contains("ship") or clave.contains("nave"):
			return dir % "costalinda2"
		if clave.contains("club"):
			return dir % "costalinda3"
		if clave.contains("grotta"):
			return dir % "costalinda4"
		for k in ["casa", "ristorante", "caserma"]:
			if clave.contains(k):
				return "res://assets/historia/fondo/interior.jpg"
		return dir % "costalinda1"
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
	if paso_id.begins_with("mg_main"):
		return "magnolia1"
	if paso_id.contains("pd_main"):   # Paradine
		return "paradine1"
	if paso_id.contains("sp_main"):   # Speranova
		return "speranova1"
	if paso_id.contains("vl_main"):   # Voltar
		return "voltar1"
	if paso_id.contains("mr_main"):   # Memorenia
		return "memorenia1"
	if paso_id.contains("al_main"):   # Arsilia
		return "arsilia1"
	if paso_id.contains("ap_main"):   # Altipetra
		return "altipetra2" if paso_id.contains("innercity") or paso_id.contains("rite") or paso_id.contains("morsiver") else "altipetra1"
	if paso_id.begins_with("ms_main_7.5"):   # castillo de Baza
		return "mirasilva3"
	if paso_id.begins_with("ms_main"):
		return "mirasilva1"
	if paso_id.begins_with("cl_main_6b"):   # a bordo del barco de Blumester
		return "costalinda2"
	if paso_id.begins_with("cl_main"):
		return "costalinda1"
	if paso_id.contains("_bid"):
		return "ruta5"
	return "ruta1"

## 1.13: mapa (nivel del Survivor) al que pertenece una escena: el de su fondo/combate; las de interiores van al mapa principal de la ciudad
static func mapa_principal(cap: int) -> String:
	for m in Data.mapas:
		if int(m.get("historia_cap", 0)) == cap:
			return str(m["id"])
	return "ruta1"

static func mapa_de_paso(paso_id: String) -> String:
	var f := fondo(paso_id)
	var i := f.find("mapa_")
	if i >= 0:
		var id := f.substr(i + 5).get_basename()
		if not Data.mapa_def(id).is_empty():
			return id
	return mapa_principal(capitulo())

## ¿La escena pendiente de la historia ocurre en este mapa? (entonces al entrar se ofrece verla)
static func pendiente_en(mapa_id: String) -> bool:
	var m: Dictionary = Data.mapa_def(mapa_id)
	if int(m.get("historia_cap", 0)) != capitulo() or capitulo_completo():
		return false
	return mapa_de_paso(String(pasos()[int(estado()["paso"])])) == mapa_id

static func capitulo_completo() -> bool:
	return int(estado()["paso"]) >= pasos().size()

## Si el capítulo 1 ya estaba terminado (guardados de la 1.0), pasa solo al 2
static func ajustar_capitulo() -> void:
	if hay_siguiente() and capitulo_completo() and bool(estado().get("visto", false)):
		avanzar_capitulo()

static func progreso_texto() -> String:
	return "%d/%d" % [mini(int(estado()["paso"]), pasos().size()), pasos().size()]
