extends CanvasLayer
## HUD por piezas: cada pieza (XP, nivel, PV, tiempo, derrotados, pausa, jefe, avisos, equipo, FPS, joystick)
## se puede mover, escalar, rotar, cambiar de opacidad u ocultar con el editor de HUD.
## Las posiciones se guardan como fracción de la pantalla en Opciones (un perfil táctil y otro de PC).

signal pausa_pedida

const Kit := preload("res://scripts/ui/ui_kit.gd")
const Joystick := preload("res://scripts/player/joystick.gd")
const Minimapa := preload("res://scripts/ui/minimapa.gd")
const Selector := preload("res://scripts/ui/selector.gd")
const Rastreador := preload("res://scripts/ui/rastreador.gd")
const CartelZona := preload("res://scripts/ui/cartel_zona.gd")

## Diseño por defecto: x, y = fracción de pantalla (esquina superior izquierda); w, h = tamaño base en px
const DEFS := {
	"xp": {"nombre": "Barra de experiencia", "x": 0.01, "y": 0.015, "w": -24, "h": 14},
	"nivel": {"nombre": "Nivel", "x": 0.01, "y": 0.05, "w": 90, "h": 34},
	"pv": {"nombre": "Vida de Trey", "x": 0.085, "y": 0.045, "w": 250, "h": 44},
	"tiempo": {"nombre": "Tiempo", "x": 0.46, "y": 0.045, "w": 110, "h": 40},
	"derrotados": {"nombre": "Derrotados", "x": 0.76, "y": 0.05, "w": 170, "h": 34},
	"pausa": {"nombre": "Botón de pausa", "x": 0.945, "y": 0.045, "w": 56, "h": 44},
	"jefe": {"nombre": "Barra de jefe", "x": 0.2, "y": 0.12, "w": 768, "h": 46},
	"aviso": {"nombre": "Avisos", "x": 0.2, "y": 0.2, "w": 768, "h": 40},
	"equipo": {"nombre": "Equipo", "x": 0.01, "y": 0.86, "w": 540, "h": 84},
	"fps": {"nombre": "Contador de FPS", "x": 0.01, "y": 0.12, "w": 90, "h": 26},
	"skills": {"nombre": "Avisos de skill", "x": 0.6, "y": 0.26, "w": 340, "h": 200},
	"joystick": {"nombre": "Joystick fijo", "x": 0.06, "y": 0.6, "w": 180, "h": 180},
	"objetos": {"nombre": "Objetos (bolsa)", "x": 0.43, "y": 0.86, "w": 440, "h": 84},
	"activos": {"nombre": "Holotabla y habilidades", "x": 0.5, "y": 0.74, "w": 300, "h": 80},
	# 1.0: piezas como las del original
	"selector": {"nombre": "Selector de equipo (Q/E)", "x": 0.79, "y": 0.73, "w": 260, "h": 170},
	"mision": {"nombre": "Misiones", "x": 0.01, "y": 0.13, "w": 430, "h": 120},
	"zona": {"nombre": "Nombre de la zona", "x": 0.02, "y": 0.62, "w": 520, "h": 70},
	"minimapa": {"nombre": "Minimapa, clima y hora", "x": 0.865, "y": 0.12, "w": 150, "h": 186},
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
var bar_xp: TextureProgressBar
var bar_pv: TextureProgressBar
var caja_skills: VBoxContainer
var caja_equipo: HBoxContainer
var banner: Label
var _banner_t := 0.0
var jefe_nombre: Label
var jefe_barra: TextureProgressBar
var _jefe = null
var _jefe_txt := ""
var objetos = null
var caja_objetos: HBoxContainer
var _slots := {}
var _btn_auto: Button
var _obj_t := 0.0
var activos = null
var caja_activos: HBoxContainer
var _slots_act := {}
var minimapa
var selector
var rastreador
var cartel_zona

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
	bar_xp = Kit.barra_original(Color(0.35, 0.78, 1.0), 14, "barra_estandar")
	bar_xp.texture_under = Kit.tex("barra_fondo")
	bar_xp.tint_under = Color(0.25, 0.27, 0.35, 0.85)
	_llenar(piezas["xp"], bar_xp)
	var hn := HBoxContainer.new()
	_llenar(piezas["nivel"], hn)
	var flecha := TextureRect.new()
	flecha.texture = Kit.tex("nivel")
	flecha.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flecha.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flecha.custom_minimum_size = Vector2(22, 0)
	flecha.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hn.add_child(flecha)
	lb_nivel = Kit.label(22)
	hn.add_child(lb_nivel)
	# vida de Trey: retrato original (expresión Trey_Normal) + barra DataBox_Hp
	var hp := HBoxContainer.new()
	_llenar(piezas["pv"], hp)
	var ret := TextureRect.new()
	var pj: String = load("res://scripts/meta/contratos.gd").actual()
	ret.texture = Kit.tex("trey_retrato") if pj == "trey" else load("res://assets/personajes/%s_retrato.png" % pj)
	ret.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ret.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ret.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ret.custom_minimum_size = Vector2(44, 44)
	hp.add_child(ret)
	bar_pv = Kit.barra_original(Color(0.4, 1, 0.3), 16)
	bar_pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_pv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp.add_child(bar_pv)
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
	jefe_barra = Kit.barra_original(Color(1.0, 0.3, 0.15), 16, "barra_grande")
	jefe_barra.texture_under = Kit.tex("barra_fondo")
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

	caja_skills = VBoxContainer.new()
	caja_skills.add_theme_constant_override("separation", 4)
	_llenar(piezas["skills"], caja_skills)

	caja_activos = HBoxContainer.new()
	caja_activos.add_theme_constant_override("separation", 4)
	caja_activos.alignment = BoxContainer.ALIGNMENT_END
	_llenar(piezas["activos"], caja_activos)
	minimapa = Minimapa.new()
	_llenar(piezas["minimapa"], minimapa)
	piezas["activos"].mouse_filter = Control.MOUSE_FILTER_PASS

	caja_objetos = HBoxContainer.new()
	caja_objetos.add_theme_constant_override("separation", 4)
	caja_objetos.alignment = BoxContainer.ALIGNMENT_END
	_llenar(piezas["objetos"], caja_objetos)
	piezas["objetos"].mouse_filter = Control.MOUSE_FILTER_PASS

	selector = Selector.new()
	_llenar(piezas["selector"], selector)
	selector.mouse_filter = Control.MOUSE_FILTER_STOP
	piezas["selector"].mouse_filter = Control.MOUSE_FILTER_PASS
	rastreador = Rastreador.new()
	_llenar(piezas["mision"], rastreador)
	cartel_zona = CartelZona.new()
	_llenar(piezas["zona"], cartel_zona)

	var aro := Control.new()
	aro.draw.connect(_dibujar_aro.bind(aro))
	_llenar(piezas["joystick"], aro)

func _dibujar_aro(aro: Control) -> void:
	var r: float = aro.size.x * 0.5
	aro.draw_circle(aro.size * 0.5, r, Color(1, 1, 1, 0.08))
	aro.draw_arc(aro.size * 0.5, r - 2, 0, TAU, 48, Color(1, 1, 1, 0.3), 3)

# ---------------------------------------------------------------- bolsa de objetos
const Objetos := preload("res://scripts/progression/object_system.gd")

func conectar_objetos(o) -> void:
	objetos = o
	for g in Objetos.GRUPOS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(76, 80)
		b.focus_mode = Control.FOCUS_NONE
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_constant_override("icon_max_width", 50)
		var sb := StyleBoxTexture.new()
		sb.texture = Kit.tex("ranura")
		sb.set_content_margin_all(6)
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func(): objetos.usar(g, true))
		b.tooltip_text = Objetos.GRUPO_NOMBRE[g]
		caja_objetos.add_child(b)
		_slots[g] = b
	_btn_auto = Button.new()
	_btn_auto.custom_minimum_size = Vector2(56, 80)
	_btn_auto.focus_mode = Control.FOCUS_NONE
	_btn_auto.add_theme_font_size_override("font_size", 14)
	_btn_auto.pressed.connect(func(): Opciones.poner("objetos_auto", not Opciones.g("objetos_auto")))
	caja_objetos.add_child(_btn_auto)
	o.cambio.connect(actualizar_objetos)
	actualizar_objetos()

## Botones de objetos activos y habilidades de Trey (solo los desbloqueados en la tienda)
func conectar_activos(a) -> void:
	activos = a
	for id in a.disponibles:
		var b := Button.new()
		b.custom_minimum_size = Vector2(66, 76)
		b.focus_mode = Control.FOCUS_NONE
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_constant_override("icon_max_width", 46)
		var sb := StyleBoxTexture.new()
		sb.texture = Kit.tex("ranura")
		sb.set_content_margin_all(5)
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func(): activos.usar(id))
		b.tooltip_text = a.NOMBRE[id]
		caja_activos.add_child(b)
		_slots_act[id] = b
	a.cambio.connect(actualizar_activos)
	actualizar_activos()

func actualizar_activos() -> void:
	if activos == null:
		return
	for id in _slots_act:
		var b: Button = _slots_act[id]
		b.icon = Data.tex(activos.icono(id))
		b.text = activos.texto(id)
		var listo: bool = activos.puede(id)
		b.modulate = Color.WHITE if listo else Color(0.55, 0.55, 0.6, 0.9)
		if activos.activo_t.get(id, 0.0) > 0.0:
			b.modulate = Color(0.6, 1.0, 1.0)

## Icono del mejor objeto de cada grupo, cantidad y recarga
func actualizar_objetos() -> void:
	if objetos == null:
		return
	for g in _slots:
		var b: Button = _slots[g]
		var id: String = objetos.principal(g)
		var n: int = objetos.cantidad_grupo(g)
		b.visible = n > 0 or modo_edicion
		if id != "" and Data.objetos[id]["icono"] != "":
			b.icon = Data.tex(Data.objetos[id]["icono"])
		var cd: float = objetos.cds[g]
		b.text = ("%d" % ceil(cd)) if cd > 0.0 else "x%d" % n
		b.modulate = Color(0.5, 0.5, 0.55, 0.85) if cd > 0.0 else Color.WHITE
	_btn_auto.text = "INTEL" if Opciones.g("objetos_auto") else "MAN"
	_btn_auto.modulate = Color(1, 0.85, 0.4) if Opciones.g("objetos_auto") else Color(0.75, 0.75, 0.8)

## Multitáctil: Godot solo convierte en clic el primer dedo. Si el joystick ya usa un dedo, los toques
## de otros dedos sobre la bolsa o las habilidades (Holotabla, etc.) se pulsan aquí, para poder usarlos en marcha.
func _input(event: InputEvent) -> void:
	if modo_edicion or get_tree().paused:
		return
	# 1.0: mando como el original: LB/RB cambian el Animon del selector, R3 alterna poderes, gatillos curan/reviven
	if event is InputEventJoypadButton and event.pressed and selector != null:
		match event.button_index:
			JOY_BUTTON_LEFT_SHOULDER:
				selector.elegir(selector.sel - 1); get_viewport().set_input_as_handled(); return
			JOY_BUTTON_RIGHT_SHOULDER:
				selector.elegir(selector.sel + 1); get_viewport().set_input_as_handled(); return
			JOY_BUTTON_RIGHT_STICK:
				selector.alternar(); get_viewport().set_input_as_handled(); return
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		var g := "cura" if event.axis == JOY_AXIS_TRIGGER_LEFT else "revivir"
		var listo: bool = event.axis_value > 0.6 and not bool(get_meta("gatillo_" + g, false))
		set_meta("gatillo_" + g, event.axis_value > 0.6)
		var bt: Button = _slots.get(g)
		if listo and bt != null and bt.is_visible_in_tree() and not bt.disabled:
			bt.pressed.emit()
		return
	# 0.20: mando. A, X e Y: habilidades de Trey; Select: objetos automáticos
	if event is InputEventJoypadButton and event.pressed:
		var b: Button = null
		var act: Array = _slots_act.keys()
		match event.button_index:
			JOY_BUTTON_A: b = _slots_act[act[0]] if act.size() > 0 else null
			JOY_BUTTON_X: b = _slots_act[act[1]] if act.size() > 1 else null
			JOY_BUTTON_Y: b = _slots_act[act[2]] if act.size() > 2 else null
			JOY_BUTTON_BACK: b = _btn_auto
		if b != null and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and event.pressed and event.index > 0:
		for b in _slots.values() + [_btn_auto] + _slots_act.values():
			if b != null and b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(event.position):
				b.pressed.emit()
				get_viewport().set_input_as_handled()
				return

## Para que el joystick flotante no robe los toques de la bolsa
func toca_boton(pos: Vector2) -> bool:
	if selector != null and selector.is_visible_in_tree() and selector.get_global_rect().has_point(pos):
		return true
	for b in _slots.values() + [_btn_auto] + _slots_act.values():
		if b != null and b.is_visible_in_tree() and b.get_global_rect().has_point(pos):
			return true
	return false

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
		p.custom_minimum_size = Vector2(84, 80)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxTexture.new()
		sb.texture = Kit.tex("ranura")
		sb.texture_margin_left = 30
		sb.texture_margin_right = 30
		sb.texture_margin_top = 8
		sb.texture_margin_bottom = 8
		sb.content_margin_left = 14
		sb.content_margin_right = 12
		sb.content_margin_top = 3
		sb.content_margin_bottom = 4
		sb.modulate_color = Color(1, 1, 1, 0.92)
		p.add_theme_stylebox_override("panel", sb)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(v)
		var arriba := HBoxContainer.new()
		arriba.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(arriba)
		var tipo := TextureRect.new()
		tipo.texture = Kit.icono_tipo(int(Data.animon[m.id]["tipos"][1]))
		tipo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tipo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tipo.custom_minimum_size = Vector2(14, 14)
		tipo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tipo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		arriba.add_child(tipo)
		var rol := Kit.label(11)
		rol.text = Data.ROL_NOMBRE[m.rol]
		rol.add_theme_color_override("font_color", Data.ROL_COLOR[m.rol])
		rol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		arriba.add_child(rol)
		var l := Kit.label(12)
		l.text = "%d" % m.nivel
		arriba.add_child(l)
		var ic := TextureRect.new()
		ic.texture = Data.icono(m.id)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(ic)
		var caido := Kit.label(18)
		caido.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caido.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caido.add_theme_color_override("font_color", Color(1, 0.5, 0.5))
		caido.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.add_child(caido)
		var barra := Kit.barra_original(Color(0.4, 1, 0.3), 7)
		v.add_child(barra)
		caja_equipo.add_child(p)
		_ranuras.append({"m": m, "icono": ic, "barra": barra, "caido": caido})
	actualizar_equipo()

## Vida de cada Animon y cuenta atrás de reanimación (cada cuadro)
func actualizar_equipo() -> void:
	for r in _ranuras:
		var m = r["m"]
		r["barra"].max_value = max(m.pv_max, 1.0)
		r["barra"].value = m.pv
		r["barra"].tint_progress = Kit.color_vida(m.pv / max(m.pv_max, 1.0))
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
	bar_pv.tint_progress = Kit.color_vida(tamer.pv / max(tamer.pv_max, 1.0))
	_actualizar_avisos_skill(delta)
	_obj_t -= delta
	if _obj_t <= 0.0:
		_obj_t = 0.2
		actualizar_objetos()
		actualizar_activos()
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
			var fn := Data.nombre_forma(_jefe.id, _jefe.forma)
			var t := _jefe_txt.split("  ·")[0].split(" (")[0] + ((" (%s)" % fn) if fn != "" else "") + "  ·  Nv %d" % _jefe.nivel
			if _jefe.fases > 1:
				t += "  ·  Fase %d/%d" % [_jefe.fase, _jefe.fases]
			jefe_nombre.text = t

func mostrar_banner(t: String) -> void:
	banner.text = t
	banner.modulate.a = 1.0
	_banner_t = 3.0

## Aviso original de skill (SkillNotification): icono de tipo + "Animon: Skill"
func aviso_skill(id_animon: String, skill: Dictionary) -> void:
	if caja_skills.get_child_count() >= 4:
		caja_skills.get_child(0).queue_free()
	var p := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	sb.texture = Kit.tex("aviso_skill")
	sb.texture_margin_left = 26
	sb.texture_margin_right = 26
	sb.set_content_margin_all(4)
	sb.content_margin_left = 22
	sb.modulate_color = Data.TIPO_COLOR[int(skill.get("tipo", 0))].lerp(Kit.NARANJA, 0.55)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_meta("t", 2.4)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var ic := TextureRect.new()
	ic.texture = Kit.icono_tipo(int(skill.get("tipo", 0)))
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(22, 22)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	h.add_child(ic)
	var l := Kit.label(16)
	l.text = "%s: %s" % [Data.animon[id_animon]["nombre"], skill.get("nombre", "")]
	h.add_child(l)
	caja_skills.add_child(p)

func _actualizar_avisos_skill(delta: float) -> void:
	for c in caja_skills.get_children():
		var t: float = c.get_meta("t", 0.0) - delta
		c.set_meta("t", t)
		c.modulate.a = clamp(t * 2.0, 0.0, 1.0)
		if t <= 0.0:
			c.queue_free()

func mostrar_jefe(e, final: bool) -> void:
	_jefe = e
	_jefe_txt = "%s%s%s  ·  Nv %d" % ["JEFE FINAL: " if final else "JEFE: ", Data.animon[e.id]["nombre"], (" (%s)" % Data.nombre_forma(e.id, e.forma)) if Data.nombre_forma(e.id, e.forma) != "" else "", e.nivel]
	jefe_nombre.text = _jefe_txt
	aplicar_diseno()

func ocultar_jefe() -> void:
	_jefe = null
	aplicar_diseno()
