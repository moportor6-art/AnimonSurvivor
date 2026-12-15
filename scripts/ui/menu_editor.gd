extends CanvasLayer
## 1.1: editor del menú de inicio. Mover (arrastrando), tamaño, opacidad y ocultar cada pieza del menú.
## Perfil táctil / PC, preajustes (Espejo, Compacto, Transparente), 3 diseños propios y deshacer.
## Mismo estilo que el editor de HUD. Las piezas esenciales (cartas, Jugar, Tienda/Opciones) no se pueden ocultar.

signal cerrado

const Kit := preload("res://scripts/ui/ui_kit.gd")
const PREAJUSTES := ["Espejo", "Compacto", "Transparente"]

var menu
var perfil_ed := ""
var sel := "cartas"
var _deshacer: Array = []
var _arrastrando := false
var _movido := false
var _capa: Control
var _barra: PanelContainer
var _lb_sel: Label
var _sl_esc: HSlider
var _sl_op: HSlider
var _bt_ocultar: Button
var _op_perfil: OptionButton
var _op_pieza: OptionButton
var _op_diseno: OptionButton
var _op_pre: OptionButton
var _arriba := false
var _ignorar := false
var _lb_aviso: Label

func abrir(p_menu) -> void:
	menu = p_menu
	layer = 30
	perfil_ed = Opciones.perfil()
	menu.modo_edicion = true
	_construir()
	_vista()
	_elegir(sel)

func perfil() -> Dictionary:
	return Opciones.datos["menu"][perfil_ed]

func _construir() -> void:
	_capa = Control.new()
	_capa.name = "CapaEdicion"
	_capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa.mouse_filter = Control.MOUSE_FILTER_STOP
	_capa.gui_input.connect(_entrada)
	_capa.draw.connect(_dibujar_marcos)
	add_child(_capa)

	_barra = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.13, 0.95)
	sb.border_color = Color(1, 0.85, 0.4)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(10)
	_barra.add_theme_stylebox_override("panel", sb)
	add_child(_barra)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_barra.add_child(v)

	var f1 := HBoxContainer.new()
	v.add_child(f1)
	_lb_sel = Kit.label(18)
	_lb_sel.add_theme_color_override("font_color", Color(1, 0.9, 0.45))
	_lb_sel.custom_minimum_size.x = 170
	f1.add_child(_lb_sel)
	_op_pieza = OptionButton.new()
	for id in menu.PIEZAS:
		_op_pieza.add_item(menu.PIEZAS[id])
		_op_pieza.set_item_metadata(_op_pieza.item_count - 1, id)
	_op_pieza.item_selected.connect(func(i): _elegir(_op_pieza.get_item_metadata(i)))
	f1.add_child(_op_pieza)
	_op_perfil = OptionButton.new()
	_op_perfil.add_item("Perfil táctil")
	_op_perfil.add_item("Perfil PC")
	_op_perfil.selected = 0 if perfil_ed == "tactil" else 1
	_op_perfil.item_selected.connect(_cambiar_perfil)
	f1.add_child(_op_perfil)
	Kit.boton(f1, "▲▼", _mover_barra, 40).custom_minimum_size.x = 48

	var f2 := HBoxContainer.new()
	v.add_child(f2)
	_sl_esc = _slider(f2, "Tamaño", 0.5, 1.6, 0.05, "esc")
	_sl_op = _slider(f2, "Opacidad", 0.15, 1.0, 0.05, "op")

	var f3 := HBoxContainer.new()
	v.add_child(f3)
	_bt_ocultar = Kit.boton(f3, "Ocultar", _alternar_oculto, 40)
	_bt_ocultar.name = "BotonOcultar"
	Kit.boton(f3, "Deshacer", _deshacer_paso, 40)
	Kit.boton(f3, "Restablecer pieza", _restablecer_pieza, 40)
	Kit.boton(f3, "Restablecer todo", _restablecer_todo, 40)

	var f4 := HBoxContainer.new()
	v.add_child(f4)
	_op_pre = OptionButton.new()
	_op_pre.add_item("Preajuste...")
	for nombre in PREAJUSTES:
		_op_pre.add_item(nombre)
	_op_pre.item_selected.connect(_al_preajuste)
	f4.add_child(_op_pre)
	_op_diseno = OptionButton.new()
	for i in 3:
		_op_diseno.add_item("Diseño %d" % (i + 1))
	f4.add_child(_op_diseno)
	Kit.boton(f4, "Guardar", _guardar_diseno, 40)
	Kit.boton(f4, "Cargar", _cargar_diseno, 40)
	var listo := Kit.boton(f4, "Listo", cerrar, 40)
	listo.name = "BotonListo"
	listo.add_theme_color_override("font_color", Color(0.5, 1, 0.6))
	for c in [f3, f4]:
		for b in c.get_children():
			if b is Button:
				b.add_theme_font_size_override("font_size", 16)
	_lb_aviso = Kit.label(15)
	_lb_aviso.add_theme_color_override("font_color", Color(1, 0.8, 0.5))
	_lb_aviso.text = "Arrastra una pieza para moverla. Elige la pieza en la lista o tocándola."
	v.add_child(_lb_aviso)
	_barra.resized.connect(_colocar_barra)
	_colocar_barra()

func _cambiar_perfil(i: int) -> void:
	perfil_ed = "tactil" if i == 0 else "pc"
	_deshacer.clear()
	_vista()

func _mover_barra() -> void:
	_arriba = not _arriba
	_colocar_barra()

func _al_preajuste(i: int) -> void:
	if i > 0:
		_preajuste(PREAJUSTES[i - 1])
	_op_pre.selected = 0

func _al_slider(x: float, clave: String) -> void:
	if not _ignorar:
		_cambiar(clave, x)

func _slider(padre: Container, nombre: String, mn: float, mx: float, paso: float, clave: String) -> HSlider:
	var l := Kit.label(15)
	l.text = nombre
	padre.add_child(l)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = paso
	s.custom_minimum_size = Vector2(190, 32)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(_al_slider.bind(clave))
	s.drag_started.connect(_empujar)
	padre.add_child(s)
	return s

func _colocar_barra() -> void:
	var vp: Vector2 = _capa.get_viewport_rect().size
	_barra.position = Vector2((vp.x - _barra.size.x) * 0.5, 8.0 if _arriba else vp.y - _barra.size.y - 8.0)

func _vista() -> void:
	menu.aplicar_diseno(perfil_ed)
	_capa.queue_redraw()
	_refrescar_controles()

func _elegir(id: String) -> void:
	sel = id
	for i in _op_pieza.item_count:
		if _op_pieza.get_item_metadata(i) == id:
			_op_pieza.selected = i
	_refrescar_controles()
	_capa.queue_redraw()

func _refrescar_controles() -> void:
	var v: Dictionary = menu.valores(sel, perfil_ed)
	_ignorar = true
	_lb_sel.text = menu.PIEZAS[sel]
	_sl_esc.value = float(v["esc"])
	_sl_op.value = float(v["op"])
	var puede: bool = menu.OCULTABLES.has(sel)
	_bt_ocultar.disabled = not puede
	_bt_ocultar.text = ("Mostrar" if v["oculto"] else "Ocultar") if puede else "Siempre visible"
	_ignorar = false

func _empujar() -> void:
	_deshacer.append(JSON.stringify(perfil()))
	if _deshacer.size() > 60:
		_deshacer.pop_front()

func _escribir(id: String, k: String, valor) -> void:
	var p := perfil()
	if not p.has(id):
		p[id] = {}
	p[id][k] = valor

func _cambiar(k: String, valor) -> void:
	_escribir(sel, k, valor)
	_guardar()

func _guardar() -> void:
	Opciones.guardar(false)
	_vista()

func _alternar_oculto() -> void:
	if not menu.OCULTABLES.has(sel):
		return
	_empujar()
	var v: Dictionary = menu.valores(sel, perfil_ed)
	_escribir(sel, "oculto", not v["oculto"])
	_guardar()

func _deshacer_paso() -> void:
	if _deshacer.is_empty():
		return
	Opciones.datos["menu"][perfil_ed] = JSON.parse_string(_deshacer.pop_back())
	_guardar()

func _restablecer_pieza() -> void:
	_empujar()
	perfil().erase(sel)
	_guardar()

func _restablecer_todo() -> void:
	_empujar()
	Opciones.datos["menu"][perfil_ed] = {}
	_guardar()

func _preajuste(nombre: String) -> void:
	_empujar()
	var p := {}
	var vp: Vector2 = _capa.get_viewport_rect().size
	for id in menu.PIEZAS:
		var b: Rect2 = menu.base[id]
		match nombre:
			"Espejo":
				# izquierda ↔ derecha: logo y cartas a un lado, ficha y botones al otro
				p[id] = {"x": (vp.x - 2.0 * b.position.x - b.size.x) / vp.x}
			"Compacto":
				if id != "logo" and id != "texto":
					p[id] = {"esc": 0.85}
			"Transparente":
				if id == "info" or id == "logo" or id == "texto":
					p[id] = {"op": 0.6}
	Opciones.datos["menu"][perfil_ed] = p
	_guardar()

func _guardar_diseno() -> void:
	Opciones.datos["disenos_menu"][_op_diseno.selected] = perfil().duplicate(true)
	Opciones.guardar(false)
	_lb_aviso.text = "Diseño %d guardado." % (_op_diseno.selected + 1)

func _cargar_diseno() -> void:
	var d = Opciones.datos["disenos_menu"][_op_diseno.selected]
	if d is Dictionary and not d.is_empty():
		_empujar()
		Opciones.datos["menu"][perfil_ed] = d.duplicate(true)
		_guardar()
		_lb_aviso.text = "Diseño %d cargado." % (_op_diseno.selected + 1)
	else:
		_lb_aviso.text = "El diseño %d está vacío." % (_op_diseno.selected + 1)

func _pieza_en(pos: Vector2) -> String:
	var ids: Array = menu.piezas.keys()
	ids.reverse()
	for id in ids:
		var p: Control = menu.piezas[id]
		if not p.visible:
			continue
		if Rect2(p.global_position, p.size).has_point(pos):
			return id
	return ""

func _entrada(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			var id := _pieza_en(ev.position)
			if id != "":
				_elegir(id)
				_empujar()
				_arrastrando = true
				_movido = false
		else:
			if _arrastrando and not _movido:
				_deshacer.pop_back()
			_arrastrando = false
			if _movido:
				Opciones.guardar(false)
				_movido = false
	elif ev is InputEventMouseMotion and _arrastrando:
		var vp: Vector2 = _capa.get_viewport_rect().size
		var v: Dictionary = menu.valores(sel, perfil_ed)
		var r: Rect2 = menu.rect_pieza(sel, perfil_ed)
		var nueva: Vector2 = r.position + ev.relative
		# al menos un cuarto de la pieza tiene que quedar dentro de la pantalla
		nueva.x = clampf(nueva.x, -r.size.x * 0.75, vp.x - r.size.x * 0.25)
		nueva.y = clampf(nueva.y, -r.size.y * 0.75, vp.y - r.size.y * 0.25)
		var b: Rect2 = menu.base[sel]
		_escribir(sel, "x", (nueva.x - b.position.x) / vp.x)
		_escribir(sel, "y", (nueva.y - b.position.y) / vp.y)
		_movido = true
		menu.aplicar_diseno(perfil_ed)
		_capa.queue_redraw()

func _dibujar_marcos() -> void:
	_capa.draw_rect(Rect2(Vector2.ZERO, _capa.size), Color(0, 0, 0, 0.25))
	var fuente := ThemeDB.fallback_font
	for id in menu.piezas:
		var p: Control = menu.piezas[id]
		if not p.visible:
			continue
		var r := Rect2(p.global_position, p.size)
		var col := Color(1, 0.85, 0.3) if id == sel else Color(1, 1, 1, 0.5)
		_capa.draw_rect(r, col, false, 3.0 if id == sel else 1.5)
		_capa.draw_string(fuente, r.position + Vector2(6, 18), menu.PIEZAS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)

func cerrar() -> void:
	menu.modo_edicion = false
	Opciones.guardar(true)
	menu.aplicar_diseno()
	cerrado.emit()
	queue_free()
