extends Node2D
## Animaciones originales de las skills (0.13).
## Origen: prefabs `Assets/Animation/SkillAnimations/<Tipo>/<Skill>.prefab` del cliente (sistemas de partículas de
## Unity) enlazados desde `SkillData.SkillAnimationAsset`. tools/fx/ los convierte a data/skill_fx.json: por cada
## emisor su textura original (con hoja de animación), cantidad, vida, retardo, velocidad, tamaño y su curva,
## color y degradado a lo largo de la vida, forma, gravedad, giro y mezcla aditiva. Aquí se arman como
## CPUParticles2D (plantilla por efecto, instancias reutilizadas) y se juegan en el impacto de cada skill.
## Calidad en Opciones › Gráficos (alta, media, baja, sin animaciones). Ajustes en balance.json > skill_fx.
## 0.13.1: cada animación tiene dos fases sacadas de su línea de tiempo original (`.playable`): **lanzamiento**
## (sobre el Animon que la usa) e **impacto** (sobre el objetivo); mallas 3D pre-renderizadas a sprites, estelas
## (partículas alargadas en su dirección) y eventos de cámara (sacudidas y destellos) en sus tiempos.

signal camara(tipo: String, fuerza: float, dur: float)

var datos := {}
var _plantillas := {}   # efecto -> Node2D plantilla
var _libres := {}       # efecto -> Array de instancias libres
var _activos: Array = []  # {nodo, efecto, t, dur, arrancados}
var _ultimo := {}       # autor+skill -> ms
var _tex := {}

func _ready() -> void:
	z_index = 5
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if FileAccess.file_exists("res://data/skill_fx.json"):
		datos = JSON.parse_string(FileAccess.get_file_as_string("res://data/skill_fx.json"))

func cfg(k: String) -> float:
	return Config.f("skill_fx", k)

func calidad() -> float:
	match str(Opciones.g("fx_skills")):
		"no": return 0.0
		"baja": return 0.35
		"media": return 0.65
	return 1.0

func efecto_de(s: Dictionary) -> String:
	var id := str(s.get("id", ""))
	var n: String = datos.get("skills", {}).get(id, "")
	if n == "":
		n = datos.get("por_tipo", {}).get(str(int(s.get("tipo", 0))), "")
	return n

## Impacto de la skill en pos. autor (opcional) limita la frecuencia por Animon y skill.
func jugar(s: Dictionary, pos: Vector2, autor = null) -> void:
	_jugar_fase(s, pos, autor, "impacto")

## Lanzamiento de la skill sobre quien la usa (carga, aura, brillo de las manos…)
func lanzar(s: Dictionary, pos: Vector2, autor = null) -> void:
	_jugar_fase(s, pos, autor, "lanzamiento")

func _jugar_fase(s: Dictionary, pos: Vector2, autor, fase: String) -> void:
	var q := calidad()
	if q <= 0.0 or datos.is_empty():
		return
	var ef0 := efecto_de(s)
	if ef0 == "" or not datos["efectos"][ef0].has(fase):
		return
	var ef := ef0 + "|" + fase
	var clave := str(autor.get_instance_id() if autor != null else 0) + ef
	var ahora := Time.get_ticks_msec()
	if ahora - int(_ultimo.get(clave, -100000)) < int(cfg("intervalo_ms")):
		return
	if _activos.size() >= int(cfg("max_simultaneos") * (0.6 + 0.4 * q)):
		return
	_ultimo[clave] = ahora
	var nodo: Node2D = _instancia(ef)
	nodo.position = pos
	nodo.visible = true
	nodo.scale = Vector2.ONE * cfg("escala")
	for p in nodo.get_children():
		p.emitting = false
	var F: Dictionary = datos["efectos"][ef0][fase]
	_activos.append({"nodo": nodo, "efecto": ef, "emis": F["emisores"], "t": 0.0, "dur": float(F["duracion"]) + 0.1, "hechos": {},
		"camara": datos["efectos"][ef0].get("camara", []).filter(func(c): return c["fase"] == fase), "cam_hechos": {}})

func _instancia(ef: String) -> Node2D:
	var l: Array = _libres.get(ef, [])
	if not l.is_empty():
		return l.pop_back()
	if not _plantillas.has(ef):
		_plantillas[ef] = _construir(ef)
	var n: Node2D = _plantillas[ef].duplicate()
	add_child(n)
	return n

func _process(delta: float) -> void:
	var vivos := []
	for a in _activos:
		a["t"] += delta
		var nodo: Node2D = a["nodo"]
		var emis: Array = a["emis"]
		var i := 0
		for p in nodo.get_children():
			if not a["hechos"].has(i) and a["t"] >= float(emis[i]["retardo"]):
				a["hechos"][i] = true
				p.restart()
			i += 1
		var ci := 0
		for c in a["camara"]:
			if not a["cam_hechos"].has(ci) and a["t"] >= float(c["t"]):
				a["cam_hechos"][ci] = true
				camara.emit(c["tipo"], cfg("camara_fuerza"), float(c["dur"]))
			ci += 1
		if a["t"] >= a["dur"]:
			nodo.visible = false
			for p in nodo.get_children():
				p.emitting = false
			if not _libres.has(a["efecto"]):
				_libres[a["efecto"]] = []
			_libres[a["efecto"]].append(nodo)
		else:
			vivos.append(a)
	_activos = vivos

func activos() -> int:
	return _activos.size()

# ---------------------------------------------------------------- conversión emisor original -> CPUParticles2D
func _textura(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = Data.tex("res://assets/fx/skills/%s.png" % n)
	return _tex[n]

func _construir(ef: String) -> Node2D:
	var raiz := Node2D.new()
	var px := cfg("px_unidad")
	var q := calidad()
	var partes := ef.split("|")
	for e in datos["efectos"][partes[0]][partes[1] if partes.size() > 1 else "impacto"]["emisores"]:
		var p := CPUParticles2D.new()
		var tex := _textura(e["tex"])
		p.texture = tex
		p.emitting = false
		p.one_shot = true
		p.local_coords = false
		p.amount = max(1, int(round(float(e["n"]) * q)))
		var vida: float = max(0.06, float(e["vida"]))
		p.lifetime = vida
		var emision := float(e["emision"])
		p.explosiveness = clamp(max(float(e["explosivo"]), 1.0 - emision / vida), 0.0, 1.0)
		p.randomness = 0.2
		p.position = Vector2(float(e["off"][0]), float(e["off"][1])) * px * cfg("dispersion")
		var r := float(e["radio"]) * px
		if r > 1.0:
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = min(r, cfg("radio_max"))
		p.direction = Vector2(0, -1)
		p.spread = 180.0
		p.gravity = Vector2(0, float(e["grav"]) * px * 0.15)
		var v0 := float(e["vel"][0]) * px * cfg("vel_mult")
		var v1 := float(e["vel"][1]) * px * cfg("vel_mult")
		p.initial_velocity_min = min(v0, v1)
		p.initial_velocity_max = max(v0, v1)
		# tamaño: unidades originales -> px, sobre el tamaño de un fotograma de la textura
		var hf := int(e.get("hf", 1))
		var vf := int(e.get("vf", 1))
		var marco: float = max(4.0, max(tex.get_width() / float(hf), tex.get_height() / float(vf)))
		var t0 := clampf(float(e["tam"][0]) * px, cfg("tam_min"), cfg("tam_max"))
		var t1 := clampf(float(e["tam"][1]) * px, cfg("tam_min"), cfg("tam_max"))
		p.scale_amount_min = min(t0, t1) / marco
		p.scale_amount_max = max(t0, t1) / marco
		if e.get("curva_tam") != null and e["curva_tam"].size() >= 2:
			var c := Curve.new()
			c.min_value = 0.0
			c.max_value = 4.0
			for k in e["curva_tam"]:
				c.add_point(Vector2(clampf(float(k[0]), 0.0, 1.0), clampf(float(k[1]), 0.0, 4.0)))
			p.scale_amount_curve = c
		var gr := Gradient.new()
		var offs := PackedFloat32Array()
		var cols := PackedColorArray()
		for k in e["rampa"]:
			offs.append(clampf(float(k[0]), 0.0, 1.0))
			cols.append(Color(float(k[1]), float(k[2]), float(k[3]), clampf(float(k[4]) * cfg("alfa"), 0.0, 1.0)))
		gr.offsets = offs
		gr.colors = cols
		p.color_ramp = gr
		if e.has("estela"):
			# estela original: partícula alargada en la dirección en que viaja
			p.particle_flag_align_y = true
			p.scale_amount_min *= 0.6
			p.scale_amount_max *= 0.6
			var ce := Curve.new()
			ce.add_point(Vector2(0, 1))
			ce.add_point(Vector2(1, 0.3))
			if p.scale_amount_curve == null:
				p.scale_amount_curve = ce
			p.set_meta("estela", float(e["estela"]))
		else:
			p.angle_min = rad_to_deg(float(e["rot"][0]))
			p.angle_max = rad_to_deg(float(e["rot"][1]))
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD if e["aditivo"] else CanvasItemMaterial.BLEND_MODE_MIX
		if hf > 1 or vf > 1:
			mat.particles_animation = true
			mat.particles_anim_h_frames = hf
			mat.particles_anim_v_frames = vf
			mat.particles_anim_loop = false
			var an := float(e.get("anim", 0.0))
			p.anim_speed_min = an
			p.anim_speed_max = an
			p.anim_offset_min = clampf(float(e["frame0"][0]), 0.0, 1.0) if an == 0.0 else 0.0
			p.anim_offset_max = clampf(float(e["frame0"][1]), 0.0, 1.0) if an == 0.0 else 0.0
		p.material = mat
		raiz.add_child(p)
	raiz.visible = false
	return raiz
