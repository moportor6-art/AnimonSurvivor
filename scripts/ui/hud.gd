extends CanvasLayer
## HUD: XP, nivel, PV de Trey, tiempo, derrotados, equipo, avisos y barra de jefe.

signal pausa_pedida

const Kit := preload("res://scripts/ui/ui_kit.gd")
const Joystick := preload("res://scripts/player/joystick.gd")

var joy
var lb_tiempo: Label
var lb_nivel: Label
var lb_kills: Label
var bar_xp: ProgressBar
var bar_pv: ProgressBar
var caja_equipo: HBoxContainer
var banner: Label
var _banner_t := 0.0
var jefe_caja: VBoxContainer
var jefe_nombre: Label
var jefe_barra: ProgressBar
var _jefe = null

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	joy = Joystick.new()
	add_child(joy)

	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	for k in ["margin_left", "margin_right", "margin_top"]:
		top.add_theme_constant_override(k, 12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(vb)
	bar_xp = Kit.barra(Color(0.35, 0.75, 1.0))
	vb.add_child(bar_xp)
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(fila)
	lb_nivel = Kit.label(22)
	fila.add_child(lb_nivel)
	bar_pv = Kit.barra(Color(0.95, 0.3, 0.35), 16)
	bar_pv.custom_minimum_size.x = 200
	bar_pv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(bar_pv)
	lb_tiempo = Kit.label(30)
	lb_tiempo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_tiempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fila.add_child(lb_tiempo)
	lb_kills = Kit.label(20)
	fila.add_child(lb_kills)
	var pausa := Button.new()
	pausa.text = " II "
	pausa.custom_minimum_size = Vector2(56, 44)
	pausa.add_theme_font_size_override("font_size", 22)
	pausa.pressed.connect(func(): pausa_pedida.emit())
	fila.add_child(pausa)

	jefe_caja = VBoxContainer.new()
	jefe_caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	jefe_caja.visible = false
	vb.add_child(jefe_caja)
	jefe_nombre = Kit.label(20)
	jefe_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	jefe_nombre.add_theme_color_override("font_color", Color(1, 0.55, 0.55))
	jefe_caja.add_child(jefe_nombre)
	jefe_barra = Kit.barra(Color(0.85, 0.15, 0.25), 14)
	jefe_caja.add_child(jefe_barra)

	banner = Kit.label(28)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.position.y = 160
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.add_theme_color_override("font_color", Color(1, 0.92, 0.5))
	add_child(banner)

	caja_equipo = HBoxContainer.new()
	caja_equipo.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	caja_equipo.position = Vector2(12, -84)
	caja_equipo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	caja_equipo.add_theme_constant_override("separation", 6)
	caja_equipo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caja_equipo)

func refrescar_equipo(equipo: Array) -> void:
	for c in caja_equipo.get_children():
		c.queue_free()
	for m in equipo:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(72, 72)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.07, 0.12, 0.75)
		sb.border_color = Data.TIPO_COLOR[int(Data.animon[m.id]["tipos"][1])]
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		p.add_theme_stylebox_override("panel", sb)
		var ic := TextureRect.new()
		ic.texture = Data.icono(m.id)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(ic)
		var l := Kit.label(15)
		l.text = "Nv %d" % m.nivel
		l.size_flags_vertical = Control.SIZE_SHRINK_END
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		p.add_child(l)
		caja_equipo.add_child(p)

func actualizar(delta: float, run, xp_sys, tamer) -> void:
	lb_tiempo.text = run.texto_tiempo()
	lb_nivel.text = "Nv %d  " % xp_sys.nivel
	lb_kills.text = "Derrotados: %d   " % run.derrotados
	bar_xp.max_value = xp_sys.xp_sig
	bar_xp.value = xp_sys.xp
	bar_pv.max_value = tamer.pv_max
	bar_pv.value = tamer.pv
	if _banner_t > 0.0:
		_banner_t -= delta
		banner.modulate.a = clamp(_banner_t, 0.0, 1.0)
	if _jefe != null:
		if not _jefe.activo:
			ocultar_jefe()
		else:
			jefe_barra.max_value = _jefe.pv_max
			jefe_barra.value = _jefe.pv

func mostrar_banner(t: String) -> void:
	banner.text = t
	banner.modulate.a = 1.0
	_banner_t = 3.0

func mostrar_jefe(e, final: bool) -> void:
	_jefe = e
	jefe_nombre.text = "%s%s  ·  Nv %d" % ["JEFE FINAL: " if final else "JEFE: ", Data.animon[e.id]["nombre"], e.nivel]
	jefe_caja.visible = true

func ocultar_jefe() -> void:
	_jefe = null
	jefe_caja.visible = false
