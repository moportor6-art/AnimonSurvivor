extends CanvasLayer
## Mapa de Talea (0.11): elegir zona sobre el mapa original del juego (GameMap + MapLocation), ranura de guardado
## y Animon extra del Aniespacio. Modo "partidas": continuar, exportar, importar y borrar ranuras.

signal cerrado

const Kit := preload("res://scripts/ui/ui_kit.gd")
const Meta := preload("res://scripts/meta/meta.gd")
const Guardado := preload("res://scripts/meta/guardado.gd")
const Contratos := preload("res://scripts/meta/contratos.gd")
const ContratosUI := preload("res://scripts/ui/contratos_ui.gd")
const Historia := preload("res://scripts/historia/historia.gd")

var modo := "mapa"
var _sel := "ruta5"
var _ranura := 1
var _info: RichTextLabel
var _mapa_rect: TextureRect
var _caja_sub: HFlowContainer = null
var _pins := {}
var _extras: Array = []
var _caja_box: HFlowContainer
var _lb_estado: Label
var _btn_jugar: Button
var _import_txt: TextEdit
var _estrellas := 0
var _caja_estrellas: HFlowContainer
var _b_pj: Button
var _b_mis: Button
var _b_dz: Button

func abrir(p_modo := "mapa") -> void:
	layer = 25
	modo = p_modo
	_construir()

static func desbloqueado(m: Dictionary) -> bool:
	var d: Dictionary = m.get("desbloqueo", {})
	if d.is_empty():
		return true
	# 1.12: la historia también abre los mapas de su ciudad al llegar a su capítulo (orden de la historia original)
	var hc := int(m.get("historia_cap", 0))
	if hc > 0 and Historia.capitulo() >= hc:
		return true
	return Meta.contador("minutos_" + str(d["mapa"])) >= int(d["minutos"]) or Meta.contador("victoria_" + str(d["mapa"])) > 0

static func requisito(m: Dictionary) -> String:
	var d: Dictionary = m.get("desbloqueo", {})
	if d.is_empty():
		return ""
	var r := "Sobrevive %d minutos en %s" % [int(d["minutos"]), Data.mapa_def(d["mapa"]).get("nombre", "?")]
	if int(m.get("historia_cap", 0)) > 0:
		r += " o llega al capítulo %d de la historia" % int(m["historia_cap"])
	return r

func _construir() -> void:
	for c in get_children():
		c.queue_free()
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.7)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_top = 16
	panel.offset_bottom = -16
	panel.add_theme_stylebox_override("panel", Kit.estilo_panel())
	add_child(panel)
	if modo == "partidas":
		_construir_partidas(panel)
	else:
		_construir_mapa(panel)

# ---------------------------------------------------------------- mapa de Talea
func _construir_mapa(panel: PanelContainer) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	panel.add_child(h)
	# mapa
	var marco := Control.new()
	marco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marco.size_flags_stretch_ratio = 1.7
	marco.clip_contents = true
	h.add_child(marco)
	_mapa_rect = TextureRect.new()
	_mapa_rect.texture = Data.tex("res://assets/ui/mapa/talea.jpg")
	_mapa_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mapa_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mapa_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mapa_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	marco.add_child(_mapa_rect)
	for m in Data.mapas:
		var lug := _lugar(m)
		if _pins.has(lug):
			continue   # 1.5.2: un solo pin por lugar (las ciudades agrupan sus mapas)
		var b := TextureButton.new()
		b.texture_normal = Data.tex("res://assets/ui/mapa/pin_b.png")
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.custom_minimum_size = Vector2(40, 42)
		b.size = Vector2(40, 42)
		b.pressed.connect(_elegir_lugar.bind(lug))
		marco.add_child(b)
		var l := Label.new()
		l.text = lug + (" ★" if _lugar_de_la_historia(lug) else "")
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 5)
		l.position = Vector2(-10, 40)
		b.add_child(l)
		_pins[lug] = b
	marco.resized.connect(_colocar_pins.bind(marco))
	# columna derecha (0.18: desplazable, con ¡A JUGAR! siempre visible abajo)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	h.add_child(col)
	var scd := Kit.scroll()
	scd.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scd)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	scd.add_child(v)
	var t := Kit.label(30)
	t.text = "Mapa de Talea"
	t.add_theme_color_override("font_color", Kit.NARANJA)
	v.add_child(t)
	_caja_sub = HFlowContainer.new()
	v.add_child(_caja_sub)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.fit_content = true
	_info.add_theme_font_size_override("normal_font_size", 17)
	_info.add_theme_font_size_override("bold_font_size", 24)
	v.add_child(_info)
	# nivel de dificultad del mapa (se desbloquea al ganar en el anterior)
	_caja_estrellas = HFlowContainer.new()
	v.add_child(_caja_estrellas)
	# 0.16: personaje, misiones de la zona y desafío
	var hc := HBoxContainer.new()
	v.add_child(hc)
	_b_pj = Kit.boton(hc, "", _abrir_contratos.bind("personajes"), 44)
	_b_mis = Kit.boton(hc, "", _abrir_contratos.bind("misiones"), 44)
	_b_dz = Kit.boton(hc, "", _abrir_contratos.bind("desafios"), 44)
	for b in [_b_pj, _b_mis, _b_dz]:
		b.add_theme_font_size_override("font_size", 15)
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# ranura
	var hr := HBoxContainer.new()
	v.add_child(hr)
	var lr := Kit.label(16)
	lr.text = "Ranura:"
	hr.add_child(lr)
	for n in range(1, Config.i("guardado", "ranuras") + 1):
		var b := Kit.boton(hr, str(n) + ("*" if Guardado.existe(n) else ""), _elegir_ranura.bind(n), 40)
		b.toggle_mode = true
		b.button_pressed = n == _ranura
		b.name = "ranura_%d" % n
	_lb_estado = Kit.label(14)
	_lb_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_lb_estado)
	# Aniespacio
	var la := Kit.label(18)
	la.text = "Aniespacio (Animon extra, máx. %d)" % Config.i("aniespacio", "extras_inicio")
	la.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0))
	v.add_child(la)
	_caja_box = HFlowContainer.new()
	v.add_child(_caja_box)
	_llenar_caja()
	var hb := HBoxContainer.new()
	col.add_child(hb)
	_btn_jugar = Kit.boton(hb, "¡A JUGAR!", _jugar, 58)
	Historia.ajustar_capitulo()
	var bh := Kit.boton(hb, "Historia: Cap. %d %s (%s)" % [Historia.capitulo(), Historia.nombre_capitulo(), Historia.progreso_texto()], _historia, 58)
	bh.name = "BotonHistoriaMapa"
	bh.add_theme_font_size_override("font_size", 15)
	Kit.boton(hb, "Volver", cerrar, 58)
	_elegir(_sel if Data.mapa_def(_sel).size() > 0 else "campo")
	_elegir_ranura(_ranura)

func _colocar_pins(marco: Control) -> void:
	var ts: Vector2 = _mapa_rect.texture.get_size()
	var esc: float = min(marco.size.x / ts.x, marco.size.y / ts.y)
	var dib := ts * esc
	var org := (marco.size - dib) * 0.5
	var sel_lug := _lugar(Data.mapa_def(_sel)) if Data.mapa_def(_sel).size() > 0 else ""
	for lug in _pins:
		var primero := {}
		var hay := false
		for m in Data.mapas:
			if _lugar(m) == lug:
				if primero.is_empty():
					primero = m
				if desbloqueado(m):
					hay = true
		var b: TextureButton = _pins[lug]
		b.position = org + Vector2(float(primero["pin"][0]), float(primero["pin"][1])) * dib - Vector2(20, 40)
		b.modulate = Color(1, 0.55, 0.15) if lug == sel_lug else (Color.WHITE if hay else Color(0.4, 0.4, 0.45))

## Lugar al que pertenece un mapa (las ciudades agrupan varios mapas; el resto es su propio lugar)
## 1.12: el lugar donde transcurre el capítulo actual de la historia (se marca con ★ en el mapa)
func _lugar_de_la_historia(lug: String) -> bool:
	for m in Data.mapas:
		if _lugar(m) == lug and int(m.get("historia_cap", 0)) == Historia.capitulo():
			return true
	return false

## 1.12: entrar al modo historia desde el mapa de Talea (continúa donde se quedó; si el capítulo está completo, lo reinicia)
func _historia() -> void:
	Audio.sfx("titulo_jugar")
	if Historia.capitulo_completo():
		Historia.reiniciar()
	Historia.combate = {}
	Historia.resultado = ""
	Historia.modo_nivel = ""
	get_tree().change_scene_to_file("res://scenes/historia.tscn")

## 1.13: al entrar a un nivel cuya escena de la historia está pendiente, se ofrece verla (o saltarla y jugar la partida)
func _ofrecer_historia() -> void:
	var velo := ColorRect.new()
	velo.name = "OfertaHistoria"
	velo.color = Color(0, 0, 0, 0.75)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var cen := CenterContainer.new()
	cen.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.add_child(cen)
	var pn := PanelContainer.new()
	pn.add_theme_stylebox_override("panel", Kit.estilo_panel())
	cen.add_child(pn)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(520, 0)
	pn.add_child(v)
	var t := Kit.label(24)
	t.text = "Historia · Cap. %d %s" % [Historia.capitulo(), Historia.nombre_capitulo()]
	t.add_theme_color_override("font_color", Kit.NARANJA)
	v.add_child(t)
	var d := Kit.label(17)
	d.text = "Aquí continúa la historia (%s). Puedes verla, saltarla escena a escena, o ir directo a la partida." % Historia.progreso_texto()
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var b1 := Kit.boton(v, "Ver la historia de este nivel", _jugar_historia_nivel, 52)
	b1.name = "VerHistoria"
	var b2 := Kit.boton(v, "Saltar a la partida", _jugar_libre, 46)
	b2.name = "SaltarHistoria"
	Kit.boton(v, "Cancelar", func(): velo.queue_free(), 40)

func _jugar_historia_nivel() -> void:
	Audio.sfx("titulo_jugar")
	Historia.combate = {}
	Historia.resultado = ""
	Historia.modo_nivel = _sel
	get_tree().change_scene_to_file("res://scenes/historia.tscn")

func _lugar(m: Dictionary) -> String:
	return str(m.get("lugar", m.get("nombre", m.get("id", ""))))

func _elegir_lugar(lug: String) -> void:
	for m in Data.mapas:
		if _lugar(m) == lug:
			if _lugar(Data.mapa_def(_sel)) == lug:
				return   # ya estás en ese lugar
			_elegir(m["id"])
			return

## Botones con los mapas del lugar elegido (Magnolia: plaza, barrios, estadio...)
func _llenar_sub() -> void:
	if _caja_sub == null:
		return
	for c in _caja_sub.get_children():
		c.queue_free()
	var lug := _lugar(Data.mapa_def(_sel))
	var hijos := []
	for m in Data.mapas:
		if _lugar(m) == lug:
			hijos.append(m)
	_caja_sub.visible = hijos.size() > 1
	for m in hijos:
		var b := Kit.boton(_caja_sub, str(m.get("sub", m["nombre"])), _elegir.bind(m["id"]), 36)
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		b.add_theme_font_size_override("font_size", 14)
		b.toggle_mode = true
		b.button_pressed = m["id"] == _sel
		b.disabled = not desbloqueado(m) and m["id"] != _sel

func _elegir(id: String) -> void:
	if _sel != id:
		Audio.sfx("mapa_pin")
	_sel = id
	var m: Dictionary = Data.mapa_def(id)
	var dif: int = int(m.get("dificultad", 1))
	var nd: Array = Data.mapas_extra.get("dificultades", [])
	var t := "[b]%s[/b]\n[i]%s[/i]\n" % [m["nombre"], m.get("sub", "")]
	t += "Dificultad: [color=#ffb347]%s[/color] %s\n\n" % ["★".repeat(dif) + "☆".repeat(max(0, 3 - dif)), nd[dif] if dif < nd.size() else ""]
	var esp: Array = m.get("especies", [])
	if not esp.is_empty():
		var nombres := []
		for e in esp:
			if Data.animon.has(e):
				nombres.append(Data.animon[e]["nombre"] if Meta.registrado(e) else "???")
		t += "Animon de la zona: %s\n" % ", ".join(nombres)
	else:
		t += "Todas las especies, sin paredes.\n"
	var cl := []
	for c in m.get("climas", []):
		cl.append("[img=20]res://assets/ui/mapa/clima_%s.png[/img]" % c)
	t += "Climas: %s\n" % " ".join(cl)
	var mins := Meta.contador("minutos_" + id)
	if mins > 0:
		t += "Récord: %d min%s\n" % [mins, " · [color=#9fe39f]superado[/color]" if Meta.contador("victoria_" + id) > 0 else ""]
	if int(m.get("historia_cap", 0)) > 0:
		t += "Historia: capítulo %d (%s)%s\n" % [int(m["historia_cap"]), Historia.nombre_capitulo(int(m["historia_cap"])), " · [color=#9fe39f]capítulo actual[/color]" if int(m["historia_cap"]) == Historia.capitulo() else ""]
	if not desbloqueado(m):
		t += "\n[color=#ff8a5c]Bloqueado:[/color] " + requisito(m)
	_info.text = t
	_estrellas = estrellas_max(m)
	_llenar_sub()
	_llenar_estrellas(m)
	_textos_contratos()
	if _btn_jugar:
		_btn_jugar.disabled = not desbloqueado(m)
	if _mapa_rect:
		_colocar_pins(_mapa_rect.get_parent())

func _textos_contratos() -> void:
	if _b_pj == null:
		return
	_b_pj.text = "Personaje: %s" % Contratos.pj(Contratos.personaje)["nombre"]
	_b_mis.text = "Misiones %d/%d" % [Contratos.completadas(_sel), Contratos.misiones(_sel).size()]
	var dz := Contratos.dz(Contratos.desafio)
	_b_dz.text = "Desafío: %s" % (dz["nombre"] if not dz.is_empty() else "ninguno")

func _abrir_contratos(modo_c: String) -> void:
	var c = ContratosUI.new()
	add_child(c)
	c.abrir(modo_c, _sel)
	c.cerrado.connect(_textos_contratos)

static func estrellas_max(m: Dictionary) -> int:
	return max(int(m.get("dificultad", 1)), Meta.contador("estrellas_" + str(m["id"])))

func _llenar_estrellas(m: Dictionary) -> void:
	if _caja_estrellas == null:
		return
	for c in _caja_estrellas.get_children():
		c.queue_free()
	var base := int(m.get("dificultad", 1))
	var mx := estrellas_max(m)
	_estrellas = clampi(_estrellas if _estrellas >= base else mx, base, mx)
	var l := Kit.label(16)
	l.text = "Nivel:"
	_caja_estrellas.add_child(l)
	var nd: Array = Data.mapas_extra.get("dificultades", [])
	for n in range(base, Config.i("progreso_mapa", "niveles_max") + 1):
		var b := Button.new()
		b.text = "★".repeat(n)
		b.tooltip_text = nd[n] if n < nd.size() else ""
		b.toggle_mode = true
		b.button_pressed = n == _estrellas
		b.disabled = n > mx
		b.custom_minimum_size = Vector2(54 + 12 * n, 40)
		Kit.estilo_boton(b)
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(func(): _estrellas = n; _llenar_estrellas(m))
		_caja_estrellas.add_child(b)
	var pista := Kit.label(13)
	pista.text = "Gana para desbloquear el siguiente nivel" if mx < Config.i("progreso_mapa", "niveles_max") else ""
	_caja_estrellas.add_child(pista)

func _elegir_ranura(n: int) -> void:
	_ranura = n
	if _lb_estado == null:
		return
	for k in range(1, Config.i("guardado", "ranuras") + 1):
		var b = find_child("ranura_%d" % k, true, false)
		if b:
			b.button_pressed = k == n
	_lb_estado.text = Guardado.resumen(n) + ("\n(empezar aquí sobrescribe la partida guardada)" if Guardado.existe(n) else "")

func _llenar_caja() -> void:
	for c in _caja_box.get_children():
		c.queue_free()
	var caja: Array = Guardado.caja()
	if caja.is_empty():
		var l := Kit.label(14)
		l.text = "Vacío: el equipo con el que termines una partida se guarda aquí."
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(300, 0)
		_caja_box.add_child(l)
		return
	for i in caja.size():
		var e: Dictionary = caja[i]
		if not Data.animon.has(e["id"]):
			continue
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = _extras.has(i)
		b.icon = Data.icono(e["id"])
		b.expand_icon = true
		b.custom_minimum_size = Vector2(64, 64)
		b.text = "%d" % min(int(e["nivel"]), Config.i("aniespacio", "nivel_extra"))
		b.tooltip_text = "%s Nv %d" % [Data.animon[e["id"]]["nombre"], int(e["nivel"])]
		Kit.estilo_boton(b)
		b.add_theme_font_size_override("font_size", 13)
		b.toggled.connect(_extra.bind(i))
		_caja_box.add_child(b)

func _extra(on: bool, i: int) -> void:
	if on and not _extras.has(i):
		_extras.append(i)
		while _extras.size() > Config.i("aniespacio", "extras_inicio"):
			_extras.pop_front()
	elif not on:
		_extras.erase(i)
	for k in _caja_box.get_child_count():
		var b = _caja_box.get_child(k)
		if b is Button:
			b.set_pressed_no_signal(_extras.has(k))

func _jugar() -> void:
	if not desbloqueado(Data.mapa_def(_sel)):
		return
	if Historia.pendiente_en(_sel) and get_node_or_null("OfertaHistoria") == null:
		_ofrecer_historia()
		return
	_jugar_libre()

func _jugar_libre() -> void:
	Audio.sfx("titulo_jugar")
	Data.estrellas = _estrellas
	Data.mapa_id = _sel
	Guardado.ranura_activa = _ranura
	Guardado.extras_elegidos = _extras.duplicate()
	Guardado.cargar_al_iniciar = {}
	get_tree().change_scene_to_file("res://scenes/game.tscn")

# ---------------------------------------------------------------- partidas guardadas
func _construir_partidas(panel: PanelContainer) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var t := Kit.label(30)
	t.text = "Partidas guardadas"
	t.add_theme_color_override("font_color", Kit.NARANJA)
	v.add_child(t)
	for n in range(1, Config.i("guardado", "ranuras") + 1):
		var h := HBoxContainer.new()
		v.add_child(h)
		var ic := TextureRect.new()
		ic.texture = Data.tex("res://assets/ui/mapa/guardar_b.png")
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(36, 36)
		h.add_child(ic)
		var l := Kit.label(17)
		l.text = Guardado.resumen(n)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size = Vector2(460, 0)
		h.add_child(l)
		var hay := Guardado.existe(n)
		for par in [["Continuar", _continuar.bind(n)], ["Exportar", _exportar.bind(n)], ["Importar", _importar.bind(n)], ["Borrar", _borrar.bind(n)]]:
			var b := Button.new()
			b.text = par[0]
			b.custom_minimum_size = Vector2(120, 46)
			Kit.estilo_boton(b)
			b.add_theme_font_size_override("font_size", 16)
			b.pressed.connect(par[1])
			b.disabled = not hay and par[0] != "Importar"
			h.add_child(b)
	var li := Kit.label(15)
	li.text = "Exportar copia el código de la partida al portapapeles (y lo guarda en partidas/exportadas). Para importar, pega el código aquí y pulsa Importar en una ranura:"
	li.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(li)
	_import_txt = TextEdit.new()
	_import_txt.custom_minimum_size = Vector2(0, 90)
	_import_txt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_import_txt.placeholder_text = "ANIMON1:..."
	v.add_child(_import_txt)
	_lb_estado = Kit.label(16)
	v.add_child(_lb_estado)
	Kit.boton(v, "Volver", cerrar, 50)

func _continuar(n: int) -> void:
	var d := Guardado.leer(n)
	if d.is_empty():
		_lb_estado.text = "No se pudo leer la ranura %d" % n
		return
	Data.mapa_id = d.get("mapa", "campo")
	Data.starter = d.get("starter", Data.starter)
	Data.estrellas = int(d.get("estrellas", 0))
	Contratos.actual()
	Contratos.personaje = str(d.get("personaje", "trey"))
	Contratos.desafio = str(d.get("desafio", ""))
	Guardado.ranura_activa = n
	Guardado.cargar_al_iniciar = d
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _exportar(n: int) -> void:
	var txt := Guardado.exportar(n)
	_import_txt.text = txt
	_lb_estado.text = "Ranura %d exportada y copiada al portapapeles." % n if txt != "" else "Nada que exportar."

func _importar(n: int) -> void:
	var txt := _import_txt.text
	if txt.strip_edges() == "":
		txt = DisplayServer.clipboard_get()
	if Guardado.importar(n, txt):
		_construir()
		_lb_estado.text = "Partida importada en la ranura %d." % n
	else:
		_lb_estado.text = "Código no válido."

func _borrar(n: int) -> void:
	Guardado.borrar(n)
	_construir()
	_lb_estado.text = "Ranura %d borrada." % n

func cerrar() -> void:
	cerrado.emit()
	queue_free()
