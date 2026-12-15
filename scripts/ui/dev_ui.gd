extends CanvasLayer
## 1.1: ventana de desarrollador (para probar). Se abre desde el menú de inicio y desde Opciones cuando
## la sección está visible (se activa tocando 7 veces el texto de la versión).
##  - Todo desbloqueado: personajes y Animon iniciales, sin cumplir misiones ni logros.
##  - Borrar todo el avance: empezar de 0 (no toca las opciones). Doble confirmación: botón + mantener pulsado.

signal cambiado     # se cambió el avance: el menú se reconstruye
signal cerrado

const Kit := preload("res://scripts/ui/ui_kit.gd")
const Meta := preload("res://scripts/meta/meta.gd")
const T_MANTENER := 2.5

var _pausa_previa := false
var _panel: PanelContainer
var _cuerpo: VBoxContainer
var _mantener: Button
var _barra: ProgressBar
var _t := 0.0
var _manteniendo := false
var _lb_estado: Label

func abrir() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pausa_previa = get_tree().paused
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.7)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	_construir()

## Cada pantalla de la ventana es un panel nuevo (así no quedan botones de la anterior en el pie)
func _panel_nuevo() -> void:
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
	var r: Array = Kit.panel_modal("Desarrollador")
	_panel = r[0]
	_cuerpo = r[1]
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.custom_minimum_size = Vector2(620, 0)
	add_child(_panel)
	_mantener = null
	_barra = null
	_manteniendo = false
	_t = 0.0

func _construir() -> void:
	_panel_nuevo()
	var nota := Kit.label(16)
	nota.text = "Herramientas para probar el juego. Las opciones (gráficos, sonido, controles, HUD y menú) nunca se borran."
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.modulate = Color(0.85, 0.88, 1)
	_cuerpo.add_child(nota)
	_lb_estado = Kit.label(18)
	_lb_estado.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	_lb_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cuerpo.add_child(_lb_estado)
	var todo := Meta.dev_todo()
	var b1 := Kit.boton(_cuerpo, "Todo desbloqueado: " + ("SÍ (tocar para quitar)" if todo else "NO (tocar para activar)"), _alternar_todo, 56)
	b1.name = "BotonDesbloquear"
	var t1 := Kit.label(14)
	t1.text = "Personajes jugables (Trey, Ales, Nada, Julia, Max, Niki, Kapan, Blanco, Bash…) y los 6 Animon iniciales."
	t1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t1.modulate = Color(0.8, 0.8, 0.85)
	_cuerpo.add_child(t1)
	_cuerpo.add_child(HSeparator.new())
	var b2 := Kit.boton(_cuerpo, "Borrar todo el avance…", _pedir_borrado, 56)
	b2.name = "BotonBorrar"
	b2.add_theme_color_override("font_color", Color(1, 0.55, 0.45))
	var t2 := Kit.label(14)
	t2.text = "Dinero, tienda, logros, personajes, misiones, desafíos, historia, afecto, Aniespacio y partidas guardadas. No se puede deshacer."
	t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t2.modulate = Color(0.8, 0.8, 0.85)
	_cuerpo.add_child(t2)
	_cuerpo.add_child(HSeparator.new())
	var b3 := Kit.boton(_cuerpo, "Ocultar la sección de desarrollador", _ocultar, 46)
	b3.name = "BotonOcultar"
	Kit.boton(_cuerpo, "Cerrar", cerrar, 52).name = "BotonCerrar"

func _alternar_todo() -> void:
	Meta.dev_poner_todo(not Meta.dev_todo())
	_construir()
	_lb_estado.text = "Todo desbloqueado: " + ("activado" if Meta.dev_todo() else "desactivado")
	cambiado.emit()

## Paso 1: aviso; paso 2: mantener pulsado el botón rojo
func _pedir_borrado() -> void:
	_panel_nuevo()
	_lb_estado = null
	var l := Kit.label(22)
	l.text = "¿Borrar TODO el avance?"
	l.add_theme_color_override("font_color", Color(1, 0.5, 0.4))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cuerpo.add_child(l)
	var d := Kit.label(17)
	d.text = "Vas a perder dinero, tienda, logros, personajes, misiones, desafíos, historia, afecto, Aniespacio y las partidas guardadas. Esto no se puede deshacer.\n\nPara confirmar, mantén pulsado el botón rojo %s segundos." % String.num(T_MANTENER, 1).replace(".", ",")
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cuerpo.add_child(d)
	_mantener = Button.new()
	_mantener.name = "BotonMantener"
	_mantener.text = "Mantén pulsado para BORRAR TODO"
	_mantener.custom_minimum_size = Vector2(0, 64)
	_mantener.add_theme_font_size_override("font_size", 22)
	Kit.estilo_boton(_mantener)
	_mantener.add_theme_color_override("font_color", Color(1, 0.6, 0.5))
	_mantener.button_down.connect(func(): _manteniendo = true)
	_mantener.button_up.connect(func(): _manteniendo = false; _t = 0.0; if _barra: _barra.value = 0)
	_cuerpo.add_child(_mantener)
	_barra = Kit.barra(Color(0.9, 0.3, 0.25), 14)
	_barra.max_value = T_MANTENER
	_cuerpo.add_child(_barra)
	Kit.boton(_cuerpo, "Cancelar", _construir, 52).name = "BotonCancelar"

func _process(d: float) -> void:
	if not _manteniendo or _mantener == null:
		return
	_t += d
	_barra.value = _t
	if _t >= T_MANTENER:
		_manteniendo = false
		_t = 0.0
		borrar_ya()

## Borra el avance (también lo usan las pruebas)
func borrar_ya() -> void:
	Meta.borrar_todo()
	_construir()
	_lb_estado.text = "Avance borrado: partida nueva desde 0."
	cambiado.emit()

func _ocultar() -> void:
	Opciones.poner("dev", false)
	cerrar()

func cerrar() -> void:
	get_tree().paused = _pausa_previa
	cerrado.emit()
	queue_free()
