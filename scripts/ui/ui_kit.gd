extends RefCounted
## Utilidades de interfaz compartidas (etiquetas, barras, botones, paneles).

static func label(sz: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func barra(col: Color, alto := 14) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, alto)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0, 0, 0, 0.6)
	fondo.set_corner_radius_all(4)
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = col
	lleno.set_corner_radius_all(4)
	b.add_theme_stylebox_override("background", fondo)
	b.add_theme_stylebox_override("fill", lleno)
	return b

static func boton(padre: Container, texto: String, f: Callable, alto := 64) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, alto)
	b.add_theme_font_size_override("font_size", 20)
	for estado in [["normal", Color(0.14, 0.18, 0.3), Color(0.35, 0.42, 0.6)], ["hover", Color(0.2, 0.25, 0.4), Color(1, 0.85, 0.4)], ["pressed", Color(0.3, 0.26, 0.12), Color(1, 0.85, 0.4)], ["focus", Color(0, 0, 0, 0), Color(1, 0.85, 0.4)]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = estado[1]
		sb.border_color = estado[2]
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(6)
		b.add_theme_stylebox_override(estado[0], sb)
	if padre is HBoxContainer or padre is GridContainer:
		# en filas: una sola línea y repartir el ancho (con autowrap el botón colapsa a ancho 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(f)
	padre.add_child(b)
	return b

static func panel_modal(titulo: String) -> Array:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(560, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.15, 0.95)
	sb.border_color = Color(1, 0.85, 0.4)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var l := label(32)
	l.text = titulo
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", Color(1, 0.9, 0.45))
	v.add_child(l)
	return [panel, v]
