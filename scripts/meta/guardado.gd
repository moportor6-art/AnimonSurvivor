extends RefCounted
## Guardado de partidas (0.11): ranuras, respaldo automático (.bak), exportar/importar (archivo y portapapeles)
## y "guardar y salir" a mitad de partida. También el Aniespacio (cajas con los Animon que terminaron una partida,
## para llevar uno extra al empezar la siguiente).
## Se guarda: mapa, tiempo, estadísticas, nivel/XP, Trey, mejoras, equipo completo (nivel, skills, rasgo, atributo,
## forma perdida, equipable, PV) y la bolsa. Los enemigos y las gemas del suelo no se guardan (reaparecen).

const DIR := "user://partidas/"
const VERSION := 1

## Partida pendiente de cargar al abrir la escena de juego
static var cargar_al_iniciar := {}
static var ranura_activa := 1
## Animon del Aniespacio elegidos para la siguiente partida (índices de la caja)
static var extras_elegidos: Array = []

static func ruta(n: int) -> String:
	return DIR + "ranura_%d.json" % n

static func existe(n: int) -> bool:
	return FileAccess.file_exists(ruta(n))

static func leer(n: int) -> Dictionary:
	for p in [ruta(n), ruta(n) + ".bak"]:
		if FileAccess.file_exists(p):
			var d = JSON.parse_string(FileAccess.get_file_as_string(p))
			if d is Dictionary and d.has("version"):
				return d
	return {}

static func escribir(n: int, d: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var p := ruta(n)
	# respaldo: la versión anterior pasa a .bak antes de escribir la nueva
	if FileAccess.file_exists(p):
		DirAccess.copy_absolute(p, p + ".bak")
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)
	return DirAccess.rename_absolute(p + ".tmp", p) == OK

static func borrar(n: int) -> void:
	for p in [ruta(n), ruta(n) + ".bak", ruta(n) + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

static func resumen(n: int) -> String:
	var d := leer(n)
	if d.is_empty():
		return "Ranura %d: vacía" % n
	var t := int(d["tiempo"])
	var mapa: Dictionary = Data.mapa_def(d.get("mapa", "campo"))
	var eq: Array = d.get("equipo", [])
	var lider: String = Data.animon[eq[0]["id"]]["nombre"] if not eq.is_empty() and Data.animon.has(eq[0]["id"]) else "?"
	return "Ranura %d: %s · %02d:%02d · Nv %d · %s y %d más" % [n, mapa.get("nombre", "?"), t / 60, t % 60, int(d["xp"]["nivel"]), lider, max(0, eq.size() - 1)]

## Exportar: texto base64 (portapapeles) y archivo en user://partidas/exportadas/
static func exportar(n: int) -> String:
	var d := leer(n)
	if d.is_empty():
		return ""
	var txt := "ANIMON1:" + Marshalls.utf8_to_base64(JSON.stringify(d))
	DirAccess.make_dir_recursive_absolute(DIR + "exportadas/")
	var f := FileAccess.open(DIR + "exportadas/animon_ranura_%d.txt" % n, FileAccess.WRITE)
	if f:
		f.store_string(txt)
	DisplayServer.clipboard_set(txt)
	return txt

static func importar(n: int, txt: String) -> bool:
	txt = txt.strip_edges()
	if not txt.begins_with("ANIMON1:"):
		return false
	var d = JSON.parse_string(Marshalls.base64_to_utf8(txt.substr(8)))
	if not (d is Dictionary) or not d.has("version") or not d.has("equipo"):
		return false
	return escribir(n, d)

# ---------------------------------------------------------------- captura del estado de la partida
static func capturar(g) -> Dictionary:
	var eq := []
	for m in g.companions.equipo:
		eq.append({"id": m.id, "nivel": m.nivel, "bonus_cap": m.bonus_cap, "equipado": m.equipado, "bonus_stat": m.bonus_stat,
			"quirk": m.quirk, "atributo": m.atributo, "perdido": m.perdido, "extra_skills": m.extra_skills, "fijadas": m.fijadas,
			"rechazadas": m.rechazadas, "pv_pct": (m.pv / m.pv_max) if m.pv_max > 0 else 1.0, "caido": m.caido})
	var o = g.objetos
	return {"version": VERSION, "juego": Actualizador.version_actual, "fecha": Time.get_datetime_string_from_system(),
		"mapa": Data.mapa_id, "starter": Data.starter, "estrellas": Data.estrellas, "sector": g.mapa.sector,
		"personaje": g.Contratos.actual(), "desafio": g.Contratos.desafio,
		"tiempo": g.run.tiempo, "derrotados": g.run.derrotados, "capturas": g.run.capturas, "stats": g.stats,
		"xp": {"nivel": g.xp_sys.nivel, "xp": g.xp_sys.xp, "xp_sig": g.xp_sys.xp_sig},
		"trey": {"pos": [g.tamer.global_position.x, g.tamer.global_position.y], "pv": g.tamer.pv, "pv_max": g.tamer.pv_max, "vel": g.tamer.velocidad, "regen": g.tamer.regen},
		"mejoras": {"mods": g.upgrades.mods, "niveles": g.upgrades.niveles},
		"equipo": eq,
		"bolsa": {"inv": o.inv, "equipables": o.equipables, "botin": o.botin, "piritas": o.piritas, "entrenamiento": o.entrenamiento, "usos": o.usos},
		"clima": {"actual": g.clima.actual, "t_dia": g.clima.t_dia, "t_clima": g.clima.t_clima} if g.clima != null else {},
		"jefes": g.waves.jefes_para_guardar()}

static func restaurar(g, d: Dictionary) -> void:
	g.run.tiempo = float(d["tiempo"])
	if g.mapa.activo and g.mapa.n_sectores > 1:
		g.mapa.abrir_sector(int(d.get("sector", 0)))
	g.run.derrotados = int(d["derrotados"])
	g.run.capturas = int(d["capturas"])
	for k in d.get("stats", {}):
		g.stats[k] = d["stats"][k]
	var x: Dictionary = d["xp"]
	g.xp_sys.nivel = int(x["nivel"])
	g.xp_sys.xp = float(x["xp"])
	g.xp_sys.xp_sig = float(x["xp_sig"])
	var t: Dictionary = d["trey"]
	g.tamer.pv_max = float(t["pv_max"])
	g.tamer.pv = float(t["pv"])
	g.tamer.velocidad = float(t["vel"])
	g.tamer.regen = float(t["regen"])
	var pos := Vector2(float(t["pos"][0]), float(t["pos"][1]))
	g.tamer.global_position = g.mapa.cercano_transitable(pos) if g.mapa.activo else pos
	for k in d["mejoras"]["mods"]:
		g.upgrades.mods[k] = d["mejoras"]["mods"][k]
	g.upgrades.niveles = d["mejoras"]["niveles"]
	for e in d["equipo"]:
		if not Data.animon.has(e["id"]):
			continue
		g.companions.perdido_siguiente = bool(e["perdido"])
		var m = g.companions.agregar(e["id"], int(e["nivel"]))
		m.bonus_cap = int(e["bonus_cap"])
		m.bonus_stat = e["bonus_stat"]
		m.quirk = e["quirk"]
		m.atributo = e["atributo"]
		m.extra_skills = e["extra_skills"]
		m.fijadas = e["fijadas"]
		m.rechazadas = e["rechazadas"]
		m.refrescar_skills()
		if e["equipado"] != "":
			m.equipado = e["equipado"]
		m.calcular_pv(1.0)
		m.pv = m.pv_max * clamp(float(e["pv_pct"]), 0.05, 1.0)
	g.companions.recalcular_sinergias()
	g.companions.equipo_cambiado.emit()
	var b: Dictionary = d["bolsa"]
	var o = g.objetos
	o.inv = b["inv"]
	o.equipables = b["equipables"]
	o.botin = b["botin"]
	o.piritas = b["piritas"]
	o.entrenamiento = b["entrenamiento"]
	o.usos = int(b.get("usos", 0))
	o.cambio.emit()
	if g.clima != null and not d.get("clima", {}).is_empty():
		g.clima.t_dia = float(d["clima"]["t_dia"])
		g.clima.t_clima = float(d["clima"]["t_clima"])
		g.clima.poner(d["clima"]["actual"])
	g.waves.restaurar_jefes(int(d.get("jefes", 0)))

# ---------------------------------------------------------------- Aniespacio (cajas)
static func caja() -> Array:
	var Meta = load("res://scripts/meta/meta.gd")
	Meta._asegurar()
	if not Meta.datos.has("aniespacio"):
		Meta.datos["aniespacio"] = []
	return Meta.datos["aniespacio"]

## Guarda en la caja el equipo con el que terminó una partida (mejor nivel por especie; si se llena, salen los de menor nivel)
static func guardar_en_caja(equipo: Array) -> int:
	var c := caja()
	var n := 0
	for m in equipo:
		var hecho := false
		for e in c:
			if e["id"] == m.id and bool(e.get("perdido", false)) == m.perdido:
				if m.nivel > int(e["nivel"]):
					e["nivel"] = m.nivel
					e["quirk"] = m.quirk
				hecho = true
		if not hecho:
			c.append({"id": m.id, "nivel": m.nivel, "quirk": m.quirk, "perdido": m.perdido})
			n += 1
	c.sort_custom(func(a, b): return int(a["nivel"]) > int(b["nivel"]))
	while c.size() > Config.i("aniespacio", "max_caja"):
		c.pop_back()
	return n
