extends Node
## Datos globales: Animon, tipos y utilidades compartidas.

const VERSION := "0.2"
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
var _tex := {}

func _ready() -> void:
	var f := FileAccess.open("res://data/animon.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	tipos = d["tipos"]
	for a in d["animon"]:
		animon[a["id"]] = a
		lista.append(a)
	_heredar_skills()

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

func tex(path: String) -> Texture2D:
	if path == "":
		return null
	if not _tex.has(path):
		_tex[path] = load(path)
	return _tex[path]

func frames(id: String) -> SpriteFrames:
	if _frames.has(id):
		return _frames[id]
	var sp: Dictionary = animon[id]["sprite"]
	var t := tex(sp["archivo"])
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
	_frames[id] = sf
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
