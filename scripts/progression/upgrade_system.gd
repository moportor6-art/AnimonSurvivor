extends Node
## UpgradeSystem: mejoras al subir de nivel (definidas en balance.json > mejoras).

var mods := {"dano": 1.0, "cd": 1.0, "multi": 0, "area": 1.0, "iman": 70.0, "perfora": 0, "vel_proy": 1.0,
	"holoken_dano": 1.0, "holoken_cd": 1.0, "holoken_alcance": 1.0, "holoken_multi": 0}
var niveles := {}
var tamer
var companions

func setup(p_tamer, p_companions) -> void:
	tamer = p_tamer
	companions = p_companions
	mods["iman"] = Config.f("xp", "iman")

func definicion(k: String) -> Dictionary:
	return Config.seccion("mejoras").get(k, {})

## Devuelve 3 opciones: 2 mejoras globales + entrenar a un Animon
func opciones() -> Array:
	var res := []
	var claves: Array = Config.seccion("mejoras").keys()
	claves.erase("entrenar")
	claves.shuffle()
	for k in claves:
		if niveles.get(k, 0) < int(definicion(k)["max"]):
			var d := definicion(k)
			res.append({"clave": k, "titulo": "%s  (%d/%d)" % [d["t"], niveles.get(k, 0) + 1, int(d["max"])], "desc": d["d"]})
		if res.size() >= 2:
			break
	if not companions.equipo.is_empty():
		var m = companions.equipo[randi() % companions.equipo.size()]
		var d := definicion("entrenar")
		var n := int(d["niveles"])
		res.insert(randi() % (res.size() + 1), {"clave": "entrenar", "objetivo": m,
			"titulo": (d["t"] % Data.animon[m.id]["nombre"]) + "  (Nv %d → %d)" % [m.nivel, m.nivel + n],
			"desc": d["d"] % n})
	return res

func aplicar(op: Dictionary) -> void:
	var k: String = op["clave"]
	var d := definicion(k)
	if k == "entrenar":
		companions.entrenar(op["objetivo"], int(d["niveles"]))
		return
	niveles[k] = niveles.get(k, 0) + 1
	var v := float(d["valor"])
	match k:
		"dano": mods["dano"] += v
		"cd": mods["cd"] *= v
		"multi": mods["multi"] += int(v)
		"area": mods["area"] += v
		"iman": mods["iman"] *= v
		"perfora": mods["perfora"] += int(v)
		"vel": tamer.velocidad *= v
		"pv":
			tamer.pv_max += v
			tamer.pv = tamer.pv_max
		"regen": tamer.regen += v
		"holoken_dano": mods["holoken_dano"] += v
		"holoken_cd": mods["holoken_cd"] *= v
		"holoken_alcance": mods["holoken_alcance"] += v
		"holoken_multi": mods["holoken_multi"] += int(v)
