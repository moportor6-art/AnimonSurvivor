extends CanvasLayer
## 0.15: reproductor de cinemáticas e intérprete de los grafos de eventos originales de LumenTale.
## Nodos soportados: diálogos (retrato, nombre, opciones), fundidos, esperas, música y sonidos originales, volumen,
## sacudidas, paneles del documental (animador), variables y ramas, tutoriales, flashbacks, misiones, hora del día,
## cambios de lugar, objetos, arranque de Trey y combates (devuelve el control para jugarlos como partida survivor).

signal terminado(resultado: Dictionary)

const Historia := preload("res://scripts/historia/historia.gd")
const Kit := preload("res://scripts/ui/ui_kit.gd")

const PANELES := {
	"Empty_Env": ["Intro_Env_Back", "Intro_Clouds"],
	"Empty_Env_WFountain": ["Intro_Env_Back", "Intro_Env_Fountain", "Intro_Clouds"],
	"Scena2": ["Intro_Scene_1"],
	"Scena2_2": ["Intro_Scene_2"],
	"Scena5": ["Intro_Scene_3"],
	"Scena7": ["Intro_Scene_4"],
	"Empty": [],
}
const VEL_TEXTO := 45.0

var paso_id := ""
var saltando := false
var auto := false
var _ev := {}
var _raiz: Control
var _fondo: TextureRect
var _tinte: ColorRect
var _papel: TextureRect
var _paneles: Control
var _flash: TextureRect
var _caja: Control
var _mug: TextureRect
var _mug_marco: Control
var _nombre: Label
var _placa: Control
var _texto: RichTextLabel
var _opciones: VBoxContainer
var _velo: ColorRect
var _banner: Label
var _tut: Control
var _avanzar := false
var _eleccion := -1
var _t_fondo := 0.0
var _sacudida := 0.0

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir()

# ---------------------------------------------------------------- interfaz
func _construir() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_raiz)
	var negro := ColorRect.new()
	negro.color = Color.BLACK
	negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(negro)
	_fondo = _rect_completo()
	_fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_raiz.add_child(_fondo)
	_tinte = ColorRect.new()
	_tinte.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tinte.color = Color(0, 0, 0, 0)
	_tinte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_tinte)
	# documental: papel + paneles
	_papel = _rect_completo()
	_papel.texture = _tex(Historia.datos["intro"].get("Intro_Paper_BG", ""))
	_papel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_papel.modulate.a = 0.0
	_raiz.add_child(_papel)
	_paneles = Control.new()
	_paneles.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paneles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_paneles)
	_flash = _rect_completo()
	_flash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_flash.modulate.a = 0.0
	_raiz.add_child(_flash)
	# caja de diálogo original (TextBox/BG) con placa de nombre y retrato
	_caja = Control.new()
	_caja.anchor_left = 0.0
	_caja.anchor_right = 1.0
	_caja.anchor_top = 1.0
	_caja.anchor_bottom = 1.0
	_caja.offset_top = -230
	_caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caja.visible = false
	_raiz.add_child(_caja)
	_mug_marco = Control.new()
	_mug_marco.position = Vector2(0, -230)
	_mug_marco.size = Vector2(360, 460)
	_mug_marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caja.add_child(_mug_marco)
	_mug = TextureRect.new()
	_mug.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mug.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mug.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mug.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mug_marco.add_child(_mug)
	var bg := NinePatchRect.new()
	bg.texture = _tex(Historia.datos["ui"].get("caja", ""))
	bg.patch_margin_left = 40
	bg.patch_margin_right = 40
	bg.patch_margin_top = 30
	bg.patch_margin_bottom = 30
	bg.position = Vector2(300, 40)
	bg.size = Vector2(940, 180)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.self_modulate = Color(1, 1, 1, 0.96)
	_caja.add_child(bg)
	_placa = NinePatchRect.new()
	_placa.texture = _tex(Historia.datos["ui"].get("nombre", ""))
	_placa.patch_margin_left = 20
	_placa.patch_margin_right = 20
	_placa.position = Vector2(330, 10)
	_placa.size = Vector2(240, 48)
	_placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caja.add_child(_placa)
	_nombre = Kit.label(24)
	_nombre.add_theme_color_override("font_color", Color(0.12, 0.12, 0.2))
	_nombre.add_theme_constant_override("outline_size", 0)
	_nombre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_placa.add_child(_nombre)
	_texto = RichTextLabel.new()
	_texto.bbcode_enabled = true
	_texto.position = Vector2(340, 70)
	_texto.size = Vector2(870, 140)
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto.add_theme_font_override("normal_font", load("res://assets/fonts/SairaCondensed-Medium.ttf"))
	_texto.add_theme_font_size_override("normal_font_size", 24)
	_texto.add_theme_font_size_override("italics_font_size", 24)
	_texto.add_theme_font_size_override("bold_font_size", 24)
	_texto.add_theme_color_override("default_color", Color(0.97, 0.96, 0.92))
	_texto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_texto.add_theme_constant_override("outline_size", 4)
	_caja.add_child(_texto)
	_opciones = VBoxContainer.new()
	_opciones.set_anchors_preset(Control.PRESET_CENTER)
	_opciones.position = Vector2(-260, -180)
	_opciones.custom_minimum_size = Vector2(520, 0)
	_opciones.add_theme_constant_override("separation", 10)
	_raiz.add_child(_opciones)
	_banner = Kit.label(28)
	_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 70
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 8)
	_banner.modulate.a = 0.0
	_raiz.add_child(_banner)
	_velo = ColorRect.new()
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.color = Color(0, 0, 0, 1)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_velo)
	# botones Auto y Saltar escena
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hb.position = Vector2(-330, 14)
	hb.add_theme_constant_override("separation", 8)
	_raiz.add_child(hb)
	var ba := Kit.boton(hb, "Auto", func(): auto = not auto, 40)
	ba.toggle_mode = true
	ba.custom_minimum_size = Vector2(110, 40)
	var bs := Kit.boton(hb, "Saltar escena", _saltar, 40)
	bs.custom_minimum_size = Vector2(190, 40)
	bs.name = "Saltar"

func _rect_completo() -> TextureRect:
	var r := TextureRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _tex(ruta: String) -> Texture2D:
	return load(ruta) if ruta != "" and ResourceLoader.exists(ruta) else null

func poner_fondo(ruta: String) -> void:
	_fondo.texture = _tex(ruta)
	_t_fondo = 0.0

func _saltar() -> void:
	saltando = true
	_avanzar = true
	if _opciones.get_child_count() > 0 and _eleccion < 0:
		_eleccion = 0

func _input(e: InputEvent) -> void:
	var pulsa: bool = (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed) or e.is_action_pressed("ui_accept")
	if pulsa and _opciones.get_child_count() == 0:
		_avanzar = true

func _process(delta: float) -> void:
	# paneo lento del fondo (Ken Burns) y sacudida
	_t_fondo += delta
	var z := 1.04 + 0.03 * sin(_t_fondo * 0.08)
	_fondo.scale = Vector2(z, z)
	_fondo.pivot_offset = _fondo.size * 0.5
	if _sacudida > 0.0:
		_sacudida -= delta
		_raiz.position = Vector2(randf_range(-8, 8), randf_range(-6, 6)) if _sacudida > 0.0 else Vector2.ZERO
	for p in _paneles.get_children():
		if p.has_meta("nube"):
			p.position.x = sin(_t_fondo * 0.15) * 30.0

# ---------------------------------------------------------------- intérprete
## Reproduce un evento desde su inicio (o desde un nodo). Devuelve {"fin": true} o {"combate": {...}, "sig": nodo}
func reproducir(ev: Dictionary, desde := "") -> Dictionary:
	_ev = ev
	var N: Dictionary = ev["n"]
	# un evento original tiene varias páginas (cadenas que el mapa disparaba por separado): se juegan en orden,
	# sin repetir nodos ya vistos en esta escena
	var paginas: Array = ev["inicio"].duplicate()
	var vistos := {}
	var k: String = desde
	if desde != "":
		# reanudar tras un combate: las páginas anteriores ya se vieron
		# (1.1) varias páginas pueden llevar al mismo combate: se saltan todas hasta la última que lo alcanza
		var ultima := -1
		for i in paginas.size():
			if _alcanza(N, paginas[i], desde):
				ultima = i
		paginas = paginas.slice(ultima + 1)
	elif not paginas.is_empty():
		k = paginas.pop_front()
	var pasos := 0
	while pasos < 5000:
		if k == "" or not N.has(k) or vistos.has(k):
			while not paginas.is_empty() and vistos.has(paginas[0]):
				paginas.pop_front()
			if paginas.is_empty():
				break
			k = paginas.pop_front()
		vistos[k] = true
		pasos += 1
		var v: Dictionary = N[k]
		var puerto := "Next"
		match str(v["t"]):
			"dialogo":
				puerto = await _dialogo(v)
			"fundido":
				await _fundido(v)
			"espera":
				if not saltando:
					await _esperar(float(v.get("seg", 0.5)))
			"musica":
				if str(v["k"]) == "":
					Audio.parar_musica(0.8)
				else:
					Audio.musica(str(v["k"]), 1.0)
			"sfx":
				if not saltando:
					Audio.sfx(str(v["k"]))
			"volumen":
				if float(v.get("v", 1.0)) <= 0.01:
					Audio.parar_musica(float(v.get("dur", 1.0)))
			"sacudida":
				_sacudida = float(v.get("dur", 0.3)) + 0.2
			"anim":
				await _panel(str(v["p"]))
			"var":
				Historia.var_p(str(v["v"]), v["x"])
			"rama":
				puerto = _rama(v)
			"tutorial":
				if not saltando:
					await _tutorial(str(v["k"]))
			"flashback":
				await _flashback(str(v.get("img", "")), float(v.get("dur", 1.0)))
			"mision":
				_mision(v)
			"hora":
				var h := float(v.get("h", 12))
				_tinte.color = Color(0.05, 0.08, 0.25, 0.45) if (h >= 20.0 or h < 6.0) else (Color(0.4, 0.2, 0.05, 0.18) if h >= 17.0 else Color(0, 0, 0, 0))
			"lugar":
				var m := str(v.get("mapa", ""))
				poner_fondo(Historia.fondo(paso_id, m))
				if not saltando and m != "":
					_mostrar_banner(m.replace("_", " "))
			"objeto":
				_mostrar_banner("Obtienes: %s" % v.get("nombre", ""))
			"arranque":
				await _arranque()
			"combate":
				var s: Dictionary = v["s"]
				var sig: String = s["Win"][0] if s.has("Win") else (s["Next"][0] if s.has("Next") else "")
				return {"combate": v, "sig": sig}
		var s2: Dictionary = v["s"]
		if s2.has(puerto):
			k = s2[puerto][0]
		elif s2.has("Next"):
			k = s2["Next"][0]
		elif not s2.is_empty():
			k = s2.values()[0][0]
		else:
			k = ""
	_caja.visible = false
	return {"fin": true}

func _alcanza(N: Dictionary, desde: String, meta: String) -> bool:
	var pila := [desde]
	var vis := {}
	while not pila.is_empty():
		var x: String = pila.pop_back()
		if x == meta:
			return true
		if vis.has(x) or not N.has(x):
			continue
		vis[x] = true
		for ts in N[x]["s"].values():
			pila.append_array(ts)
	return false

func _esperar(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout

func _cond(c: Dictionary) -> bool:
	var v = Historia.var_g(str(c.get("v", "")))
	if str(c.get("c", "")).begins_with("Int"):
		return int(v) >= int(c.get("x", 0))
	return int(v) != 0 if int(c.get("chk", 1)) != 0 else int(v) == 0

func _rama(v: Dictionary) -> String:
	var conds: Array = v.get("conds", [])
	if bool(v.get("y", false)):
		for c in conds:
			if not _cond(c):
				return "Next"
		return "True"
	for i in conds.size():
		if _cond(conds[i]):
			return "Conditions %d" % i
	return "Next"

func _dialogo(v: Dictionary) -> String:
	_caja.visible = true
	var nom := str(v.get("nombre", ""))
	_placa.visible = nom != ""
	_nombre.text = nom
	for l in v.get("lineas", []):
		var m := str(l.get("mug", ""))
		_mug.texture = _tex(m)
		_mug_marco.visible = m != ""
		_texto.text = str(l["txt"])
		_texto.visible_ratio = 0.0
		if saltando:
			continue
		Audio.sfx("ui_menu_typing", -10.0)
		var total := maxf(1.0, float(_texto.get_total_character_count()))
		_avanzar = false
		while _texto.visible_ratio < 1.0 and not _avanzar:
			_texto.visible_ratio = minf(1.0, _texto.visible_ratio + get_process_delta_time() * VEL_TEXTO / total)
			await get_tree().process_frame
		_texto.visible_ratio = 1.0
		_avanzar = false
		var t := 0.0
		while not _avanzar and not saltando:
			await get_tree().process_frame
			t += get_process_delta_time()
			if auto and t > 1.2 + total / 40.0:
				break
	var ops: Array = v.get("opciones", [])
	if ops.is_empty():
		return "Next"
	_eleccion = -1 if not saltando else 0
	for i in ops.size():
		var b := Kit.boton(_opciones, str(ops[i]), func(): _eleccion = i, 54)
		b.name = "op_%d" % i
	while _eleccion < 0:
		await get_tree().process_frame
	for c in _opciones.get_children():
		c.queue_free()
	await get_tree().process_frame
	return "Answers %d" % _eleccion

func _fundido(v: Dictionary) -> void:
	var c: Array = v.get("color", [0, 0, 0, 1])
	var col := Color(float(c[0]), float(c[1]), float(c[2]))
	var desde := float(c[3]) if int(v.get("tipo", 0)) == 1 else _velo.color.a
	var hasta := float(v.get("alfa", 1.0))
	_velo.color = Color(col.r, col.g, col.b, desde)
	var dur := 0.0 if saltando else float(v.get("dur", 0.5))
	if dur <= 0.0:
		_velo.color.a = hasta
		return
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", hasta, dur)
	if bool(v.get("esperar", true)):
		await tw.finished

func _panel(p: String) -> void:
	if p == "Turn_Off":
		if saltando:
			_papel.modulate.a = 0.0
			for c in _paneles.get_children():
				c.queue_free()
			return
		var tw := create_tween()
		tw.tween_property(_papel, "modulate:a", 0.0, 0.0 if saltando else 0.6)
		tw.parallel().tween_property(_paneles, "modulate:a", 0.0, 0.0 if saltando else 0.6)
		if not saltando:
			await tw.finished
		for c in _paneles.get_children():
			c.queue_free()
		return
	if not PANELES.has(p):
		return
	_papel.modulate.a = 1.0
	_paneles.modulate.a = 1.0
	for c in _paneles.get_children():
		c.queue_free()
	for n in PANELES[p]:
		var r := _rect_completo()
		r.texture = _tex(Historia.datos["intro"].get(n, ""))
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if n == "Intro_Clouds":
			r.set_meta("nube", true)
		_paneles.add_child(r)
		if not saltando:
			r.modulate.a = 0.0
			create_tween().tween_property(r, "modulate:a", 1.0, 0.8)

func _flashback(ruta: String, dur: float) -> void:
	if ruta != "":
		_flash.texture = _tex(ruta)
	if saltando:
		_flash.modulate.a = 1.0 if ruta != "" else 0.0
		return
	var tw := create_tween()
	if ruta != "":
		_flash.texture = _tex(ruta)
		tw.tween_property(_flash, "modulate:a", 1.0, 0.0 if saltando else dur)
	else:
		tw.tween_property(_flash, "modulate:a", 0.0, 0.0 if saltando else dur)
	if not saltando:
		await tw.finished

func _mision(v: Dictionary) -> void:
	var q := str(v.get("q", ""))
	var M: Dictionary = Historia.datos["misiones"].get(q, {})
	var est: Dictionary = Historia.estado()["misiones"]
	if str(v.get("op", "")) == "obtener":
		est[q] = {"estado": "activa", "obj": ""}
		_mostrar_banner("Nueva misión: %s" % M.get("nombre", q))
		Audio.sfx("ui_extra_jinglemission_started")
	else:
		var obj := str(v.get("obj", ""))
		var txt := str(M.get("objetivos", {}).get(obj, ""))
		est[q] = {"estado": "activa", "obj": txt}
		if txt != "":
			_mostrar_banner("Misión: %s" % txt)

func _tutorial(k: String) -> void:
	var T: Dictionary = Historia.datos["tutoriales"].get(k, {})
	if T.is_empty():
		return
	var pags: Array = T["paginas"]
	for i in pags.size():
		var p: Dictionary = pags[i]
		_tut = PanelContainer.new()
		_tut.set_anchors_preset(Control.PRESET_CENTER)
		_tut.custom_minimum_size = Vector2(900, 560)
		_tut.position = Vector2(-450, -290)
		_tut.add_theme_stylebox_override("panel", Kit.estilo_panel())
		_raiz.add_child(_tut)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 8)
		_tut.add_child(vb)
		var tl := Kit.label(28)
		tl.text = "%s (%d/%d)" % [T["titulo"], i + 1, pags.size()]
		tl.add_theme_color_override("font_color", Kit.NARANJA)
		vb.add_child(tl)
		var im := TextureRect.new()
		im.texture = _tex(str(p.get("img", "")))
		im.custom_minimum_size = Vector2(0, 280)
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		vb.add_child(im)
		var tx := RichTextLabel.new()
		tx.bbcode_enabled = true
		tx.fit_content = true
		tx.add_theme_font_size_override("normal_font_size", 19)
		tx.text = str(p.get("txt", ""))
		vb.add_child(tx)
		var listo := [false]
		Kit.boton(vb, "Siguiente" if i < pags.size() - 1 else "Entendido", func(): listo[0] = true, 48)
		Audio.sfx("ui_menu_popup_open")
		while not listo[0] and not saltando:
			await get_tree().process_frame
		_tut.queue_free()
		_tut = null
		if saltando:
			return

## Arranque de Trey (PlayIntroBoot): parpadeos y fallos de imagen con los sonidos originales
func _arranque() -> void:
	if saltando:
		return
	Audio.sfx("generic_longglitch")
	for i in 4:
		_velo.color = Color(1, 1, 1, 0.9 - i * 0.2)
		await _esperar(0.08)
		_velo.color = Color(0, 0, 0, 1)
		await _esperar(0.18 + i * 0.05)
	Audio.sfx("generic_glitch_01")
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 0.0, 1.2)
	await tw.finished

func _mostrar_banner(t: String) -> void:
	_banner.text = t
	if saltando:
		return
	var tw := create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.3)
	tw.tween_interval(2.2)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.5)
