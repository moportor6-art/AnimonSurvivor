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
	estilo_boton(b)
	if padre is HBoxContainer or padre is GridContainer:
		# en filas: una sola línea y repartir el ancho (con autowrap el botón colapsa a ancho 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(func(): Audio.sfx("boton", -4.0))
	b.pressed.connect(f)
	padre.add_child(b)
	return b

static func panel_modal(titulo: String) -> Array:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	panel.add_theme_stylebox_override("panel", estilo_panel())
	var marco := VBoxContainer.new()
	marco.add_theme_constant_override("separation", 10)
	panel.add_child(marco)
	var l := label(32)
	l.text = titulo
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", NARANJA)
	marco.add_child(l)
	# 0.18: cuerpo desplazable que nunca se sale de la pantalla
	var sc := scroll(true)
	marco.add_child(sc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	var pie := VBoxContainer.new()
	pie.add_theme_constant_override("separation", 10)
	marco.add_child(pie)
	var a = load("res://scripts/ui/ajuste_panel.gd").new()
	a.panel = panel
	a.sc = sc
	a.cuerpo = v
	a.pie = pie
	a.titulo = l
	panel.add_child(a)
	return [panel, v]

## ScrollContainer con barra visible y cómoda para el dedo (el arrastre lo da scripts/ui/arrastre.gd)
static func scroll(horizontal := false) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if horizontal else ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	estilo_scroll(sc)
	return sc

static func estilo_scroll(sc: ScrollContainer) -> void:
	for b in [sc.get_v_scroll_bar(), sc.get_h_scroll_bar()]:
		var fondo := StyleBoxFlat.new()
		fondo.bg_color = Color(1, 1, 1, 0.06)
		fondo.set_corner_radius_all(4)
		fondo.content_margin_left = 5
		fondo.content_margin_right = 5
		fondo.content_margin_top = 5
		fondo.content_margin_bottom = 5
		var gr := StyleBoxFlat.new()
		gr.bg_color = Color(CREMA, 0.55)
		gr.set_corner_radius_all(4)
		var gr2 := gr.duplicate()
		gr2.bg_color = NARANJA
		b.add_theme_stylebox_override("scroll", fondo)
		b.add_theme_stylebox_override("grabber", gr)
		b.add_theme_stylebox_override("grabber_highlight", gr2)
		b.add_theme_stylebox_override("grabber_pressed", gr2)


# ---------------------------------------------------------------- estilo original de LumenTale
## Paleta de la interfaz original: azul marino, crema y naranja; formas en paralelogramo
const MARINO := Color(0.043, 0.063, 0.125)
const CREMA := Color(0.91, 0.925, 0.85)
const NARANJA := Color(1.0, 0.42, 0.0)
const INCLINACION := Vector2(-0.12, 0)

static func estilo_panel() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(MARINO, 0.95)
	sb.border_color = CREMA
	sb.set_border_width_all(2)
	sb.border_width_left = 6
	sb.border_color = CREMA
	sb.skew = INCLINACION * 0.5
	sb.set_content_margin_all(18)
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 8
	return sb

static func estilo_boton(b: Button) -> void:
	for estado in [["normal", Color(0.12, 0.15, 0.26), CREMA * Color(1, 1, 1, 0.35)], ["hover", Color(0.18, 0.2, 0.32), NARANJA], ["pressed", Color(NARANJA, 0.85), NARANJA], ["focus", Color(0, 0, 0, 0), NARANJA], ["disabled", Color(0.1, 0.1, 0.14), Color(0.3, 0.3, 0.35)]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = estado[1]
		sb.border_color = estado[2]
		sb.set_border_width_all(2)
		sb.skew = INCLINACION
		sb.set_content_margin_all(6)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		b.add_theme_stylebox_override(estado[0], sb)
	b.add_theme_color_override("font_color", CREMA)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", MARINO)
	b.add_theme_constant_override("icon_max_width", 40)
	for c in ["icon_normal_color", "icon_hover_color", "icon_focus_color"]:
		b.add_theme_color_override(c, CREMA)
	b.add_theme_color_override("icon_pressed_color", MARINO)

## 1.1: margen seguro (izquierda, arriba, derecha, abajo) en unidades del viewport: muesca, esquinas redondeadas
## y barras del sistema (DisplayServer.get_display_safe_area) más un mínimo para que nada toque el borde.
static func margen_seguro(n: Node, minimo := 22.0) -> Vector4:
	var vp: Vector2 = n.get_viewport().get_visible_rect().size
	var win: Window = n.get_window()
	if win == null:
		return Vector4(minimo, minimo, minimo, minimo)
	return margen_de(DisplayServer.get_display_safe_area(), DisplayServer.screen_get_size(), Vector2(win.position), Vector2(win.size), vp, minimo)

## Cálculo puro (se prueba aparte): zona segura `sa` de una pantalla de `pantalla` píxeles, con la ventana
## en `wp` de tamaño `ws` y un viewport de `vp`. Si la ventana se sale de la pantalla (ventana de PC grande)
## no se usa la zona segura, solo el mínimo.
static func margen_de(sa: Rect2i, pantalla: Vector2i, wp: Vector2, ws: Vector2, vp: Vector2, minimo := 22.0) -> Vector4:
	var m := Vector4(minimo, minimo, minimo, minimo)
	if ws.x <= 0.0 or ws.y <= 0.0 or sa.size.x <= 0 or sa.size.y <= 0:
		return m
	if wp.x < -2.0 or wp.y < -2.0 or wp.x + ws.x > pantalla.x + 2.0 or wp.y + ws.y > pantalla.y + 2.0:
		return m
	var k := Vector2(vp.x / ws.x, vp.y / ws.y)
	var izq := maxf(0.0, float(sa.position.x) - wp.x) * k.x
	var arr := maxf(0.0, float(sa.position.y) - wp.y) * k.y
	var der := maxf(0.0, (wp.x + ws.x) - float(sa.end.x)) * k.x
	var aba := maxf(0.0, (wp.y + ws.y) - float(sa.end.y)) * k.y
	var tope := Vector2(vp.x * 0.09, vp.y * 0.12)
	return Vector4(maxf(minimo, minf(izq + 6.0, tope.x)), maxf(minimo, minf(arr + 6.0, tope.y)), maxf(minimo, minf(der + 6.0, tope.x)), maxf(minimo, minf(aba + 6.0, tope.y)))

static func tex(n: String) -> Texture2D:
	return load("res://assets/ui/hud/%s.png" % n)

static func icono_tipo(t: int) -> Texture2D:
	if t < 1 or t > 13:
		return null
	return load("res://assets/ui/tipos/%d.png" % t)

## Etiqueta BBCode con el icono original del tipo
static func bb_tipo(t: int, alto := 20) -> String:
	if t < 1 or t > 13:
		return Data.tipo_nombre(t)
	return "[img=%d]res://assets/ui/tipos/%d.png[/img] %s" % [alto, t, Data.tipo_nombre(t)]

static func bb_tipos(id: String, alto := 20) -> String:
	var t: Array = Data.animon[id]["tipos"]
	var s := bb_tipo(int(t[0]), alto)
	if int(t[1]) != int(t[0]) and int(t[1]) > 0:
		s += "  " + bb_tipo(int(t[1]), alto)
	return s

## Insignia original de categoría (0 físico, 1 especial, 2 estado)
static func bb_categoria(c: int, alto := 14) -> String:
	return "[img=%dx%d]res://assets/ui/hud/cat_%d.png[/img]" % [int(alto * 3.77), alto, clamp(c, 0, 2)]

## Barra con las texturas originales (DataBox_Hp sobre HPBarBg)
static func barra_original(col: Color, alto := 14, progreso := "barra_vida") -> TextureProgressBar:
	var b := TextureProgressBar.new()
	b.texture_under = tex("barra_vida_fondo")
	b.texture_progress = tex(progreso)
	b.nine_patch_stretch = true
	b.stretch_margin_left = 3
	b.stretch_margin_right = 3
	b.stretch_margin_top = 2
	b.stretch_margin_bottom = 2
	b.tint_progress = col
	b.custom_minimum_size = Vector2(0, alto)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.step = 0.0
	return b

## Color de vida como en el original: verde → amarillo → rojo
static func color_vida(f: float) -> Color:
	if f > 0.5:
		return Color(0.75, 1.0, 0.25).lerp(Color(0.35, 0.95, 0.3), (f - 0.5) * 2.0)
	return Color(1.0, 0.25, 0.2).lerp(Color(1.0, 0.85, 0.2), f * 2.0)
