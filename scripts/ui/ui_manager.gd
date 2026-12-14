extends Node
## UIManager: ventanas modales (subida de nivel, captura, pausa, fin) con cola y pausa del juego.

signal modal_cerrado

const Kit := preload("res://scripts/ui/ui_kit.gd")
const OpcionesUI := preload("res://scripts/ui/opciones_ui.gd")
const HudEditor := preload("res://scripts/ui/hud_editor.gd")

var capa: CanvasLayer
var panel: Control = null
var _cola: Array = []
var upgrades
var capture
var companions
var xp_sys
var run
var hud

func setup(p_capa: CanvasLayer, p_upgrades, p_capture, p_companions, p_exp, p_run, p_hud) -> void:
	capa = p_capa
	upgrades = p_upgrades
	capture = p_capture
	companions = p_companions
	xp_sys = p_exp
	run = p_run
	hud = p_hud
	process_mode = Node.PROCESS_MODE_ALWAYS

func abierto() -> bool:
	return panel != null

## Encola una ventana; se abre cuando no haya otra
func pedir(f: Callable) -> void:
	_cola.append(f)
	if panel == null:
		_siguiente()

func _siguiente() -> void:
	if run.terminada and panel == null and not _cola.is_empty():
		_cola.clear()
	if _cola.is_empty():
		get_tree().paused = false
		modal_cerrado.emit()
		return
	var f: Callable = _cola.pop_front()
	f.call()

func _abrir(titulo: String) -> VBoxContainer:
	get_tree().paused = true
	hud.joy.activo = false
	var r: Array = Kit.panel_modal(titulo)
	panel = r[0]
	capa.add_child(panel)
	return r[1]

func cerrar() -> void:
	if panel:
		panel.queue_free()
		panel = null
	_siguiente()

# ---- subida de nivel
func pedir_subida() -> void:
	pedir(_abrir_subida)

func _abrir_subida() -> void:
	if xp_sys.pendientes <= 0:
		_siguiente()
		return
	var nivel_mostrado: int = xp_sys.nivel - xp_sys.pendientes + 1
	xp_sys.pendientes -= 1
	var v := _abrir("¡Nivel %d!" % nivel_mostrado)
	for op in upgrades.opciones():
		Kit.boton(v, op["titulo"] + "\n" + op["desc"], _elegir.bind(op), 84)

func _elegir(op: Dictionary) -> void:
	upgrades.aplicar(op)
	cerrar()

# ---- captura con equipo lleno
func pedir_captura(id: String, nv: int) -> void:
	pedir(_abrir_captura.bind(id, nv))

func _abrir_captura(id: String, nv: int) -> void:
	var v := _abrir("¡Capturaste a %s! (Nv %d)" % [Data.animon[id]["nombre"], nv])
	var l := Kit.label(18)
	l.text = "Tu equipo está lleno. ¿A quién reemplaza? (%s)" % Data.tipos_texto(id)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var g := GridContainer.new()
	g.columns = 2
	v.add_child(g)
	for m in companions.equipo:
		var b := Kit.boton(g, "%s  Nv %d" % [Data.animon[m.id]["nombre"], m.nivel], _reemplazar.bind(m, id, nv), 52)
		b.custom_minimum_size.x = 260
	Kit.boton(v, "Liberarlo (+XP)", _liberar, 48)

func _reemplazar(m, id: String, nv: int) -> void:
	capture.reemplazar(m, id, nv)
	cerrar()

func _liberar() -> void:
	cerrar()
	capture.liberar(xp_sys.nivel)

# ---- pausa
func abrir_pausa() -> void:
	if panel != null or run.terminada:
		return
	var v := _abrir("Pausa")
	var info := RichTextLabel.new()
	info.bbcode_enabled = true
	info.fit_content = true
	info.custom_minimum_size = Vector2(520, 0)
	info.add_theme_font_size_override("normal_font_size", 17)
	var t := ""
	for m in companions.equipo:
		var sk := []
		for s in m.skills:
			sk.append("%s (%s, %d)" % [s["nombre"], Data.tipo_nombre(int(s["tipo"])), int(s["poder"])])
		t += "[b]%s[/b] Nv %d · %s · [color=#%s]%s[/color]%s\n   %s\n" % [Data.animon[m.id]["nombre"], m.nivel, Data.tipos_texto(m.id), Data.ROL_COLOR[m.rol].to_html(false), Data.ROL_NOMBRE[m.rol], " (debilitado)" if m.caido else "", ", ".join(sk)]
	t += "\n[color=#ffd36b]" + companions.sinergias_texto() + "[/color]"
	info.text = t
	v.add_child(info)
	Kit.boton(v, "Continuar", cerrar, 56)
	var h := HBoxContainer.new()
	v.add_child(h)
	for par in [["Opciones", abrir_opciones.bind("")], ["Editar HUD", abrir_editor], ["Buscar actualización", abrir_opciones.bind("actualizador")]]:
		var b := Kit.boton(h, par[0], par[1], 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Kit.boton(v, "Volver al menú", _al_menu, 48)

# ---- opciones y editor de HUD
func abrir_opciones(pestana := "") -> void:
	var o = OpcionesUI.new()
	add_child(o)
	o.abrir(pestana)
	o.editar_hud.connect(_editar_desde_opciones.bind(o))

func _editar_desde_opciones(o) -> void:
	o.cerrar()
	abrir_editor()

func abrir_editor() -> void:
	if panel:
		panel.visible = false
	var e = HudEditor.new()
	add_child(e)
	e.abrir(hud)
	e.cerrado.connect(_al_cerrar_editor)

func _al_cerrar_editor() -> void:
	if panel:
		panel.visible = true
		get_tree().paused = true

# ---- fin
func abrir_fin(victoria: bool) -> void:
	_cola.clear()
	if panel:
		panel.queue_free()
		panel = null
	var v := _abrir("¡Victoria! Talea está a salvo" if victoria else "Trey se desmayó...")
	var l := Kit.label(20)
	l.text = "Tiempo: %s   ·   Nivel: %d   ·   Derrotados: %d   ·   Capturas: %d" % [run.texto_tiempo(), xp_sys.nivel, run.derrotados, run.capturas]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	Kit.boton(v, "Reintentar", _reintentar, 56)
	Kit.boton(v, "Menú", _al_menu, 48)

func _al_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _reintentar() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
