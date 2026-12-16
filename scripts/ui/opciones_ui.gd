extends CanvasLayer
## Ventana de Opciones con pestañas: Gráficos, Sonido, Controles, Guardado y Actualizador.

signal cerrado
signal editar_hud

const Kit := preload("res://scripts/ui/ui_kit.gd")

var _tabs: TabContainer
var _lb_estado: Label
var _barra: ProgressBar
var _bt_descargar: Button
var _bt_completo: Button
var _bt_reiniciar: Button
var _lb_version: Label
var _pausa_previa := false

func abrir(pestana := "") -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pausa_previa = get_tree().paused
	get_tree().paused = true
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.55)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(800, 480)
	panel.add_theme_stylebox_override("panel", Kit.estilo_panel())
	add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	var t := Kit.label(30)
	t.text = "Opciones"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_color_override("font_color", Kit.NARANJA)
	v.add_child(t)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_font_size_override("font_size", 18)
	v.add_child(_tabs)
	_graficos()
	_sonido()
	_controles()
	_guardado()
	_actualizador()
	if bool(Opciones.g("dev")):
		_desarrollador()
	_tabs.add_theme_constant_override("icon_max_width", 22)
	for par in [[0, "visto"], [1, "audio"], [2, "control"], [3, "deshacer"], [4, "lumen"]]:
		_tabs.set_tab_icon(par[0], Kit.tex(par[1]))
	Kit.boton(v, "Cerrar", cerrar, 48)
	if pestana == "actualizador":
		_tabs.current_tab = 4
	elif pestana == "controles":
		_tabs.current_tab = 2

func _pagina(nombre: String) -> VBoxContainer:
	var m := MarginContainer.new()
	m.name = nombre
	for k in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(k, 12)
	_tabs.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	return v

func _fila(padre: Container, texto: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	padre.add_child(h)
	var l := Kit.label(18)
	l.text = texto
	l.custom_minimum_size.x = 280
	h.add_child(l)
	return h

func _casilla(padre: Container, texto: String, clave: String) -> void:
	var h := _fila(padre, texto)
	var c := CheckButton.new()
	c.button_pressed = bool(Opciones.g(clave))
	c.toggled.connect(func(b): Opciones.poner(clave, b))
	h.add_child(c)

func _opcion(padre: Container, texto: String, clave: String, valores: Array, nombres: Array) -> void:
	var h := _fila(padre, texto)
	var o := OptionButton.new()
	for i in valores.size():
		o.add_item(nombres[i])
		if str(valores[i]) == str(Opciones.g(clave)):
			o.selected = i
	o.item_selected.connect(func(i): Opciones.poner(clave, valores[i]))
	h.add_child(o)

func _deslizador(padre: Container, texto: String, clave: String, mn: float, mx: float, paso: float) -> void:
	var h := _fila(padre, texto)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = paso
	s.value = float(Opciones.g(clave))
	s.custom_minimum_size = Vector2(260, 32)
	s.value_changed.connect(func(x): Opciones.poner(clave, x))
	h.add_child(s)

func _graficos() -> void:
	var v := _pagina("Gráficos")
	_opcion(v, "Límite de FPS", "fps_max", [30, 60, 120, 0], ["30", "60", "120", "Sin límite"])
	_casilla(v, "Números de daño", "numeros_dano")
	_opcion(v, "Animaciones de skills originales", "fx_skills", ["alta", "media", "baja", "no"], ["Alta", "Media", "Baja (móviles)", "Sin animaciones"])
	_casilla(v, "Sacudidas y destellos de las skills", "fx_camara")
	_deslizador(v, "Intensidad de las sacudidas de pantalla", "sacudida_intensidad", 0.0, 1.0, 0.1)
	_deslizador(v, "Intensidad visual del clima (niebla, lluvia...)", "clima_intensidad", 0.0, 1.0, 0.1)
	_casilla(v, "Mapas en 3D (vista inclinada como el original; se aplica al empezar partida)", "vista3d")
	_opcion(v, "Calidad de los mapas de ciudad (Alta: más píxeles por unidad, mapa más grande; se aplica al empezar partida)", "calidad_mapas", ["normal", "alta"], ["Normal", "Alta"])
	_opcion(v, "Vegetación de los mapas", "vegetacion", ["alta", "media", "baja", "no"], ["Alta", "Media", "Baja (móviles)", "Sin vegetación"])
	_casilla(v, "Mostrar FPS", "mostrar_fps")
	_casilla(v, "Nada: lanzar Manipular Anivis automáticamente", "anivis_auto")
	_casilla(v, "Escena de evolución", "escena_evolucion")
	_casilla(v, "Aprender skills automáticamente (si no, eliges qué skill reemplazar)", "auto_skills")
	_casilla(v, "Cambio inteligente al capturar con el equipo lleno (sin preguntar)", "cambio_inteligente")

func _sonido() -> void:
	var v := _pagina("Sonido")
	_deslizador(v, "General", "vol_general", 0.0, 1.0, 0.05)
	_deslizador(v, "Música", "vol_musica", 0.0, 1.0, 0.05)
	_deslizador(v, "Ambiente y clima", "vol_ambiente", 0.0, 1.0, 0.05)
	_deslizador(v, "Efectos y skills", "vol_efectos", 0.0, 1.0, 0.05)
	_deslizador(v, "Gritos de Animon", "vol_gritos", 0.0, 1.0, 0.05)
	var n := Kit.label(15)
	n.text = "Música, ambientes, gritos y sonidos originales de LumenTale."
	n.modulate = Color(0.8, 0.8, 0.85)
	v.add_child(n)

func _controles() -> void:
	var v := _pagina("Controles")
	_opcion(v, "Joystick", "joy_modo", ["flotante", "fijo"], ["Flotante (donde tocas)", "Fijo (se edita en el HUD)"])
	_opcion(v, "Lado del joystick flotante", "joy_lado", ["izquierda", "derecha"], ["Izquierda", "Derecha"])
	_deslizador(v, "Tamaño del joystick flotante", "joy_tam", 0.6, 1.8, 0.05)
	_opcion(v, "Perfil de HUD", "perfil_forzado", ["", "tactil", "pc"], ["Automático", "Táctil", "PC"])
	Kit.boton(v, "Editar HUD", func(): editar_hud.emit(), 52)

func _guardado() -> void:
	var v := _pagina("Guardado")
	var n := Kit.label(16)
	n.text = "Las opciones y el diseño del HUD se guardan solos en este dispositivo.\nLas partidas se guardan en 3 ranuras con respaldo; desde el menú › Partidas guardadas puedes continuar, exportar e importar."
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(n)
	Kit.boton(v, "Restablecer todas las opciones", _restablecer, 48)

## 1.1: pestaña «Desarrollador» (solo si se activó con 7 toques en el texto de versión del menú)
func _desarrollador() -> void:
	var v := _pagina("Desarrollador")
	var n := Kit.label(16)
	n.text = "Herramientas para probar: desbloquear todos los personajes y borrar todo el avance (con doble confirmación)."
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(n)
	Kit.boton(v, "Abrir herramientas de desarrollador", _abrir_dev, 52).name = "BotonDevOpciones"

func _abrir_dev() -> void:
	var D = load("res://scripts/ui/dev_ui.gd").new()
	add_child(D)
	D.abrir()

func _restablecer() -> void:
	Opciones.restablecer()
	cerrar()

func _actualizador() -> void:
	var v := _pagina("Actualizador")
	_lb_version = Kit.label(17)
	_lb_version.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_lb_version)
	_lb_estado = Kit.label(18)
	_lb_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lb_estado.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	v.add_child(_lb_estado)
	_barra = Kit.barra(Color(0.35, 0.8, 0.45), 16)
	_barra.visible = false
	v.add_child(_barra)
	var h := HBoxContainer.new()
	v.add_child(h)
	Kit.boton(h, "Buscar actualización", Actualizador.buscar, 48)
	_bt_descargar = Kit.boton(h, "Descargar", Actualizador.descargar, 48)
	_bt_completo = Kit.boton(h, "Descargar juego completo", Actualizador.abrir_descarga_completa, 48)
	_bt_reiniciar = Kit.boton(h, "Reiniciar ahora", Actualizador.reiniciar, 48)
	Kit.boton(v, "Volver al contenido de la APK", _volver_apk, 40)
	for b in [_bt_descargar, _bt_completo, _bt_reiniciar]:
		b.visible = false
	Actualizador.estado.connect(_al_estado)
	Actualizador.resultado.connect(_al_resultado)
	Actualizador.progreso.connect(_al_progreso)
	_refrescar_version()
	_lb_estado.text = Actualizador.aviso_arranque

func _refrescar_version() -> void:
	var t := "Versión instalada: %s   ·   APK/EXE base: %s" % [Actualizador.version_actual, Actualizador.VERSION_APK]
	if Actualizador.parche_cargado != "":
		t += "\nParche activo: " + Actualizador.parche_cargado
	_lb_version.text = t

func _volver_apk() -> void:
	Actualizador.volver_a_apk()
	_bt_reiniciar.visible = true

func _al_estado(t: String) -> void:
	_lb_estado.text = t

func _al_resultado(tipo: String) -> void:
	_bt_descargar.visible = tipo == "disponible"
	_bt_completo.visible = tipo == "apk"
	_bt_reiniciar.visible = tipo == "listo"
	_barra.visible = false
	if tipo == "listo" and Actualizador.es_android():
		_bt_reiniciar.text = "Cerrar juego (ábrelo de nuevo)"

func _al_progreso(rec: int, total: int) -> void:
	_barra.visible = true
	_barra.max_value = max(total, 1)
	_barra.value = rec
	if total > 0:
		_lb_estado.text = "Descargando... %s de %s" % [Actualizador.tam_texto(rec), Actualizador.tam_texto(total)]

func cerrar() -> void:
	for s in [[Actualizador.estado, _al_estado], [Actualizador.resultado, _al_resultado], [Actualizador.progreso, _al_progreso]]:
		if s[0].is_connected(s[1]):
			s[0].disconnect(s[1])
	get_tree().paused = _pausa_previa
	cerrado.emit()
	queue_free()
