extends CanvasLayer
## HUD por piezas: cada pieza (XP, nivel, PV, tiempo, derrotados, pausa, jefe, avisos, equipo, FPS, joystick)
## se puede mover, escalar, rotar, cambiar de opacidad u ocultar con el editor de HUD.
## Las posiciones se guardan como fracción de la pantalla en Opciones (un perfil táctil y otro de PC).

signal pausa_pedida

const Kit := preload("res://scripts/ui/ui_kit.gd")
const Joystick := preload("res://scripts/player/joystick.gd")

## Diseño por defecto: x, y = fracción de pantalla (esquina superior izquierda); w, h = tamaño base en px
const DEFS := {
	"xp": {"nombre": "Barra de experiencia", "x": 0.01, "y": 0.015, "w": -24, "h": 14},
	"nivel": {"nombre": "Nivel", "x": 0.01, "y": 0.05, "w": 80, "h": 34},
	"pv": {"nombre": "Vida de Trey", "x": 0.075, "y": 0.065, "w": 200, "h": 16},
	"tiempo": {"nombre": "Tiempo", "x": 0.46, "y": 0.045, "w": 110, "h": 40},
	"derrotados": {"nombre": "Derrotados", "x": 0.76, "y": 0.05, "w": 170, "h": 34},
	"pausa": {"nombre": "Botón de pausa", "x": 0.945, "y": 0.045, "w": 56, "h": 44},
	"jefe": {"nombre": "Barra de jefe", "x": 0.2, "y": 0.12, "w": 768, "h": 46},
	"aviso": {"nombre": "Avisos", "x": 0.2, "y": 0.2, "w": 768, "h": 40},
	"equipo": {"nombre": "Equipo", "x": 0.01, "y": 0.87, "w": 468, "h": 72},
	"fps": {"nombre": "Contador de FPS", "x": 0.01, "y": 0.12, "w": 90, "h": 26},
	"joystick": {"nombre": "Joystick fijo", "x": 0.06, "y": 0.6, "w": 180, "h": 180},
}
const BASE := {"esc": 1.0, "rot": 0.0, "op": 1.0, "oculto": false}

var joy
var piezas := {}
var modo_edicion := false
var perfil_actual := ""
var lb_tiempo: Label
var lb_nivel: Label
var lb_kills: Label
var lb_fps: Label
var bar_xp: ProgressBar
var bar_pv: ProgressBar
var caja_equipo: HBoxContainer
var banner: Label
var _banner_t := 0.0
var jefe_nombre: Label
var jefe_barra: ProgressBar
var _jefe = null

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in DEFS:
		var p := Control.new()
		p.name = "pieza_" + id
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(p)
		piezas[id] = p
	_construir_contenido()
	joy = Joystick.new()
	joy.hud = self
	add_child(joy)
	move_child(joy, 0)
	get_viewport().size_changed.connect(aplicar_diseno)
	Opciones.cambiadas.connect(aplicar_diseno)
	aplicar_diseno()

func _al_pausa() -> void:
	if not modo_edicion:
		pausa_pedida.emit()

func _llenar(p: Control, c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(c)

func _construir_contenido() -> void:
	bar_xp = Kit.barra(Color(0.35, 0.75, 1.0))
	_llenar(piezas["xp"], bar_xp)
	lb_nivel = Kit.label(22)
	_llenar(piezas["nivel"], lb_nivel)
	bar_pv = Kit.barra(Color(0.95, 0.3, 0.35), 16)
	_llenar(piezas["pv"], bar_pv)
	lb_tiempo = Kit.label(30)
	lb_tiempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_llenar(piezas["tiempo"], lb_tiempo)
	lb_kills = Kit.label(20)
	lb_kills.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_llenar(piezas["derrotados"], lb_kills)
	var pausa := Button.new()
	pausa.text = " II "
	pausa.add_theme_font_size_override("font_size", 22)
	pausa.pressed.connect(_al_pausa)
	pausa.set_anchors_preset(Control.PRESET_FULL_RECT)
	piezas["pausa"].add_child(pausa)
	piezas["pausa"].mouse_filter = Control.MOUSE_FILTER_PASS

	var jv := VBoxContainer.new()
	_llenar(piezas["jefe"], jv)
	jefe_nombre = Kit.label(20)
	jefe_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	jefe_nombre.add_theme_color_override("font_color", Color(1, 0.55, 0.55))
	jv.add_child(jefe_nombre)
	jefe_barra = Kit.barra(Color(0.85, 0.15, 0.25), 14)
	jv.add_child(jefe_barra)

	banner = Kit.label(28)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.add_theme_color_override("font_color", Color(1, 0.92, 0.5))
	_llenar(piezas["aviso"], banner)

	caja_equipo = HBoxContainer.new()
	caja_equipo.add_theme_constant_override("separation", 6)
	_llenar(piezas["equipo"], caja_equipo)

	lb_fps = Kit.label(16)
	_llenar(piezas["fps"], lb_fps)

	var aro := Control.new()
	aro.draw.connect(_dibujar_aro.bind(aro))
	_llenar(piezas["joystick"], aro)

func _dibujar_aro(aro: Control) -> void:
	var r: float = aro.size.x * 0.5
	aro.draw_circle(aro.size * 0.5, r, Color(1, 1, 1, 0.08))
	aro.draw_arc(aro.size * 0.5, r - 2, 0, TAU, 48, Color(1, 1, 1, 0.3), 3)

## Valores efectivos de una pieza en un perfil (defecto + cambios del jugador)
func valores(id: String, perfil: Dictionary) -> Dictionary:
	var v: Dictionary = BASE.duplicate()
	v["x"] = DEFS[id]["x"]
	v["y"] = DEFS[id]["y"]
	if perfil.has(id):
		for k in perfil[id]:
			v[k] = perfil[id][k]
	return v

func tam_base(id: String) -> Vector2:
	var w: float = DEFS[id]["w"]
	if w < 0:
		w = get_viewport().get_visible_rect().size.x + w
	return Vector2(w, DEFS[id]["h"])

func aplicar_diseno(perfil = null) -> void:
	if perfil == null:
		perfil_actual = Opciones.perfil()
		perfil = Opciones.hud_perfil(perfil_actual)
	var vp := get_viewport().get_visible_rect().size
	for id in piezas:
		var p: Control = piezas[id]
		var v := valores(id, perfil)
		p.size = tam_base(id)
		p.pivot_offset = p.size * 0.5
		p.position = Vector2(float(v["x"]) * vp.x, float(v["y"]) * vp.y)
		p.scale = Vector2.ONE * float(v["esc"])
		p.rotation = deg_to_rad(float(v["rot"]))
		var oculto: bool = v["oculto"]
		if modo_edicion:
			p.modulate.a = float(v["op"]) * (0.35 if oculto else 1.0)
			p.visible = _aplica(id)
		else:
			p.modulate.a = float(v["op"])
			p.visible = not oculto and _aplica(id) and _contexto(id)
	if modo_edicion:
		piezas["jefe"].visible = true
		if jefe_nombre.text == "":
			jefe_nombre.text = "JEFE (vista previa)"
		if banner.text == "":
			banner.text = "Avisos (vista previa)"
		banner.modulate.a = 1.0

## Si la pieza aplica con las opciones actuales
func _aplica(id: String) -> bool:
	if id == "joystick":
		return Opciones.g("joy_modo") == "fijo"
	if id == "fps":
		return Opciones.g("mostrar_fps") or modo_edicion
	return true

## Si la pieza debe verse ahora mismo en partida
func _contexto(id: String) -> bool:
	if id == "jefe":
		return _jefe != null
	return true

func centro_joystick() -> Vector2:
	var p: Control = piezas["joystick"]
	return p.get_global_transform() * (p.size * 0.5)

func radio_joystick() -> float:
	return piezas["joystick"].size.x * 0.5 * piezas["joystick"].scale.x

var _ranuras: Array = []

func refrescar_equipo(equipo: Array) -> void:
	for c in caja_equipo.get_children():
		c.queue_free()
	_ranuras.clear()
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
		l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		p.add_child(l)
		var rol := Kit.label(12)
		rol.text = Data.ROL_NOMBRE[m.rol]
		rol.add_theme_color_override("font_color", Data.ROL_COLOR[m.rol])
		rol.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		p.add_child(rol)
		var barra := Kit.barra(Color(0.35, 0.95, 0.45), 6)
		barra.size_flags_vertical = Control.SIZE_SHRINK_END
		p.add_child(barra)
		var caido := Kit.label(20)
		caido.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caido.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caido.add_theme_color_override("font_color", Color(1, 0.5, 0.5))
		p.add_child(caido)
		caja_equipo.add_child(p)
		_ranuras.append({"m": m, "icono": ic, "barra": barra, "caido": caido})
	actualizar_equipo()

## Vida de cada Animon y cuenta atrás de reanimación (cada cuadro)
func actualizar_equipo() -> void:
	for r in _ranuras:
		var m = r["m"]
		r["barra"].max_value = max(m.pv_max, 1.0)
		r["barra"].value = m.pv
		r["icono"].modulate = Color(0.35, 0.35, 0.4) if m.caido else Color.WHITE
		r["caido"].text = ("%d" % ceil(m.t_reanimar)) if m.caido else ""

func actualizar(delta: float, run, xp_sys, tamer) -> void:
	lb_tiempo.text = run.texto_tiempo()
	lb_nivel.text = "Nv %d" % xp_sys.nivel
	lb_kills.text = "Derrotados: %d" % run.derrotados
	bar_xp.max_value = xp_sys.xp_sig
	bar_xp.value = xp_sys.xp
	bar_pv.max_value = tamer.pv_max
	bar_pv.value = tamer.pv
	actualizar_equipo()
	if piezas["fps"].visible:
		lb_fps.text = "FPS %d" % Engine.get_frames_per_second()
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
	aplicar_diseno()

func ocultar_jefe() -> void:
	_jefe = null
	aplicar_diseno()
