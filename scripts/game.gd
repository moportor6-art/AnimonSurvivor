extends Node2D
## Partida: Trey + equipo de Animon contra oleadas de Animon salvajes.

const Jugador := preload("res://scripts/player.gd")
const Miembro := preload("res://scripts/miembro.gd")
const Enemigo := preload("res://scripts/enemigo.gd")
const Proyectil := preload("res://scripts/proyectil.gd")
const Efecto := preload("res://scripts/efecto.gd")
const Pickup := preload("res://scripts/pickup.gd")
const Joystick := preload("res://scripts/joystick.gd")

const DURACION := 900.0          # 15 minutos
const TIEMPOS_JEFE := [300.0, 600.0, 900.0]
const CELDA := 48.0
const RANGO_ATAQUE := 300.0
const MAX_ENEMIGOS := 320

var jugador
var camara: Camera2D
var suelo: Sprite2D
var mundo: Node2D
var equipo: Array = []
var enemigos: Array = []
var proyectiles: Array = []
var pickups: Array = []
var grid := {}

var tiempo := 0.0
var derrotados := 0
var capturas := 0
var nivel := 1
var xp := 0.0
var xp_sig := 5.0
var mods := {"dano": 1.0, "cd": 1.0, "multi": 0, "area": 1.0, "iman": 70.0, "perfora": 0, "vel_proy": 1.0}
var mods_nivel := {}
var _cola_niveles := 0
var _jefes_hechos := 0
var _jefe_final: Node2D = null
var _horda_t := 75.0
var _fin := false
var _pool: Array = []
var _textos := 0
var ms_logica := 0.0
var _ultima_bilia := 0.0

# UI
var ui: CanvasLayer
var joy
var lb_tiempo: Label
var lb_nivel: Label
var lb_kills: Label
var bar_xp: ProgressBar
var bar_pv: ProgressBar
var caja_equipo: HBoxContainer
var banner: Label
var _banner_t := 0.0
var panel_modal: PanelContainer
var _captura_pendiente := {}

func _ready() -> void:
	randomize()
	mundo = Node2D.new()
	mundo.y_sort_enabled = true
	add_child(mundo)
	suelo = Sprite2D.new()
	suelo.texture = Data.tex("res://assets/ground/grass.png")
	suelo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	suelo.region_enabled = true
	suelo.region_rect = Rect2(0, 0, 4096, 4096)
	suelo.z_index = -1
	mundo.add_child(suelo)

	jugador = Jugador.new()
	mundo.add_child(jugador)
	jugador.murio.connect(_derrota)
	camara = Camera2D.new()
	camara.zoom = Vector2(1.8, 1.8)
	camara.position_smoothing_enabled = true
	camara.position_smoothing_speed = 8.0
	jugador.add_child(camara)

	for a in Data.lista:
		_pool.append(a["id"])
	_pool.sort_custom(func(x, y): return Data.poder_total(x) < Data.poder_total(y))

	_crear_ui()
	_agregar_miembro(Data.starter, 5)
	_mostrar_banner("¡Sobrevive 15 minutos con %s!" % Data.animon[Data.starter]["nombre"])

# ---------------------------------------------------------------- bucle
func _process(delta: float) -> void:
	if _fin:
		return
	var _t0 := Time.get_ticks_usec()
	tiempo += delta
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A): v.x -= 1
	if Input.is_key_pressed(KEY_D): v.x += 1
	if Input.is_key_pressed(KEY_W): v.y -= 1
	if Input.is_key_pressed(KEY_S): v.y += 1
	var jv: Vector2 = joy.vector()
	if jv.length() > 0.05:
		v = jv
	jugador.dir_input = v.limit_length(1.0)

	var c := camara.get_screen_center_position()
	suelo.position = (c / 256.0).floor() * 256.0

	_actualizar_equipo(delta)
	_actualizar_enemigos(delta)
	_actualizar_proyectiles()
	_actualizar_pickups(delta)
	_generar(delta)
	_actualizar_hud(delta)
	ms_logica = (Time.get_ticks_usec() - _t0) / 1000.0

func _actualizar_equipo(delta: float) -> void:
	for i in equipo.size():
		var m = equipo[i]
		m.mover_hacia(jugador.punto_trail(26.0 * (i + 1)), delta)
		for k in m.skills.size():
			m.cds[k] -= delta
			if m.cds[k] <= 0.0:
				var obj = _enemigo_cercano(m.global_position, RANGO_ATAQUE)
				if obj == null:
					m.cds[k] = 0.15
					continue
				_disparar(m, m.skills[k], obj)
				m.cds[k] = m.cooldown(m.skills[k], mods["cd"])

func _disparar(m, s: Dictionary, obj) -> void:
	var base_dir: Vector2 = (obj.global_position + Vector2(0, -10) - m.global_position).normalized()
	var n := 1 + int(mods["multi"])
	var area := 0.0
	if int(s.get("aoe", 0)) > 0:
		area = 52.0 * mods["area"]
	for i in n:
		var ang := (i - (n - 1) / 2.0) * 0.22
		var p = Proyectil.new()
		p.position = m.global_position + Vector2(0, -12)
		p.vel = base_dir.rotated(ang) * 360.0 * mods["vel_proy"]
		p.tipo = int(s["tipo"])
		p.color = Data.TIPO_COLOR[p.tipo]
		p.dano = m.dano(s, mods["dano"])
		p.perfora = 0 if area > 0.0 else int(mods["perfora"])
		p.area = area
		p.radio = 6.0 if area == 0.0 else 8.5
		p.autor = m.id
		mundo.add_child(p)
		proyectiles.append(p)

func _actualizar_enemigos(delta: float) -> void:
	grid.clear()
	var pj: Vector2 = jugador.global_position
	for e in enemigos:
		e.paso(pj, delta)
		var cel := Vector2i(floor(e.global_position.x / CELDA), floor(e.global_position.y / CELDA))
		e.celda = cel
		if not grid.has(cel):
			grid[cel] = []
		grid[cel].append(e)
		var d: float = e.global_position.distance_to(pj)
		if d < e.radio + 10.0:
			jugador.recibir_dano(e.dano_contacto)
		elif d > 1300.0 and not e.jefe:
			e.global_position = _punto_aparicion()
	# separación simple dentro de cada celda
	for cel in grid:
		var l: Array = grid[cel]
		if l.size() < 2:
			continue
		for i in range(l.size()):
			var a = l[i]
			for j in range(i + 1, min(l.size(), i + 6)):
				var b = l[j]
				var dv: Vector2 = a.global_position - b.global_position
				var dist := dv.length()
				var minimo: float = (a.radio + b.radio) * 0.8
				if dist < minimo and dist > 0.01:
					var empuje := dv / dist * (minimo - dist) * 0.5
					a.global_position += empuje
					b.global_position -= empuje

func _enemigo_cercano(pos: Vector2, rango: float):
	var mejor = null
	var md := rango * rango
	for e in enemigos:
		var d: float = pos.distance_squared_to(e.global_position)
		if d < md:
			md = d
			mejor = e
	return mejor

func _cerca(pos: Vector2, r: float) -> Array:
	var res := []
	var c0 := Vector2i(floor((pos.x - r) / CELDA), floor((pos.y - r) / CELDA))
	var c1 := Vector2i(floor((pos.x + r) / CELDA), floor((pos.y + r) / CELDA))
	for x in range(c0.x, c1.x + 1):
		for y in range(c0.y, c1.y + 1):
			var k := Vector2i(x, y)
			if grid.has(k):
				for e in grid[k]:
					if e.global_position.distance_to(pos) <= r + e.radio:
						res.append(e)
	return res

func _actualizar_proyectiles() -> void:
	var vivos := []
	for p in proyectiles:
		if p.vida <= 0.0:
			p.queue_free()
			continue
		var muerto := false
		for e in _cerca(p.global_position + Vector2(0, 10), p.radio):
			if not is_instance_valid(e) or p.golpeados.has(e):
				continue
			if p.area > 0.0:
				_explosion(p)
				muerto = true
				break
			_golpear(e, p.dano, p.tipo, p.vel.normalized())
			p.golpeados[e] = true
			if p.perfora <= 0:
				muerto = true
				break
			p.perfora -= 1
		if muerto:
			p.queue_free()
		else:
			vivos.append(p)
	proyectiles = vivos

func _explosion(p) -> void:
	var fx = Efecto.new()
	fx.tipo = "onda"
	fx.color = p.color
	fx.radio = p.area
	fx.position = p.global_position
	mundo.add_child(fx)
	for e in _cerca(p.global_position + Vector2(0, 10), p.area):
		if is_instance_valid(e):
			_golpear(e, p.dano * 0.85, p.tipo, (e.global_position - p.global_position).normalized())

func _golpear(e, d: float, tipo: int, dir: Vector2) -> void:
	if e.pv <= 0.0:
		return
	var mt: float = Data.mult_tipo(tipo, e.id)
	var total := d * mt * randf_range(0.9, 1.1)
	var muere: bool = e.herir(total, dir)
	if _textos < 60:
		var col := Color.WHITE
		if mt > 1.0:
			col = Color(1, 0.75, 0.2)
		elif mt < 1.0:
			col = Color(0.6, 0.6, 0.65)
		_texto(e.global_position + Vector2(randf_range(-6, 6), -24 * e.scale.y), str(int(total)), col)
	if muere:
		_morir(e)

func _texto(pos: Vector2, t: String, col: Color, dur := 0.55) -> void:
	var fx = Efecto.new()
	fx.tipo = "texto"
	fx.texto = t
	fx.color = col
	fx.dur = dur
	fx.position = pos
	_textos += 1
	fx.tree_exited.connect(func(): _textos -= 1)
	mundo.add_child(fx)

func _morir(e) -> void:
	enemigos.erase(e)
	derrotados += 1
	var pos: Vector2 = e.global_position
	if e.jefe:
		_soltar("bilia", pos + Vector2(-20, 0), 0, e.id, e.nivel)
		_soltar("cura", pos + Vector2(20, 0), 40)
		for i in 12:
			_soltar("xp", pos + Vector2(randf_range(-40, 40), randf_range(-40, 40)), 6.0 + e.nivel * 0.5)
		_mostrar_banner("¡Derrotaste al jefe %s!" % Data.animon[e.id]["nombre"])
		if e == _jefe_final:
			e.queue_free()
			_victoria()
			return
	else:
		_soltar("xp", pos, 1.0 + e.nivel * 0.1)
		if randf() < 0.008:
			_soltar("cura", pos + Vector2(8, 0), 25)
		var prob := float(Data.animon[e.id]["captura"]) / 255.0 * 0.045
		# compasión: cuanto más tiempo sin Bilia, más probable
		if equipo.size() < Data.MAX_EQUIPO:
			prob *= 1.0 + (tiempo - _ultima_bilia) / 25.0
		if not _linea_en_equipo(e.id) and _contar_bilias() < 3 and randf() < prob:
			_soltar("bilia", pos + Vector2(0, -6), 0, e.id, e.nivel)
			_ultima_bilia = tiempo
	e.queue_free()

func _contar_bilias() -> int:
	var n := 0
	for p in pickups:
		if p.tipo == "bilia":
			n += 1
	return n

func _soltar(tipo: String, pos: Vector2, valor: float, especie := "", nv := 1) -> void:
	if tipo == "xp" and pickups.size() > 180:
		# demasiadas gemas: sumar el valor a una existente
		var p0 = null
		var md := INF
		for q in pickups:
			if q.tipo == "xp":
				var dq: float = q.global_position.distance_squared_to(pos)
				if dq < md:
					md = dq
					p0 = q
		if p0 != null:
			p0.valor += valor
			return
	var p = Pickup.new()
	p.tipo = tipo
	p.valor = valor
	p.especie = especie
	p.nivel = nv
	p.position = pos
	mundo.add_child(p)
	pickups.append(p)

func _actualizar_pickups(delta: float) -> void:
	var pj: Vector2 = jugador.global_position + Vector2(0, -16)
	var quedan := []
	for p in pickups:
		if panel_modal != null:
			quedan.append(p)
			continue
		var d: float = p.global_position.distance_to(pj)
		if d < mods["iman"] * (2.0 if p.tipo == "bilia" else 1.0) or p.atraido:
			p.atraido = true
			p.global_position = p.global_position.move_toward(pj, 420.0 * delta)
		if d < 14.0:
			_recoger(p)
			p.queue_free()
		else:
			quedan.append(p)
	pickups = quedan

func _recoger(p) -> void:
	match p.tipo:
		"xp":
			_ganar_xp(p.valor)
		"cura":
			jugador.pv = min(jugador.pv_max, jugador.pv + p.valor)
			_texto(jugador.global_position + Vector2(0, -70), "+%d PV" % int(p.valor), Color(0.4, 1, 0.5), 0.9)
		"bilia":
			_capturar(p.especie, p.nivel)

# ---------------------------------------------------------------- progresión
func _ganar_xp(v: float) -> void:
	xp += v
	while xp >= xp_sig:
		xp -= xp_sig
		nivel += 1
		xp_sig = 5.0 + nivel * 5.0 + pow(nivel, 1.6)
		_cola_niveles += 1
		for m in equipo:
			_subir_miembro(m, 1)
	if _cola_niveles > 0 and panel_modal == null:
		_abrir_subida()

func _subir_miembro(m, n: int) -> void:
	var antes := []
	for s in m.skills:
		antes.append(s["nombre"])
	m.nivel += n
	for e in Data.animon[m.id]["evoluciona"]:
		if m.nivel >= int(e["nivel"]):
			var viejo: String = Data.animon[m.id]["nombre"]
			m.setup(e["a"], m.nivel)
			m.destello()
			_mostrar_banner("¡%s evolucionó a %s!" % [viejo, Data.animon[m.id]["nombre"]])
			break
	m.refrescar_skills()
	for s in m.skills:
		if not antes.has(s["nombre"]):
			_texto(m.global_position + Vector2(0, -50), s["nombre"] + "!", Data.TIPO_COLOR[int(s["tipo"])], 1.2)
	_refrescar_equipo_ui()

func _linea_en_equipo(id: String) -> bool:
	var l := Data.linea(id)
	for m in equipo:
		if Data.linea(m.id) == l:
			return true
	return false

func _agregar_miembro(id: String, nv: int) -> void:
	var m = Miembro.new()
	m.position = jugador.global_position + Vector2(randf_range(-20, 20), 20)
	mundo.add_child(m)
	m.setup(id, nv)
	m.cds = [randf() * 0.5, 0.6 + randf() * 0.6]
	equipo.append(m)
	m.destello()
	_refrescar_equipo_ui()

func _capturar(id: String, nv: int) -> void:
	var prom := 0
	for m in equipo:
		prom += m.nivel
	prom = int(prom / max(1, equipo.size()))
	nv = max(nv, prom - 2)
	if _linea_en_equipo(id):
		_ganar_xp(10.0 + nv)
		return
	capturas += 1
	if equipo.size() < Data.MAX_EQUIPO:
		_agregar_miembro(id, nv)
		_mostrar_banner("¡Capturaste a %s! (Nv %d)" % [Data.animon[id]["nombre"], nv])
	else:
		_captura_pendiente = {"id": id, "nivel": nv}
		_abrir_captura()

# ---------------------------------------------------------------- aparición
func _punto_aparicion() -> Vector2:
	var vp := get_viewport_rect().size / camara.zoom
	var r := vp.length() * 0.5 + 40.0
	return jugador.global_position + Vector2.RIGHT.rotated(randf() * TAU) * r

func _nivel_enemigo() -> int:
	return 1 + int(tiempo / 60.0 * 3.2) + randi() % 2

func _generar(_delta: float) -> void:
	var minuto := tiempo / 60.0
	var objetivo := int(min(18.0 + minuto * 22.0, MAX_ENEMIGOS))
	var disponibles: int = clamp(6 + int(minuto * 3.2), 6, _pool.size())
	var n := 0
	while enemigos.size() < objetivo and n < 6:
		var id: String = _pool[randi() % disponibles]
		_crear_enemigo(id, _nivel_enemigo(), _punto_aparicion())
		n += 1
	_horda_t -= _delta
	if _horda_t <= 0.0:
		_horda_t = 60.0
		var id: String = _pool[randi() % disponibles]
		_mostrar_banner("¡Horda de %s!" % Data.animon[id]["nombre"])
		var ang := randf() * TAU
		for i in 22:
			var pos: Vector2 = jugador.global_position + Vector2.RIGHT.rotated(ang + randf_range(-0.5, 0.5)) * randf_range(380, 460)
			_crear_enemigo(id, _nivel_enemigo(), pos)
	if _jefes_hechos < TIEMPOS_JEFE.size() and tiempo >= TIEMPOS_JEFE[_jefes_hechos]:
		_jefes_hechos += 1
		var fuertes := _pool.slice(_pool.size() - 10, _pool.size())
		var id: String = fuertes[randi() % fuertes.size()]
		var jefe = _crear_enemigo(id, _nivel_enemigo() + 6, _punto_aparicion(), true)
		_mostrar_banner("¡Jefe: %s salvaje!" % Data.animon[id]["nombre"])
		if _jefes_hechos == TIEMPOS_JEFE.size():
			_jefe_final = jefe

func _crear_enemigo(id: String, nv: int, pos: Vector2, jefe := false):
	var e = Enemigo.new()
	e.position = pos
	mundo.add_child(e)
	e.setup(id, nv, jefe)
	enemigos.append(e)
	return e

# ---------------------------------------------------------------- UI
func _crear_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 10
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	joy = Joystick.new()
	ui.add_child(joy)

	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	for k in ["margin_left", "margin_right", "margin_top"]:
		top.add_theme_constant_override(k, 12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(top)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(vb)
	bar_xp = ProgressBar.new()
	bar_xp.show_percentage = false
	bar_xp.custom_minimum_size = Vector2(0, 14)
	bar_xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_estilo_barra(bar_xp, Color(0.35, 0.75, 1.0))
	vb.add_child(bar_xp)
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(fila)
	lb_nivel = _label(22)
	fila.add_child(lb_nivel)
	bar_pv = ProgressBar.new()
	bar_pv.show_percentage = false
	bar_pv.custom_minimum_size = Vector2(200, 16)
	bar_pv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_estilo_barra(bar_pv, Color(0.95, 0.3, 0.35))
	fila.add_child(bar_pv)
	lb_tiempo = _label(30)
	lb_tiempo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_tiempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fila.add_child(lb_tiempo)
	lb_kills = _label(20)
	fila.add_child(lb_kills)
	var pausa := Button.new()
	pausa.text = " II "
	pausa.custom_minimum_size = Vector2(56, 44)
	pausa.add_theme_font_size_override("font_size", 22)
	pausa.pressed.connect(_abrir_pausa)
	fila.add_child(pausa)
	banner = _label(28)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.position.y = 96
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.add_theme_color_override("font_color", Color(1, 0.92, 0.5))
	ui.add_child(banner)

	caja_equipo = HBoxContainer.new()
	caja_equipo.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	caja_equipo.position = Vector2(12, -84)
	caja_equipo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	caja_equipo.add_theme_constant_override("separation", 6)
	caja_equipo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(caja_equipo)

func _label(sz: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _estilo_barra(b: ProgressBar, col: Color) -> void:
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0, 0, 0, 0.6)
	fondo.set_corner_radius_all(4)
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = col
	lleno.set_corner_radius_all(4)
	b.add_theme_stylebox_override("background", fondo)
	b.add_theme_stylebox_override("fill", lleno)

func _refrescar_equipo_ui() -> void:
	if caja_equipo == null:
		return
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
		var l := _label(15)
		l.text = "Nv %d" % m.nivel
		l.size_flags_vertical = Control.SIZE_SHRINK_END
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		p.add_child(l)
		caja_equipo.add_child(p)

func _actualizar_hud(delta: float) -> void:
	var t := int(tiempo)
	lb_tiempo.text = "%02d:%02d" % [t / 60, t % 60]
	lb_nivel.text = "Nv %d  " % nivel
	lb_kills.text = "Derrotados: %d   " % derrotados
	bar_xp.max_value = xp_sig
	bar_xp.value = xp
	bar_pv.max_value = jugador.pv_max
	bar_pv.value = jugador.pv
	if _banner_t > 0.0:
		_banner_t -= delta
		banner.modulate.a = clamp(_banner_t, 0.0, 1.0)

func _mostrar_banner(t: String) -> void:
	banner.text = t
	banner.modulate.a = 1.0
	_banner_t = 3.0

func _modal(titulo: String) -> VBoxContainer:
	get_tree().paused = true
	joy.activo = false
	panel_modal = PanelContainer.new()
	panel_modal.set_anchors_preset(Control.PRESET_CENTER)
	panel_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel_modal.custom_minimum_size = Vector2(560, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.15, 0.95)
	sb.border_color = Color(1, 0.85, 0.4)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(18)
	panel_modal.add_theme_stylebox_override("panel", sb)
	ui.add_child(panel_modal)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel_modal.add_child(v)
	var l := _label(32)
	l.text = titulo
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", Color(1, 0.9, 0.45))
	v.add_child(l)
	return v

func _boton(v: Container, texto: String, f: Callable, alto := 64) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, alto)
	b.add_theme_font_size_override("font_size", 20)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(f)
	v.add_child(b)
	return b

func _cerrar_modal() -> void:
	if panel_modal:
		panel_modal.queue_free()
		panel_modal = null
	get_tree().paused = false
	if _cola_niveles > 0:
		_abrir_subida()

# ---- subida de nivel
const MEJORAS := {
	"dano": {"t": "Furia", "d": "+15% de daño a todo el equipo", "max": 8},
	"cd": {"t": "Ritmo de combate", "d": "Las skills se recargan 10% más rápido", "max": 6},
	"multi": {"t": "Ráfaga", "d": "+1 proyectil por skill", "max": 3},
	"area": {"t": "Expansión", "d": "+25% de área en skills de área", "max": 5},
	"iman": {"t": "Atracción de Lumen", "d": "+40% de radio para recoger", "max": 4},
	"perfora": {"t": "Perforación", "d": "Los proyectiles atraviesan +1 enemigo", "max": 3},
	"vel": {"t": "Zapatillas de Trey", "d": "+10% de velocidad de movimiento", "max": 4},
	"pv": {"t": "Resistencia", "d": "+20 PV máximos y curación completa", "max": 5},
	"regen": {"t": "Respiro", "d": "Regeneras 0.6 PV por segundo", "max": 3},
}

func _abrir_subida() -> void:
	_cola_niveles -= 1
	var v := _modal("¡Nivel %d!" % (nivel - _cola_niveles))
	var opciones := []
	var claves := MEJORAS.keys()
	claves.shuffle()
	for k in claves:
		if mods_nivel.get(k, 0) < MEJORAS[k]["max"]:
			opciones.append(k)
	opciones = opciones.slice(0, 2)
	var m = equipo[randi() % equipo.size()]
	opciones.insert(randi() % 3, "entrenar")
	for k in opciones:
		if k == "entrenar":
			var nombre: String = Data.animon[m.id]["nombre"]
			_boton(v, "Entrenar a %s (Nv %d → %d)\n+3 niveles: nuevas skills y evolución" % [nombre, m.nivel, m.nivel + 3], _elegir_entrenar.bind(m), 84)
		else:
			var lv: int = mods_nivel.get(k, 0)
			_boton(v, "%s  (%d/%d)\n%s" % [MEJORAS[k]["t"], lv + 1, MEJORAS[k]["max"], MEJORAS[k]["d"]], _elegir_mejora.bind(k), 84)

func _elegir_entrenar(m) -> void:
	_subir_miembro(m, 3)
	_cerrar_modal()

func _elegir_mejora(k: String) -> void:
	mods_nivel[k] = mods_nivel.get(k, 0) + 1
	match k:
		"dano": mods["dano"] += 0.15
		"cd": mods["cd"] *= 0.9
		"multi": mods["multi"] += 1
		"area": mods["area"] += 0.25
		"iman": mods["iman"] *= 1.4
		"perfora": mods["perfora"] += 1
		"vel": jugador.velocidad *= 1.1
		"pv":
			jugador.pv_max += 20
			jugador.pv = jugador.pv_max
		"regen": jugador.regen += 0.6
	_cerrar_modal()

# ---- captura con equipo lleno
func _abrir_captura() -> void:
	var id: String = _captura_pendiente["id"]
	var v := _modal("¡Capturaste a %s! (Nv %d)" % [Data.animon[id]["nombre"], int(_captura_pendiente["nivel"])])
	var l := _label(18)
	l.text = "Tu equipo está lleno. ¿A quién reemplaza? (%s)" % Data.tipos_texto(id)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var g := GridContainer.new()
	g.columns = 2
	v.add_child(g)
	for m in equipo:
		var b := _boton(g, "%s  Nv %d" % [Data.animon[m.id]["nombre"], m.nivel], _reemplazar.bind(m), 52)
		b.custom_minimum_size.x = 260
	_boton(v, "Liberarlo (+XP)", _liberar, 48)

func _reemplazar(m) -> void:
	var i := equipo.find(m)
	var nuevo: String = _captura_pendiente["id"]
	m.setup(nuevo, int(_captura_pendiente["nivel"]))
	m.destello()
	equipo[i] = m
	_refrescar_equipo_ui()
	_mostrar_banner("¡%s se une al equipo!" % Data.animon[nuevo]["nombre"])
	_cerrar_modal()

func _liberar() -> void:
	_cerrar_modal()
	_ganar_xp(15.0 + nivel)

# ---- pausa
func _abrir_pausa() -> void:
	if panel_modal != null or _fin:
		return
	var v := _modal("Pausa")
	var info := RichTextLabel.new()
	info.bbcode_enabled = true
	info.fit_content = true
	info.custom_minimum_size = Vector2(520, 0)
	info.add_theme_font_size_override("normal_font_size", 17)
	var t := ""
	for m in equipo:
		var sk := []
		for s in m.skills:
			sk.append("%s (%s, %d)" % [s["nombre"], Data.tipo_nombre(int(s["tipo"])), int(s["poder"])])
		t += "[b]%s[/b] Nv %d · %s\n   %s\n" % [Data.animon[m.id]["nombre"], m.nivel, Data.tipos_texto(m.id), ", ".join(sk)]
	info.text = t
	v.add_child(info)
	_boton(v, "Continuar", _cerrar_modal, 56)
	_boton(v, "Volver al menú", _al_menu, 48)

func _al_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _reintentar() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

# ---- fin
func _derrota() -> void:
	_terminar("Trey se desmayó...")

func _victoria() -> void:
	_terminar("¡Victoria! Talea está a salvo")

func _terminar(titulo: String) -> void:
	if _fin:
		return
	_fin = true
	if panel_modal:
		panel_modal.queue_free()
		panel_modal = null
	var v := _modal(titulo)
	var l := _label(20)
	var t := int(tiempo)
	l.text = "Tiempo: %02d:%02d   ·   Nivel: %d   ·   Derrotados: %d   ·   Capturas: %d" % [t / 60, t % 60, nivel, derrotados, capturas]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	_boton(v, "Reintentar", _reintentar, 56)
	_boton(v, "Menú", _al_menu, 48)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if panel_modal == null:
			_abrir_pausa()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not _fin and panel_modal == null and is_inside_tree():
			_abrir_pausa()
