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
## 1.1: menú de inicio rediseñado. Cada pieza se coloca a mano dentro del margen seguro de la pantalla
## (logo y texto en la franja de arriba, cartas a la izquierda, ficha y botones a la derecha) y se puede
## mover, escalar, atenuar u ocultar desde «Editar menú» (scripts/ui/menu_editor.gd).

const PIEZAS := {
	"logo": "Logo del juego",
	"texto": "Texto de versión",
	"cartas": "Cartas de iniciales",
	"info": "Ficha del Animon",
	"jugar": "Jugar e Historia",
	"menu": "Tienda, Opciones y Salir",
}
## Piezas que se pueden ocultar (las otras siempre quedan: sin ellas no se podría jugar)
const OCULTABLES := ["logo", "texto", "info"]
const ASPECTO_CARTA := 360.0 / 508.0
const TOQUES_DEV := 7

var _sel := "cadedro"
var _info: RichTextLabel
var _botones := {}
var _start: Button
var piezas := {}
var base := {}
var modo_edicion := false
var _grid: GridContainer
var _lb_texto: Label
var _texto_normal := ""
var _bt_editar: Button
var _bt_dev: Button
var _toques := 0
var _t_toque := 0.0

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
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var oscuro := ColorRect.new()
	oscuro.color = Color(0.03, 0.05, 0.1, 0.55)
	oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	oscuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(oscuro)

	# logo de Animon: Memories of Trey + "Survivor" (esquina de arriba a la izquierda)
	var logo := TextureRect.new()
	logo.texture = Kit.tex("logo_animon_survivor")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pieza("logo", logo)

	_lb_texto = Label.new()
	_texto_normal = "Fangame de Animon: Memories of Trey (LumenTale)  ·  v" + Actualizador.version_actual + "  ·  Elige tu Animon inicial"
	_lb_texto.text = _texto_normal
	_lb_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lb_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lb_texto.add_theme_font_size_override("font_size", 19)
	_lb_texto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_lb_texto.add_theme_constant_override("outline_size", 5)
	_lb_texto.modulate = Color(0.88, 0.92, 1)
	_lb_texto.mouse_filter = Control.MOUSE_FILTER_STOP
	_lb_texto.gui_input.connect(_toque_texto)
	_pieza("texto", _lb_texto)

	_construir_cartas()
	_construir_info()
	_construir_jugar()
	_construir_menu()

	# botones de la cabecera (siempre arriba a la derecha)
	_bt_editar = Button.new()
	_bt_editar.text = "Editar menú"
	_bt_editar.name = "BotonEditarMenu"
	Kit.estilo_boton(_bt_editar)
	_bt_editar.add_theme_font_size_override("font_size", 16)
	_bt_editar.pressed.connect(_editar_menu)
	add_child(_bt_editar)
	_bt_dev = Button.new()
	_bt_dev.text = "DEV"
	_bt_dev.name = "BotonDev"
	Kit.estilo_boton(_bt_dev)
	_bt_dev.add_theme_font_size_override("font_size", 16)
	_bt_dev.add_theme_color_override("font_color", Color(1, 0.8, 0.4))
	_bt_dev.pressed.connect(_abrir_dev)
	add_child(_bt_dev)

	get_viewport().size_changed.connect(_disponer)
	_disponer()
	_elegir(Data.starter if Data.STARTERS.has(Data.starter) else "cadedro")
	Actualizador.confirmar_arranque()
	if Actualizador.aviso_arranque != "":
		_lb_texto.text = Actualizador.aviso_arranque

func _pieza(id: String, nodo: Control) -> void:
	nodo.name = "Pieza_" + id
	add_child(nodo)
	piezas[id] = nodo

func _construir_cartas() -> void:
	var cont := CenterContainer.new()
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	cont.add_child(_grid)
	for id in Data.STARTERS:
		var a: Dictionary = Data.animon[id]
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 230)
		b.toggle_mode = true
		b.clip_contents = true
		Kit.estilo_boton(b)
		var carta := TextureRect.new()
		carta.name = "Carta"
		carta.texture = Data.tex(a.get("carta", ""))
		carta.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		carta.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		carta.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		carta.set_anchors_preset(Control.PRESET_FULL_RECT)
		carta.offset_left = 6; carta.offset_top = 6; carta.offset_right = -6; carta.offset_bottom = -36
		carta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(carta)
		var n := Label.new()
		n.name = "Nombre"
		n.text = a["nombre"]
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		n.offset_top = -34
		n.offset_bottom = -2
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
			cand.custom_minimum_size = Vector2(64, 64)
			cand.position = Vector2(-32, -64)
			cand.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(cand)
		b.pressed.connect(_elegir.bind(id))
		_grid.add_child(b)
		_botones[id] = b
	_pieza("cartas", cont)

func _construir_info() -> void:
	var panel := PanelContainer.new()
	var sb := Kit.estilo_panel()
	sb.set_content_margin_all(14)
	sb.content_margin_left = 28
	sb.content_margin_right = 20
	panel.add_theme_stylebox_override("panel", sb)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_info.add_theme_font_override("normal_font", load("res://assets/fonts/SairaCondensed-Medium.ttf"))
	_info.add_theme_font_size_override("normal_font_size", 18)
	_info.add_theme_font_size_override("bold_font_size", 26)
	panel.add_child(_info)
	_pieza("info", panel)

func _construir_jugar() -> void:
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	_start = Button.new()
	_start.name = "BotonJugar"
	_start.text = "¡A JUGAR!"
	_start.custom_minimum_size = Vector2(0, 40)
	_start.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_start.size_flags_stretch_ratio = 1.5
	_start.add_theme_font_size_override("font_size", 30)
	_start.pressed.connect(_jugar)
	Kit.estilo_boton(_start)
	pv.add_child(_start)
	# 0.15: modo Historia con los eventos y cinemáticas originales
	var H = load("res://scripts/historia/historia.gd")
	var fh := HBoxContainer.new()
	fh.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fh.add_theme_constant_override("separation", 8)
	pv.add_child(fh)
	var bh := Button.new()
	H.ajustar_capitulo()
	var tit_cap: String = "Historia: Cap. %d %s" % [H.capitulo(), H.nombre_capitulo()]
	bh.text = "%s (%s)" % [tit_cap, H.progreso_texto()] if bool(H.estado().get("visto", false)) else tit_cap
	bh.name = "BotonHistoria"
	bh.custom_minimum_size = Vector2(0, 34)
	bh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.size_flags_vertical = Control.SIZE_EXPAND_FILL
	Kit.estilo_boton(bh)
	bh.add_theme_font_size_override("font_size", 19)
	bh.pressed.connect(_historia.bind(false))
	fh.add_child(bh)
	if bool(H.estado().get("visto", false)):
		var br := Button.new()
		br.text = "Desde el inicio"
		br.custom_minimum_size = Vector2(0, 34)
		br.size_flags_vertical = Control.SIZE_EXPAND_FILL
		Kit.estilo_boton(br)
		br.add_theme_font_size_override("font_size", 15)
		br.pressed.connect(_historia.bind(true))
		fh.add_child(br)
	var hay_guardada := false
	for n in range(1, Config.i("guardado", "ranuras") + 1):
		hay_guardada = hay_guardada or Guardado.existe(n)
	var bc := Button.new()
	bc.name = "BotonPartidas"
	bc.text = "Partidas guardadas" + (" (continuar)" if hay_guardada else "")
	bc.custom_minimum_size = Vector2(0, 32)
	bc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bc.size_flags_stretch_ratio = 0.9
	bc.icon = Data.tex("res://assets/ui/mapa/guardar_b.png")
	bc.expand_icon = true
	bc.add_theme_constant_override("icon_max_width", 22)
	Kit.estilo_boton(bc)
	bc.add_theme_font_size_override("font_size", 17)
	bc.pressed.connect(_abrir_mundo.bind("partidas"))
	pv.add_child(bc)
	_pieza("jugar", pv)

func _construir_menu() -> void:
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	var fila1 := HBoxContainer.new()
	fila1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fila1.add_theme_constant_override("separation", 8)
	pv.add_child(fila1)
	for par in [["Tienda", "dinero", 0], ["Logros", "logros", 1], ["Animonpedia", "notas", 2]]:
		var bm := Button.new()
		bm.text = par[0]
		bm.custom_minimum_size = Vector2(0, 32)
		bm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bm.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bm.pressed.connect(_abrir_meta.bind(par[2]))
		Kit.estilo_boton(bm)
		bm.add_theme_font_size_override("font_size", 17)
		bm.icon = Meta.icono(par[1])
		bm.expand_icon = true
		bm.add_theme_constant_override("icon_max_width", 22)
		fila1.add_child(bm)
	var fila2 := HBoxContainer.new()
	fila2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fila2.add_theme_constant_override("separation", 8)
	pv.add_child(fila2)
	for par in [["Opciones", _abrir_opciones.bind(""), "control"], ["Actualizar", _abrir_opciones.bind("actualizador"), "lumen"], ["Salir", func(): get_tree().quit(), ""]]:
		var bo := Button.new()
		bo.text = par[0]
		bo.custom_minimum_size = Vector2(0, 32)
		bo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bo.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bo.pressed.connect(par[1])
		Kit.estilo_boton(bo)
		bo.add_theme_font_size_override("font_size", 17)
		if par[2] != "":
			bo.icon = Kit.tex(par[2])
		fila2.add_child(bo)
	_pieza("menu", pv)

# ---------------------------------------------------------------- disposición y editor de menú
## Valores del diseño propio de una pieza: desplazamiento (fracción de pantalla), tamaño, opacidad y si está oculta
func valores(id: String, perfil := "") -> Dictionary:
	if perfil == "":
		perfil = Opciones.perfil()
	var d: Dictionary = Opciones.datos["menu"][perfil].get(id, {})
	return {
		"x": float(d.get("x", 0.0)), "y": float(d.get("y", 0.0)),
		"esc": clampf(float(d.get("esc", 1.0)), 0.5, 1.6),
		"op": clampf(float(d.get("op", 1.0)), 0.15, 1.0),
		"oculto": bool(d.get("oculto", false)) and OCULTABLES.has(id),
	}

## Rectángulos de fábrica de cada pieza (antes del diseño propio), dentro del margen seguro.
## Se prueban dos disposiciones y se usa la que deja las cartas más grandes:
##  A) logo y texto en una franja arriba;  B) logo y texto en una columna a la izquierda (pantallas muy anchas).
func calcular_base() -> Dictionary:
	var vp := get_viewport_rect().size
	var m := Kit.margen_seguro(self)
	var c := Rect2(m.x, m.y, vp.x - m.x - m.z, vp.y - m.y - m.w)
	var a := _base_a(c)
	var b := _base_b(c)
	return b if _mejor_cartas(b["cartas"].size).x > _mejor_cartas(a["cartas"].size).x * 1.04 else a

func _columna_derecha(c: Rect2, por: float, alto: float, r: Dictionary) -> float:
	var gap := 12.0
	var rw := clampf(c.size.x * 0.31, 330.0, 470.0)
	var mh := clampf(alto * 0.19, 92.0, 116.0)
	var jh := clampf(alto * 0.31, 168.0, 210.0)
	var ih := maxf(alto - mh - jh - gap * 2.0, 120.0)
	var rx := c.end.x - rw
	r["info"] = Rect2(rx, por, rw, ih)
	r["jugar"] = Rect2(rx, por + ih + gap, rw, jh)
	r["menu"] = Rect2(rx, por + ih + jh + gap * 2.0, rw, mh)
	return rx

func _base_a(c: Rect2) -> Dictionary:
	var gap := 12.0
	var hh := clampf(c.size.y * 0.13, 58.0, 96.0)
	var lw := hh * 1.52
	var cab := 150.0 + (96.0 if Opciones.g("dev") else 0.0)
	var r := {"_b": false}
	r["logo"] = Rect2(c.position, Vector2(lw, hh))
	r["texto"] = Rect2(c.position.x + lw + 16.0, c.position.y, maxf(160.0, c.size.x - lw - 16.0 - cab - 12.0), hh)
	var by := c.position.y + hh + gap
	var rx := _columna_derecha(c, by, c.end.y - by, r)
	r["cartas"] = Rect2(c.position.x, by, maxf(200.0, rx - gap - c.position.x), c.end.y - by)
	r["_cab"] = Rect2(c.end.x - cab, c.position.y, cab, 40.0)
	return r

func _base_b(c: Rect2) -> Dictionary:
	var gap := 12.0
	var lw := clampf(c.size.x * 0.15, 150.0, 230.0)
	var lh := lw / 1.52
	var r := {"_b": true}
	r["logo"] = Rect2(c.position, Vector2(lw, lh))
	var alto_t := clampf(c.size.y * 0.3, 100.0, 210.0)
	r["texto"] = Rect2(c.position.x, c.position.y + lh + 8.0, lw, alto_t)
	var rx := _columna_derecha(c, c.position.y, c.size.y, r)
	var x0 := c.position.x + lw + gap
	r["cartas"] = Rect2(x0, c.position.y, maxf(200.0, rx - gap - x0), c.size.y)
	var ancho_cab := lw
	r["_cab"] = Rect2(c.position.x, c.end.y - (40.0 + (48.0 if Opciones.g("dev") else 0.0)), ancho_cab, 40.0 + (48.0 if Opciones.g("dev") else 0.0))
	return r

## Rectángulo final de una pieza (fábrica + diseño propio del perfil indicado)
func rect_pieza(id: String, perfil := "") -> Rect2:
	var vp := get_viewport_rect().size
	var b: Rect2 = base[id]
	var v := valores(id, perfil)
	var sz: Vector2 = b.size * float(v["esc"])
	return Rect2(b.position + Vector2(float(v["x"]) * vp.x, float(v["y"]) * vp.y), sz)

func _disponer() -> void:
	aplicar_diseno()

## Si cambia el tamaño del viewport (giro, escala de la ventana) se vuelve a disponer todo
var _vp_previo := Vector2.ZERO
func _process(_d: float) -> void:
	var vp := get_viewport_rect().size
	if vp != _vp_previo:
		_vp_previo = vp
		if not piezas.is_empty():
			aplicar_diseno()

func aplicar_diseno(perfil := "") -> void:
	base = calcular_base()
	for id in piezas:
		var p: Control = piezas[id]
		var v := valores(id, perfil)
		var r := rect_pieza(id, perfil)
		p.position = r.position
		p.size = r.size
		p.modulate.a = float(v["op"]) if id != "texto" else float(v["op"])
		p.visible = not bool(v["oculto"]) or modo_edicion
		if bool(v["oculto"]) and modo_edicion:
			p.modulate.a = 0.3
	_ajustar_cartas(piezas["cartas"].size)
	var cab: Rect2 = base["_cab"]
	var dev: bool = bool(Opciones.g("dev"))
	_bt_dev.visible = dev
	if bool(base["_b"]):
		_bt_editar.size = Vector2(cab.size.x, 40)
		_bt_editar.position = Vector2(cab.position.x, cab.end.y - 40.0)
		_bt_dev.size = Vector2(cab.size.x, 40)
		_bt_dev.position = Vector2(cab.position.x, cab.end.y - 88.0)
		_lb_texto.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_lb_texto.add_theme_font_size_override("font_size", 15)
	else:
		_bt_editar.size = Vector2(150, 40)
		_bt_editar.position = Vector2(cab.end.x - 150.0, cab.position.y)
		_bt_dev.size = Vector2(84, 40)
		_bt_dev.position = Vector2(cab.end.x - 150.0 - 96.0, cab.position.y)
		_lb_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lb_texto.add_theme_font_size_override("font_size", 19 if piezas["texto"].size.x > 520 else 16)
	# el texto con ajuste de línea necesita fijar el ancho antes que el alto
	var rt: Rect2 = rect_pieza("texto", perfil)
	piezas["texto"].size = Vector2(rt.size.x, 1.0)
	piezas["texto"].size = rt.size

## Mejor reparto de las cartas en 2, 3 o 6 columnas para un recuadro: devuelve (ancho de imagen, columnas)
func _mejor_cartas(sz: Vector2) -> Vector2:
	var n := Data.STARTERS.size()
	var sep := 10.0
	var nombre_alto := 38.0
	var mejor := 0.0
	var cols_m := 3
	for cols in [2, 3, 6]:
		var nc: int = cols
		var filas: int = ceili(n / float(nc))
		var cw: float = (sz.x - (nc - 1) * sep) / nc
		var ch: float = (sz.y - (filas - 1) * sep) / filas
		var ih: float = ch - nombre_alto - 12.0
		var iw0: float = minf(cw - 12.0, ih * ASPECTO_CARTA)
		if iw0 > mejor:
			mejor = iw0
			cols_m = nc
	return Vector2(maxf(mejor, 44.0), cols_m)

## Reparte las cartas con el mejor reparto y las centra en su recuadro
func _ajustar_cartas(sz: Vector2) -> void:
	var nombre_alto := 38.0
	var mc := _mejor_cartas(sz)
	var iw: float = mc.x
	_grid.columns = int(mc.y)
	for id in _botones:
		var b: Button = _botones[id]
		b.custom_minimum_size = Vector2(iw + 12.0, iw / ASPECTO_CARTA + 12.0 + nombre_alto)
		b.get_node("Nombre").add_theme_font_size_override("font_size", int(clampf(iw * 0.12, 13.0, 24.0)))
		b.get_node("Carta").offset_bottom = -nombre_alto

func _editar_menu() -> void:
	var E = load("res://scripts/ui/menu_editor.gd").new()
	add_child(E)
	E.abrir(self)

func _abrir_dev() -> void:
	var D = load("res://scripts/ui/dev_ui.gd").new()
	add_child(D)
	D.abrir()
	var cambio := [false]
	D.cambiado.connect(func(): cambio[0] = true)
	D.cerrado.connect(func(): get_tree().reload_current_scene.call_deferred())

## 7 toques seguidos en el texto de versión activan o desactivan la sección de desarrollador
func _toque_texto(ev: InputEvent) -> void:
	if modo_edicion:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var ahora := Time.get_ticks_msec() / 1000.0
		_toques = _toques + 1 if ahora - _t_toque < 1.5 else 1
		_t_toque = ahora
		if _toques >= TOQUES_DEV:
			_toques = 0
			var nuevo := not bool(Opciones.g("dev"))
			Opciones.poner("dev", nuevo)
			_lb_texto.text = "Modo desarrollador " + ("activado" if nuevo else "desactivado")
			aplicar_diseno()
			get_tree().create_timer(2.5).timeout.connect(func(): if is_instance_valid(_lb_texto): _lb_texto.text = _texto_normal)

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
	H.modo_nivel = ""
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
