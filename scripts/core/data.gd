extends Node
## Datos globales: Animon, tipos y utilidades compartidas.

const STARTERS := ["cadedro", "tamboad", "smellwing", "crocobit", "sapsy", "rushog"]
const TIPO_COLOR := [
	Color(0.85, 0.85, 0.85), # Neutro
	Color(1.0, 0.55, 0.25),  # Chakra
	Color(1.0, 0.92, 0.25),  # Chispa
	Color(1.0, 0.98, 0.75),  # Aura
	Color(0.75, 0.45, 1.0),  # Anómalo
	Color(0.7, 0.55, 0.35),  # Roca
	Color(0.55, 0.95, 0.3),  # Virus
	Color(0.6, 0.9, 1.0),    # Hielo
	Color(0.95, 0.8, 0.45),  # Ancestral
	Color(1.0, 0.35, 0.15),  # Fuego
	Color(0.75, 0.1, 0.3),   # Demonio
	Color(0.25, 0.55, 1.0),  # Agua
	Color(0.3, 1.0, 0.85),   # Digital
	Color(0.35, 0.85, 0.35), # Planta
]

var tipos: Array = []
var animon: Dictionary = {}
var lista: Array = []
var starter := "cadedro"
var _frames := {}
var objetos := {}
var objetos_cat := {}
var _tex := {}
## Mapas (0.11)
var mapas: Array = []
var mapas_extra := {}
var mapa_id := "campo"
## nivel de dificultad elegido en el mapa de Talea (0 = el del mapa)
var estrellas := 0

func _ready() -> void:
	var f := FileAccess.open("res://data/animon.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	tipos = d["tipos"]
	for a in d["animon"]:
		animon[a["id"]] = a
		if not a.get("solo_historia", false):  # 0.20: Iotamor y Pymant solo salen en su combate de historia
			lista.append(a)
	_heredar_skills()
	if FileAccess.file_exists("res://data/mapas.json"):
		mapas_extra = JSON.parse_string(FileAccess.get_file_as_string("res://data/mapas.json"))
		mapas = mapas_extra["mapas"]
	var fo := FileAccess.open("res://data/objetos.json", FileAccess.READ)
	if fo:
		for o in JSON.parse_string(fo.get_as_text())["objetos"]:
			objetos[o["id"]] = o
			if not objetos_cat.has(o["categoria"]):
				objetos_cat[o["categoria"]] = []
			objetos_cat[o["categoria"]].append(o["id"])

## Las formas evolucionadas solo listan sus skills nuevas: heredan las de etapas previas.
func _heredar_skills() -> void:
	var previo := {}
	for a in lista:
		for e in a["evoluciona"]:
			previo[e["a"]] = a["id"]
	var extra := {}
	for a in lista:
		var lst: Array = []
		var cad: String = a["id"]
		while previo.has(cad):
			cad = previo[cad]
			lst.append_array(animon[cad]["skills"])
		extra[a["id"]] = lst
	for id in extra:
		var nombres := {}
		for s in animon[id]["skills"]:
			nombres[s["nombre"]] = true
		for s in extra[id]:
			if not nombres.has(s["nombre"]):
				nombres[s["nombre"]] = true
				animon[id]["skills"].append(s)

func mapa_def(id: String) -> Dictionary:
	for m in mapas:
		if m["id"] == id:
			return m
	return {}

func tex(path: String) -> Texture2D:
	if path == "":
		return null
	if not _tex.has(path):
		_tex[path] = load(path)
	return _tex[path]

## Hoja de una forma alternativa (Norte/Sur, formas de Toypette) o de la variante perdida (paleta original LostPalette)
func frames_variante(id: String, forma := "", perdido := false) -> SpriteFrames:
	if perdido and ResourceLoader.exists("res://assets/animon_lost/%s.png" % id):
		return frames(id, "res://assets/animon_lost/%s.png" % id)
	if forma != "":
		for f in animon[id].get("formas", []):
			if f["id"] == forma:
				return frames(id, f["archivo"])
	return frames(id)

func tiene_perdido(id: String) -> bool:
	return ResourceLoader.exists("res://assets/animon_lost/%s.png" % id)

func nombre_forma(id: String, forma: String) -> String:
	if forma == "":
		return animon[id].get("forma_base", "")
	for f in animon[id].get("formas", []):
		if f["id"] == forma:
			return f["nombre"]
	return ""

func frames(id: String, archivo := "") -> SpriteFrames:
	var clave := id + archivo
	if _frames.has(clave):
		return _frames[clave]
	var sp: Dictionary = animon[id]["sprite"]
	var t := tex(sp["archivo"] if archivo == "" else archivo)
	var sf := SpriteFrames.new()
	var dirs := ["down", "up", "left", "right"]
	for r in 4:
		var an: String = dirs[r]
		sf.add_animation(an)
		sf.set_animation_speed(an, 8.0)
		sf.set_animation_loop(an, true)
		for c in int(sp["frames"]):
			var at := AtlasTexture.new()
			at.atlas = t
			at.region = Rect2(c * sp["w"], r * sp["h"], sp["w"], sp["h"])
			sf.add_frame(an, at)
	_frames[clave] = sf
	return sf

func offset(id: String) -> Vector2:
	var sp: Dictionary = animon[id]["sprite"]
	return Vector2(-float(sp["ax"]), -float(sp["ay"]))

func tipo_nombre(t: int) -> String:
	return tipos[t] if t >= 0 and t < tipos.size() else "?"

func tipos_texto(id: String) -> String:
	var t: Array = animon[id]["tipos"]
	var s := tipo_nombre(int(t[0]))
	if int(t[1]) != int(t[0]) and int(t[1]) > 0:
		s += " / " + tipo_nombre(int(t[1]))
	return s

## Multiplicador de tipo del juego original (0=débil, 1=resiste, 2=casi inmune, 3=neutral, 4=muy débil)
func mult_tipo(tipo_ataque: int, defensor_id: String) -> float:
	if tipo_ataque <= 0:
		return 1.0
	var w: Array = animon[defensor_id]["debilidades"]
	var i := tipo_ataque - 1
	if i >= w.size():
		return 1.0
	match int(w[i]):
		0: return Config.f("tipos", "debil")
		1: return Config.f("tipos", "resiste")
		2: return Config.f("tipos", "casi_inmune")
		4: return Config.f("tipos", "muy_debil")
	return Config.f("tipos", "neutral")

func linea(id: String) -> String:
	return animon[id].get("linea", id)

func es_raiz(id: String) -> bool:
	for a in lista:
		for e in a["evoluciona"]:
			if e["a"] == id:
				return false
	return true

## Skills de daño aprendidas hasta un nivel (las 2 más fuertes)
func skills_activas(id: String, nivel: int, cuantas := 2) -> Array:
	var aprendidas := []
	for s in animon[id]["skills"]:
		if int(s["nivel"]) <= nivel and int(s["poder"]) > 0:
			aprendidas.append(s)
	aprendidas.sort_custom(func(a, b): return int(a["poder"]) > int(b["poder"]))
	return aprendidas.slice(0, cuantas)

func poder_total(id: String) -> int:
	var s := 0
	for v in animon[id]["stats"]:
		s += int(v)
	return s

## Icono del Animon (o primer frame de su sprite si no tiene icono)
func icono(id: String) -> Texture2D:
	var p: String = animon[id].get("icono", "")
	if p != "":
		return tex(p)
	return frames(id).get_frame_texture("down", 0)

# ---------------------------------------------------------------- roles y skills de apoyo (datos originales)
var _roles := {}

## Skill de daño o de apoyo según sus efectos originales
static func es_curacion(s: Dictionary) -> bool:
	for e in s.get("efectos", []):
		if e.get("clase", "") == "ChangeHP" and float(e.get("Amount", 0)) > 0.0:
			return true
	return false

static func tiene_efecto(s: Dictionary, clases: Array) -> bool:
	for e in s.get("efectos", []):
		if clases.has(e.get("clase", "")):
			return true
	return false

static func efecto(s: Dictionary, clase: String) -> Dictionary:
	for e in s.get("efectos", []):
		if e.get("clase", "") == clase:
			return e
	return {}

## Rol del Animon a partir de su pool original de skills y sus stats:
## sanador (cura a aliados) > tanque (provocar/escudo a aliados o mucha resistencia) > especialista (debilita) > atacante
func rol(id: String) -> String:
	if _roles.has(id):
		return _roles[id]
	var sk: Array = animon[id]["skills"]
	var st: Array = animon[id]["stats"]
	var total := 0.0
	for v in st:
		total += float(v)
	var resistencia: float = (float(st[0]) + float(st[2]) + float(st[4])) / max(total, 1.0)
	var r := "atacante"
	var cura := false
	var tanque := false
	var especial := false
	for s in sk:
		if int(s["categoria"]) != 2:
			continue
		if es_curacion(s) and [1, 3].has(int(s["objetivo"])):
			cura = true
		if tiene_efecto(s, ["TauntEffect"]) or (tiene_efecto(s, ["ShieldEffect"]) and int(s["objetivo"]) == 1):
			tanque = true
		if int(s["objetivo"]) == 0 and tiene_efecto(s, ["ChangeStat", "ApplyEoT", "DispelEffect"]):
			especial = true
	if cura:
		r = "sanador"
	elif tanque or resistencia >= Config.f("roles", "umbral_tanque"):
		r = "tanque"
	elif especial:
		r = "especialista"
	_roles[id] = r
	return r

## Skills de apoyo aprendidas hasta un nivel: curar aliados, curarse, escudos y provocar
func skills_apoyo(id: String, nivel: int) -> Dictionary:
	var res := {"cura_aliados": [], "cura_propia": [], "escudo_aliado": [], "escudo_propio": [], "provocar": []}
	for s in animon[id]["skills"]:
		if int(s["nivel"]) > nivel or int(s["categoria"]) != 2:
			continue
		var obj := int(s["objetivo"])
		if es_curacion(s):
			if obj == 1 or obj == 3:
				res["cura_aliados"].append(s)
			elif obj == 4:
				res["cura_propia"].append(s)
		if tiene_efecto(s, ["ShieldEffect"]):
			res["escudo_aliado" if obj == 1 else "escudo_propio"].append(s)
		if tiene_efecto(s, ["TauntEffect"]):
			res["provocar"].append(s)
	return res

const ROL_NOMBRE := {"atacante": "Atacante", "tanque": "Tanque", "sanador": "Sanador", "especialista": "Especialista"}
const ROL_COLOR := {"atacante": Color(1, 0.45, 0.35), "tanque": Color(0.45, 0.7, 1), "sanador": Color(0.45, 1, 0.55), "especialista": Color(0.85, 0.55, 1)}

## Skills de estado (categoría 2) que mejoran aliados o debilitan enemigos según sus efectos originales
func skills_estado(id: String, nivel: int) -> Dictionary:
	var res := {"mejora": [], "debilita": []}
	for s in animon[id]["skills"]:
		if int(s["nivel"]) > nivel or int(s["categoria"]) != 2 or es_curacion(s):
			continue
		if tiene_efecto(s, ["ShieldEffect", "TauntEffect"]):
			continue
		var obj := int(s["objetivo"])
		if obj == 0 and tiene_efecto(s, ["ChangeStat", "ApplyEoT", "DispelEffect", "ChangeIncomingDamageEffect", "ChangeSPEffect"]):
			res["debilita"].append(s)
		elif obj != 0 and tiene_efecto(s, ["ChangeStat", "ApplyEoT", "ChangeOutgoingDamageEffect", "ChangeCritChanceEffect", "ChangeHealing", "ChangeSPEffect"]):
			res["mejora"].append(s)
	return res
