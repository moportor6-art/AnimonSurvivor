extends Control
## Menú principal: elegir Animon inicial, opciones y actualizador.

const OpcionesUI := preload("res://scripts/ui/opciones_ui.gd")
const HudEditor := preload("res://scripts/ui/hud_editor.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Meta := preload("res://scripts/meta/meta.gd")
const MetaUI := preload("res://scripts/ui/meta_ui.gd")
const Kit := preload("res://scripts/ui/ui_kit.gd")
const MundoUI := preload("res://scripts/ui/mundo_ui.gd")
const Guardado := preload("res://scripts/meta/guardado.gd")

var _sel := "cadedro"
var _info: RichTextLabel
var _botones := {}
var _start: Button

func _ready() -> void:
	Audio.musica("titulo")
	Audio.ambiente("")
	Audio.clima("")
	Audio.bucle("")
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
		if not Meta.inicial_desbloqueado(id):
			carta.modulate = Color(0.15, 0.15, 0.2)
			var cand := TextureRect.new()
			cand.texture = Meta.icono("logro_0")
			cand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			cand.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			cand.set_anchors_preset(Control.PRESET_CENTER)
			cand.custom_minimum_size = Vector2(70, 70)
			cand.position = Vector2(-35, -60)
			cand.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(cand)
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
	# 0.15: modo Historia con los eventos y cinemáticas originales
	var H = load("res://scripts/historia/historia.gd")
	var fh := HBoxContainer.new()
	pv.add_child(fh)
	var bh := Button.new()
	bh.text = "Historia: Capítulo 1 (%s)" % H.progreso_texto() if bool(H.estado().get("visto", false)) else "Historia: Capítulo 1"
	bh.name = "BotonHistoria"
	bh.custom_minimum_size = Vector2(0, 50)
	bh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Kit.estilo_boton(bh)
	bh.add_theme_font_size_override("font_size", 19)
	bh.pressed.connect(_historia.bind(false))
	fh.add_child(bh)
	if bool(H.estado().get("visto", false)):
		var br := Button.new()
		br.text = "Desde el inicio"
		br.custom_minimum_size = Vector2(0, 50)
		Kit.estilo_boton(br)
		br.add_theme_font_size_override("font_size", 15)
		br.pressed.connect(_historia.bind(true))
		fh.add_child(br)
	var hay_guardada := false
	for n in range(1, Config.i("guardado", "ranuras") + 1):
		hay_guardada = hay_guardada or Guardado.existe(n)
	var bc := Button.new()
	bc.text = "Partidas guardadas" + (" (continuar)" if hay_guardada else "")
	bc.custom_minimum_size = Vector2(0, 44)
	bc.icon = Data.tex("res://assets/ui/mapa/guardar_b.png")
	bc.expand_icon = true
	bc.add_theme_constant_override("icon_max_width", 22)
	Kit.estilo_boton(bc)
	bc.add_theme_font_size_override("font_size", 17)
	bc.pressed.connect(_abrir_mundo.bind("partidas"))
	pv.add_child(bc)
	var fila1 := HBoxContainer.new()
	pv.add_child(fila1)
	for par in [["Tienda", "dinero", 0], ["Logros", "logros", 1], ["Animonpedia", "notas", 2]]:
		var bm := Button.new()
		bm.text = par[0]
		bm.custom_minimum_size = Vector2(0, 46)
		bm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bm.pressed.connect(_abrir_meta.bind(par[2]))
		Kit.estilo_boton(bm)
		bm.add_theme_font_size_override("font_size", 17)
		bm.icon = Meta.icono(par[1])
		bm.expand_icon = true
		bm.add_theme_constant_override("icon_max_width", 22)
		fila1.add_child(bm)
	var fila2 := HBoxContainer.new()
	pv.add_child(fila2)
	for par in [["Opciones", _abrir_opciones.bind(""), "control"], ["Actualizar", _abrir_opciones.bind("actualizador"), "lumen"], ["Salir", func(): get_tree().quit(), ""]]:
		var bo := Button.new()
		bo.text = par[0]
		bo.custom_minimum_size = Vector2(0, 42)
		bo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bo.pressed.connect(par[1])
		Kit.estilo_boton(bo)
		bo.add_theme_font_size_override("font_size", 17)
		if par[2] != "":
			bo.icon = Kit.tex(par[2])
		fila2.add_child(bo)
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
	if not Meta.inicial_desbloqueado(id):
		var req := Meta.requisito_inicial(id)
		t = "[b]%s[/b]  [color=#ff8a5c]Bloqueado[/color]\n\nDesbloquéalo con el logro [color=#ffd36b]%s[/color]:\n%s" % [a["nombre"], req.get("nombre", "?"), req.get("nota", "") if req.get("nota", "") != "" else req.get("desc", "")]
	_start.disabled = not Meta.inicial_desbloqueado(id)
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

func _abrir_meta(pestana: int) -> void:
	var m = MetaUI.new()
	add_child(m)
	m.abrir(pestana)

func _historia(desde_inicio: bool) -> void:
	var H = load("res://scripts/historia/historia.gd")
	if Meta.inicial_desbloqueado(_sel):
		Data.starter = _sel
	if desde_inicio or H.capitulo_completo():
		H.reiniciar()
	H.combate = {}
	H.resultado = ""
	get_tree().change_scene_to_file("res://scenes/historia.tscn")

func _jugar() -> void:
	if not Meta.inicial_desbloqueado(_sel):
		return
	Data.starter = _sel
	_abrir_mundo("mapa")

func _abrir_mundo(modo: String) -> void:
	var w = MundoUI.new()
	add_child(w)
	w.abrir(modo)
