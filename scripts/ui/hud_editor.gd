extends CanvasLayer
## Editor de HUD: mover, escalar, rotar, opacidad y ocultar cada pieza.
## Perfil táctil / PC, preajustes (Zurdo, Compacto, Grande, Transparente), 3 diseños propios y deshacer.

signal cerrado

const Kit := preload("res://scripts/ui/ui_kit.gd")
const PREAJUSTES := ["Zurdo", "Compacto", "Grande", "Transparente"]

var hud
var perfil_ed := ""
var sel := "pv"
var _deshacer: Array = []
var _arrastrando := false
var _movido := false
var _capa: Control
var _barra: PanelContainer
var _lb_sel: Label
var _sl_esc: HSlider
var _sl_rot: HSlider
var _sl_op: HSlider
var _bt_ocultar: Button
var _op_perfil: OptionButton
var _op_pieza: OptionButton
var _op_diseno: OptionButton
var _op_pre: OptionButton
var _arriba := false
var _ignorar := false
var _pausa_previa := false

func abrir(p_hud) -> void:
	hud = p_hud
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pausa_previa = get_tree().paused
	get_tree().paused = true
	perfil_ed = Opciones.perfil()
	hud.modo_edicion = true
	_construir()
	_vista()
	_elegir(sel)

func perfil() -> Dictionary:
	return Opciones.datos["hud"][perfil_ed]

func _construir() -> void:
	_capa = Control.new()
	_capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa.mouse_filter = Control.MOUSE_FILTER_STOP
	_capa.gui_input.connect(_entrada)
	_capa.draw.connect(_dibujar_marcos)
	add_child(_capa)

	_barra = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.13, 0.94)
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
	_lb_sel.custom_minimum_size.x = 150
	f1.add_child(_lb_sel)
	_op_pieza = OptionButton.new()
	for id in hud.DEFS:
		_op_pieza.add_item(hud.DEFS[id]["nombre"])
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
	_sl_esc = _slider(f2, "Tamaño", 0.4, 2.5, 0.05, "esc")
	_sl_rot = _slider(f2, "Giro", -180, 180, 5, "rot")
	_sl_op = _slider(f2, "Opacidad", 0.1, 1.0, 0.05, "op")

	var f3 := HBoxContainer.new()
	v.add_child(f3)
	_bt_ocultar = Kit.boton(f3, "Ocultar", _alternar_oculto, 40)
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
	listo.add_theme_color_override("font_color", Color(0.5, 1, 0.6))
	for c in [f3, f4]:
		for b in c.get_children():
			if b is Button:
				b.add_theme_font_size_override("font_size", 16)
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
	s.custom_minimum_size = Vector2(150, 32)
	s.value_changed.connect(_al_slider.bind(clave))
	s.drag_started.connect(_empujar)
	padre.add_child(s)
	return s

func _colocar_barra() -> void:
	var vp: Vector2 = _capa.get_viewport_rect().size
	_barra.position = Vector2((vp.x - _barra.size.x) * 0.5, 8.0 if _arriba else vp.y - _barra.size.y - 8.0)

func _vista() -> void:
	hud.aplicar_diseno(perfil())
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
	var v: Dictionary = hud.valores(sel, perfil())
	_ignorar = true
	_lb_sel.text = hud.DEFS[sel]["nombre"]
	_sl_esc.value = float(v["esc"])
	_sl_rot.value = float(v["rot"])
	_sl_op.value = float(v["op"])
	_bt_ocultar.text = "Mostrar" if v["oculto"] else "Ocultar"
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
	_empujar()
	var v: Dictionary = hud.valores(sel, perfil())
	_escribir(sel, "oculto", not v["oculto"])
	_guardar()

func _deshacer_paso() -> void:
	if _deshacer.is_empty():
		return
	Opciones.datos["hud"][perfil_ed] = JSON.parse_string(_deshacer.pop_back())
	_guardar()

func _restablecer_pieza() -> void:
	_empujar()
	perfil().erase(sel)
	_guardar()

func _restablecer_todo() -> void:
	_empujar()
	Opciones.datos["hud"][perfil_ed] = {}
	_guardar()

func _preajuste(nombre: String) -> void:
	_empujar()
	var p := {}
	var vp: Vector2 = _capa.get_viewport_rect().size
	for id in hud.DEFS:
		match nombre:
			"Zurdo":
				var w: float = hud.tam_base(id).x / vp.x
				p[id] = {"x": 1.0 - float(hud.DEFS[id]["x"]) - w}
			"Compacto":
				p[id] = {"esc": 0.8}
			"Grande":
				p[id] = {"esc": 1.25}
			"Transparente":
				p[id] = {"op": 0.55}
	Opciones.datos["hud"][perfil_ed] = p
	if nombre == "Zurdo":
		Opciones.datos["joy_lado"] = "derecha"
	_guardar()

func _guardar_diseno() -> void:
	Opciones.datos["disenos"][_op_diseno.selected] = perfil().duplicate(true)
	Opciones.guardar(false)
	hud.mostrar_banner("Diseño %d guardado" % (_op_diseno.selected + 1))

func _cargar_diseno() -> void:
	var d = Opciones.datos["disenos"][_op_diseno.selected]
	if d is Dictionary:
		_empujar()
		Opciones.datos["hud"][perfil_ed] = d.duplicate(true)
		_guardar()

func _pieza_en(pos: Vector2) -> String:
	var ids: Array = hud.piezas.keys()
	ids.reverse()
	for id in ids:
		var p: Control = hud.piezas[id]
		if not p.visible:
			continue
		var local: Vector2 = p.get_global_transform().affine_inverse() * pos
		if Rect2(Vector2.ZERO, p.size).has_point(local):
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
	elif ev is InputEventMouseMotion and _arrastrando:
		var vp: Vector2 = _capa.get_viewport_rect().size
		var v: Dictionary = hud.valores(sel, perfil())
		_escribir(sel, "x", clamp(float(v["x"]) + ev.relative.x / vp.x, -0.2, 1.0))
		_escribir(sel, "y", clamp(float(v["y"]) + ev.relative.y / vp.y, -0.1, 1.0))
		_movido = true
		hud.aplicar_diseno(perfil())
		_capa.queue_redraw()
	if ev is InputEventMouseButton and not ev.pressed and _movido:
		Opciones.guardar(false)

func _dibujar_marcos() -> void:
	_capa.draw_rect(Rect2(Vector2.ZERO, _capa.size), Color(0, 0, 0, 0.25))
	for id in hud.piezas:
		var p: Control = hud.piezas[id]
		if not p.visible:
			continue
		var t: Transform2D = p.get_global_transform()
		var pts := PackedVector2Array([t * Vector2.ZERO, t * Vector2(p.size.x, 0), t * p.size, t * Vector2(0, p.size.y), t * Vector2.ZERO])
		var col := Color(1, 0.85, 0.3) if id == sel else Color(1, 1, 1, 0.45)
		_capa.draw_polyline(pts, col, 3.0 if id == sel else 1.5)

func cerrar() -> void:
	hud.modo_edicion = false
	Opciones.guardar(true)
	hud.aplicar_diseno()
	get_tree().paused = _pausa_previa
	cerrado.emit()
	queue_free()
