extends CanvasLayer
## Ventana de meta-progresión: Tienda (mejoras permanentes), Logros (originales de LumenTale)
## y Animonpedia (vistos, derrotados, capturados, rasgos posibles y bonos).

signal cerrado

const Kit := preload("res://scripts/ui/ui_kit.gd")
const Meta := preload("res://scripts/meta/meta.gd")
const Quirks := preload("res://scripts/animon/quirks.gd")

var _tabs: TabContainer
var _lb_dinero: Label
var _pestana := 0

func abrir(pestana := 0) -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pestana = pestana
	_construir()

func _construir() -> void:
	for c in get_children():
		c.queue_free()
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.6)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 40
	panel.offset_right = -40
	panel.offset_top = 24
	panel.offset_bottom = -24
	panel.add_theme_stylebox_override("panel", Kit.estilo_panel())
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var cab := HBoxContainer.new()
	v.add_child(cab)
	var t := Kit.label(28)
	t.text = "Progreso de Trey"
	t.add_theme_color_override("font_color", Kit.NARANJA)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(t)
	var ic := TextureRect.new()
	ic.texture = Meta.icono("moneda")
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(30, 30)
	cab.add_child(ic)
	_lb_dinero = Kit.label(24)
	_lb_dinero.add_theme_color_override("font_color", Color(1, 0.82, 0.3))
	cab.add_child(_lb_dinero)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_font_size_override("font_size", 19)
	_tabs.add_theme_constant_override("icon_max_width", 24)
	v.add_child(_tabs)
	_tienda("general", "Tienda")
	_logros()
	_animonpedia()
	_tienda("holoken", "Holoken y Trey")
	_tabs.set_tab_icon(0, Meta.icono("dinero"))
	_tabs.set_tab_icon(1, Meta.icono("logros"))
	_tabs.set_tab_icon(2, Meta.icono("notas"))
	_tabs.set_tab_icon(3, Meta.icono("res://assets/trey/holoken.png"))
	_tabs.current_tab = _pestana
	_tabs.tab_changed.connect(func(i): _pestana = i)
	Kit.boton(v, "Cerrar", cerrar, 46)
	_lb_dinero.text = " %d" % Meta.dinero()

func _pagina(nombre: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nombre
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(sc)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in ["margin_left", "margin_right", "margin_top"]:
		m.add_theme_constant_override(k, 10)
	sc.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	m.add_child(v)
	return v

func _icono(tex: Texture2D, tam := 48) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.custom_minimum_size = Vector2(tam, tam)
	return r

func _texto(bb: String, ancho := 0) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ancho > 0:
		l.custom_minimum_size = Vector2(ancho, 0)
	l.add_theme_font_size_override("normal_font_size", 17)
	l.add_theme_font_size_override("bold_font_size", 20)
	l.text = bb
	return l

# ---------------------------------------------------------------- tienda
func _tienda(cat: String, nombre: String) -> void:
	var v := _pagina(nombre)
	if cat == "holoken":
		v.add_child(_texto("[color=#c9d3e6]El Holoken empieza solo lanzando y aturdiendo. Desbloquea sus poderes (como en el original, se imbuye con los tipos de tu equipo), mejóralo y aprende habilidades de Trey con el %s del juego.[/color]" % Meta.defs["moneda"].to_lower()))
	else:
		v.add_child(_texto("[color=#c9d3e6]Gasta el %s que ganas en cada partida en mejoras permanentes.[/color]" % Meta.defs["moneda"].to_lower()))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for t in Meta.tienda():
		if t.get("cat", "general") != cat:
			continue
		var h := HBoxContainer.new()
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_theme_constant_override("separation", 8)
		h.add_child(_icono(Meta.icono(t["icono"]), 52))
		var nv := Meta.nivel(t["id"])
		var mx := int(t["max"])
		h.add_child(_texto("[b]%s[/b]  [color=#ffd36b]%d/%d[/color]\n%s" % [t["t"], nv, mx, t["d"]], 330))
		var b := Button.new()
		b.custom_minimum_size = Vector2(120, 52)
		b.focus_mode = Control.FOCUS_NONE
		Kit.estilo_boton(b)
		b.add_theme_font_size_override("font_size", 18)
		if nv >= mx:
			b.text = "Máximo"
			b.disabled = true
		else:
			b.text = "%d" % Meta.coste(t["id"])
			b.icon = Meta.icono("moneda")
			b.expand_icon = false
			b.add_theme_constant_override("icon_max_width", 22)
			b.disabled = not Meta.puede_comprar(t["id"])
			b.pressed.connect(_comprar.bind(t["id"]))
		h.add_child(b)
		g.add_child(h)

func _comprar(id: String) -> void:
	if Meta.comprar(id):
		Audio.sfx("compra")
		_construir()

# ---------------------------------------------------------------- logros
func _logros() -> void:
	var v := _pagina("Logros")
	v.add_child(_texto("[color=#c9d3e6]Logros originales de LumenTale adaptados al survivor: %d / %d. Cada logro da %s.[/color]" % [Meta.conseguidos(), Meta.logros_def.size(), Meta.defs["moneda"].to_lower()]))
	for l in Meta.logros_def:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		var ok := Meta.logrado(l["id"])
		var ic := _icono(Meta.icono("logro_%d" % clampi(int(l["rareza"]), 0, 3)), 54)
		if not ok:
			ic.modulate = Color(0.3, 0.3, 0.35)
		h.add_child(ic)
		var prog := mini(Meta.progreso(l), Meta.objetivo(l))
		var t := "[b]%s[/b]   %s\n%s" % [l["nombre"], "[color=#7dff8a]Conseguido[/color]" if ok else "[color=#9aa3b5]%d / %d[/color]" % [prog, Meta.objetivo(l)], l["desc"]]
		if l["nota"] != "":
			t += "\n[color=#ffd36b][i]En el survivor: %s[/i][/color]" % l["nota"]
		h.add_child(_texto(t))
		var r := Kit.label(18)
		r.text = "+%d" % Meta.recompensa(l)
		r.add_theme_color_override("font_color", Color(1, 0.82, 0.3))
		h.add_child(r)
		v.add_child(h)

# ---------------------------------------------------------------- Animonpedia
func _animonpedia() -> void:
	var v := _pagina("Animonpedia")
	var A: Dictionary = Meta.defs["animonpedia"]
	v.add_child(_texto("[color=#c9d3e6]Registradas: %d / %d  ·  Estrellas: %d  ·  Bono de daño +%d%%  ·  Bono de %s +%d%%[/color]\n[color=#9aa3b5]Cada especie capturada da +%.1f%% de daño. Captúrala y derrota %d para ganar su estrella (+%d%% de %s).[/color]" % [
		Meta.especies_registradas(), Data.animon.size(), Meta.estrellas(),
		int(round(Meta.especies_registradas() * float(A["dano_por_especie"]) * 100.0)), Meta.defs["moneda"].to_lower(), int(round(Meta.estrellas() * float(A["dinero_por_estrella"]) * 100.0)),
		float(A["dano_por_especie"]) * 100.0, int(A["derrotas_para_estrella"]), int(float(A["dinero_por_estrella"]) * 100.0), Meta.defs["moneda"].to_lower()]))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	var ids: Array = Data.animon.keys()
	ids.sort_custom(func(a, b): return Data.animon[a]["nombre"] < Data.animon[b]["nombre"])
	for id in ids:
		var e := Meta.especie(id)
		var visto := int(e["vistos"]) > 0
		var cap := int(e["capturados"]) > 0
		var h := HBoxContainer.new()
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_theme_constant_override("separation", 8)
		var ic := _icono(Data.tex(Data.animon[id].get("icono", "")) if Data.animon[id].get("icono", "") != "" else null, 52)
		if not visto:
			ic.modulate = Color(0, 0, 0, 0.85)
		h.add_child(ic)
		var t := ""
		if visto:
			t = "[b]%s[/b] %s" % [Data.animon[id]["nombre"], Kit.bb_tipos(id, 16)]
			if cap and int(e["derrotados"]) >= int(A["derrotas_para_estrella"]):
				t += " [img=18]res://assets/ui/meta/estrella.png[/img]"
			t += "\n[color=#9aa3b5]Derrotados %d · Capturados %d[/color]" % [int(e["derrotados"]), int(e["capturados"])]
			var qs := []
			for par in Quirks.datos()["por_especie"].get(id, []):
				if int(par[1]) == 0 or cap:
					qs.append(Quirks.nombre(par[0]))
			if not qs.is_empty():
				t += "\n[color=#ffd36b]Rasgos: %s[/color]" % ", ".join(qs)
		else:
			t = "[b]???[/b]\n[color=#6b7385]Aún no lo has visto[/color]"
		h.add_child(_texto(t, 380))
		g.add_child(h)

func cerrar() -> void:
	cerrado.emit()
	queue_free()
