extends Control
## Minimapa circular con las piezas originales (Circle, OuterCircle, PlayerPointer, NorthPointer).
## Muestra el mapa horneado alrededor de Trey, fuentes, cofres, élites y una flecha guía al jefe.
## Debajo: icono del clima original y hora (día/noche).

var mapa = null
var clima = null
var eventos = null  # 0.19
var tamer = null
var spawner = null
var loot = null
var zoom := 0.12  # px de minimapa por px de mundo
var _t_circ: Texture2D
var _t_borde: Texture2D
var _t_trey: Texture2D
var _t_norte: Texture2D
var _t_fuente: Texture2D
var _clima_ic: TextureRect
var _clima_lb: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_t_circ = Data.tex("res://assets/ui/mapa/circulo.png")
	_t_borde = Data.tex("res://assets/ui/mapa/circulo_borde.png")
	_t_trey = Data.tex("res://assets/ui/mapa/trey.png")
	_t_norte = Data.tex("res://assets/ui/mapa/norte.png")
	_t_fuente = Data.tex("res://assets/ui/mapa/fuente_b.png")
	_clima_ic = TextureRect.new()
	_clima_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_clima_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_clima_ic.size = Vector2(28, 28)
	add_child(_clima_ic)
	_clima_lb = Label.new()
	_clima_lb.add_theme_font_size_override("font_size", 13)
	_clima_lb.add_theme_color_override("font_outline_color", Color.BLACK)
	_clima_lb.add_theme_constant_override("outline_size", 4)
	add_child(_clima_lb)
	# 0.18.2: etiqueta en cápsula oscura como la del original ("Zona 05 • …")
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.12, 0.78)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	_clima_lb.add_theme_stylebox_override("normal", sb)

func _process(_d: float) -> void:
	if not is_visible_in_tree():
		return
	var r := size.x * 0.5
	_clima_ic.position = Vector2(4, size.x + 2)
	_clima_lb.position = Vector2(34, size.x + 4)
	if clima != null:
		_clima_ic.texture = Data.tex(clima.icono())
		var zona: String = mapa.def.get("nombre", "") if mapa != null and mapa.activo else ""
		_clima_lb.text = ("%s • " % zona if zona != "" else "") + "%s · %s" % [clima.nombre(), clima.hora_texto()]
		if material == null and mapa != null and mapa.vista3d:
			material = load("res://scripts/world/suelo.gd").material_minimapa(mapa)
	queue_redraw()

func _a_mini(p: Vector2, centro: Vector2) -> Vector2:
	return (p - centro) * zoom

func _draw() -> void:
	var r := size.x * 0.5
	var c := Vector2(r, r)
	draw_circle(c, r, Color(0.05, 0.08, 0.12, 0.75))
	if tamer == null:
		draw_texture_rect(_t_borde, Rect2(Vector2.ZERO, Vector2(size.x, size.x)), false)
		return
	var centro: Vector2 = tamer.global_position
	# mapa horneado (recorte alrededor de Trey, enmascarado con polígonos por anillos)
	if mapa != null and mapa.activo and mapa.minimapa() != null:
		var tex: Texture2D = mapa.minimapa()
		var esc: float = float(tex.get_width()) / mapa.tam.x  # px de miniatura por px de mundo
		var pasos := 40
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		pts.append(c)
		uvs.append(centro * esc / Vector2(tex.get_size()))
		for i in pasos + 1:
			var a := TAU * i / pasos
			var o := Vector2.RIGHT.rotated(a) * (r - 3)
			pts.append(c + o)
			uvs.append((centro + o / zoom) * esc / Vector2(tex.get_size()))
		var cols := PackedColorArray()
		cols.resize(pts.size())
		cols.fill(Color(1, 1, 1, 0.92))
		var idx := PackedInt32Array()
		for i in pasos:
			idx.append_array([0, i + 1, i + 2])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
		for f in mapa.fuentes:
			var q := c + _a_mini(f["pos"], centro)
			if q.distance_to(c) < r - 8:
				draw_texture_rect(_t_fuente, Rect2(q - Vector2(8, 8), Vector2(16, 16)), false, Color(0.5, 0.9, 1.0))
	# 0.15: campamento de escuadrón (rombo naranja; en el borde si está lejos)
	if mapa != null and mapa.campamento != Vector2.INF:
		var qc := _a_mini(mapa.campamento, centro)
		if qc.length() > r - 10:
			qc = qc.normalized() * (r - 10)
		qc += c
		draw_colored_polygon(PackedVector2Array([qc + Vector2(0, -7), qc + Vector2(7, 0), qc + Vector2(0, 7), qc + Vector2(-7, 0)]), Color(1, 0.55, 0.1))
		draw_polyline(PackedVector2Array([qc + Vector2(0, -7), qc + Vector2(7, 0), qc + Vector2(0, 7), qc + Vector2(-7, 0), qc + Vector2(0, -7)]), Color.WHITE, 1.5)
	# 0.19: eventos del mapa (tienda, candados, teletransportes, periódico)
	if eventos != null and eventos.activo:
		for mk in eventos.marcas():
			var q: Vector2 = c + _a_mini(mk[0], centro)
			if q.distance_to(c) < r - 5:
				draw_circle(q, 4.5, Color(0, 0, 0, 0.6))
				draw_circle(q, 3.2, mk[1])
	# cofres y élites
	if loot != null:
		for p in loot.activos:
			if p.tipo == "cofre":
				var q := c + _a_mini(p.global_position, centro)
				if q.distance_to(c) < r - 5:
					draw_rect(Rect2(q - Vector2(3, 3), Vector2(6, 6)), Color(1, 0.85, 0.3))
	var jefe = null
	if spawner != null:
		for e in spawner.activos:
			if not e.activo:
				continue
			if e.clase == "jefe":
				jefe = e
			if e.clase != "normal" or e.segador:
				var q := c + _a_mini(e.global_position, centro)
				if q.distance_to(c) < r - 5:
					draw_circle(q, 4.0 if e.clase == "jefe" else 3.0, Color(1, 0.25, 0.25) if e.clase == "jefe" else Color(1, 0.6, 0.2))
	# flecha guía al jefe
	if jefe != null:
		var d: Vector2 = (jefe.global_position - centro)
		var q := c + d * zoom
		if q.distance_to(c) > r - 10:
			var dir := d.normalized()
			var punta := c + dir * (r - 6)
			var base := c + dir * (r - 22)
			draw_colored_polygon(PackedVector2Array([punta, base + dir.orthogonal() * 8, base - dir.orthogonal() * 8]), Color(1, 0.2, 0.2))
	draw_texture_rect(_t_borde, Rect2(Vector2.ZERO, Vector2(size.x, size.x)), false)
	# norte y Trey
	draw_texture_rect(_t_norte, Rect2(Vector2(r - 10, -6), Vector2(20, 20)), false)
	# 0.16: es la brújula (norte), no la guía: se marca con una N para no confundirla con la flecha roja del jefe
	draw_string(ThemeDB.fallback_font, Vector2(r - 4, 9), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
	draw_set_transform(c, tamer.dir_mirada().angle() + PI * 0.5 if tamer.has_method("dir_mirada") else 0.0)
	draw_texture_rect(_t_trey, Rect2(Vector2(-10, -10), Vector2(20, 20)), false)
	draw_set_transform(Vector2.ZERO)
