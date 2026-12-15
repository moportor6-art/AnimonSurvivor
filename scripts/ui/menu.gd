extends Control
## Menú principal: elegir Animon inicial, opciones y actualizador.

const OpcionesUI := preload("res://scripts/ui/opciones_ui.gd")
const HudEditor := preload("res://scripts/ui/hud_editor.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Kit := preload("res://scripts/ui/ui_kit.gd")

var _sel := "cadedro"
var _info: RichTextLabel
var _botones := {}
var _start: Button

func _ready() -> void:
	var fondo := TextureRect.new()
	fondo.texture = Data.tex("res://assets/ground/grass.png")
	fondo.stretch_mode = TextureRect.STRETCH_TILE
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.modulate = Color(0.45, 0.5, 0.45)
	add_child(fondo)
	var oscuro := ColorRect.new()
	oscuro.color = Color(0.03, 0.05, 0.1, 0.55)
	oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(oscuro)

	var raiz := VBoxContainer.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_theme_constant_override("separation", 10)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(k, 24)
	add_child(m)
	m.add_child(raiz)

	# logo de Animon: Memories of Trey + "Survivor"
	var logo := TextureRect.new()
	logo.texture = Kit.tex("logo_animon_survivor")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	logo.custom_minimum_size = Vector2(0, 150)
	raiz.add_child(logo)
	var titulo := Label.new()
	titulo.visible = false
	titulo.text = "ANIMON SURVIVOR"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 40)
	titulo.add_theme_color_override("font_color", Kit.NARANJA)
	titulo.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.2))
	titulo.add_theme_constant_override("outline_size", 10)
	raiz.add_child(titulo)
	var sub := Label.new()
	sub.text = "Fangame de Animon: Memories of Trey (LumenTale)  ·  v" + Actualizador.version_actual + "  ·  Elige tu Animon inicial"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.modulate = Color(0.85, 0.9, 1)
	raiz.add_child(sub)

	var cuerpo := HBoxContainer.new()
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cuerpo.add_theme_constant_override("separation", 18)
	raiz.add_child(cuerpo)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	cuerpo.add_child(grid)
	for id in Data.STARTERS:
		var a: Dictionary = Data.animon[id]
		var b := Button.new()
		b.custom_minimum_size = Vector2(170, 240)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.clip_contents = true
		Kit.estilo_boton(b)
		var carta := TextureRect.new()
		carta.texture = Data.tex(a.get("carta", ""))
		carta.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		carta.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		carta.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		carta.set_anchors_preset(Control.PRESET_FULL_RECT)
		carta.offset_left = 6; carta.offset_top = 6; carta.offset_right = -6; carta.offset_bottom = -34
		carta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(carta)
		var n := Label.new()
		n.text = a["nombre"]
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		n.offset_top = -32
		n.add_theme_font_size_override("font_size", 20)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(n)
		b.pressed.connect(_elegir.bind(id))
		grid.add_child(b)
		_botones[id] = b

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(380, 0)
	panel.add_theme_stylebox_override("panel", Kit.estilo_panel())
	cuerpo.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	panel.add_child(pv)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info.add_theme_font_override("normal_font", load("res://assets/fonts/SairaCondensed-Medium.ttf"))
	_info.add_theme_font_size_override("normal_font_size", 18)
	_info.add_theme_font_size_override("bold_font_size", 26)
	pv.add_child(_info)
	_start = Button.new()
	_start.text = "¡A JUGAR!"
	_start.custom_minimum_size = Vector2(0, 64)
	_start.add_theme_font_size_override("font_size", 30)
	_start.pressed.connect(_jugar)
	Kit.estilo_boton(_start)
	pv.add_child(_start)
	var opc := Button.new()
	opc.text = "Opciones"
	opc.custom_minimum_size = Vector2(0, 44)
	opc.pressed.connect(_abrir_opciones.bind(""))
	Kit.estilo_boton(opc)
	opc.icon = Kit.tex("control")
	pv.add_child(opc)
	var act := Button.new()
	act.text = "Buscar actualización"
	act.custom_minimum_size = Vector2(0, 44)
	act.pressed.connect(_abrir_opciones.bind("actualizador"))
	Kit.estilo_boton(act)
	act.icon = Kit.tex("lumen")
	pv.add_child(act)
	var salir := Button.new()
	salir.text = "Salir"
	salir.custom_minimum_size = Vector2(0, 40)
	salir.pressed.connect(func(): get_tree().quit())
	Kit.estilo_boton(salir)
	pv.add_child(salir)
	_elegir(Data.starter if Data.STARTERS.has(Data.starter) else "cadedro")
	Actualizador.confirmar_arranque()
	if Actualizador.aviso_arranque != "":
		sub.text = Actualizador.aviso_arranque

func _elegir(id: String) -> void:
	_sel = id
	for k in _botones:
		_botones[k].button_pressed = (k == id)
	var a: Dictionary = Data.animon[id]
	var st: Array = a["stats"]
	var t := "[b]%s[/b]\n%s   [color=#%s]%s[/color]\n\n" % [a["nombre"], Kit.bb_tipos(id, 22), Data.ROL_COLOR[Data.rol(id)].to_html(false), Data.ROL_NOMBRE[Data.rol(id)]]
	t += "PV %d · ATQ %d · DEF %d · ATQ.E %d · DEF.E %d · VEL %d\n\n" % [st[0], st[1], st[2], st[3], st[4], st[5]]
	var cad := id
	var evos := []
	while Data.animon[cad]["evoluciona"].size() > 0:
		var e: Dictionary = Data.animon[cad]["evoluciona"][0]
		evos.append("%s (Nv %d)" % [Data.animon[e["a"]]["nombre"], int(e["nivel"])])
		cad = e["a"]
	if evos.size() > 0:
		t += "[color=#9fe39f]Evoluciona: " + " → ".join(evos) + "[/color]\n\n"
	t += "[i]" + str(a["desc"]) + "[/i]"
	_info.text = t

func _abrir_opciones(pestana: String) -> void:
	var o = OpcionesUI.new()
	add_child(o)
	o.abrir(pestana)
	o.editar_hud.connect(_editar_hud.bind(o))

## Editor de HUD desde el menú: HUD de muestra sobre el fondo del menú
func _editar_hud(o) -> void:
	o.cerrar()
	var h = Hud.new()
	add_child(h)
	h.lb_tiempo.text = "12:34"
	h.lb_nivel.text = "Nv 12"
	h.lb_kills.text = "Derrotados: 345"
	h.bar_xp.value = 60
	h.bar_pv.value = 80
	var muestra := []
	for id in Data.STARTERS:
		muestra.append({"id": id, "nivel": 10, "rol": Data.rol(id), "pv": 70.0, "pv_max": 100.0, "caido": id == "sapsy", "t_reanimar": 12.0})
	h.refrescar_equipo(muestra)
	var e = HudEditor.new()
	add_child(e)
	e.abrir(h)
	e.cerrado.connect(h.queue_free)

func _jugar() -> void:
	Data.starter = _sel
	get_tree().change_scene_to_file("res://scenes/game.tscn")
