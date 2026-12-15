extends Node
## Soporte de mando (0.20). Va por código (sin tocar project.godot, que no llega por parche):
## - Stick izquierdo y cruceta mueven a Trey y navegan los menús (acciones ui_* de Godot).
## - A acepta y B vuelve (se añaden a ui_accept / ui_cancel); Start abre la pausa.
## - En cualquier menú, al tocar el mando se enfoca el primer botón si no había ninguno (así todos los menús se
##   pueden usar con el mando sin cambiar cada pantalla).
## - En partida (scripts/ui/hud.gd): A, X e Y usan las habilidades de Trey (Holotabla, Codificador…), LB/RB cambian
##   el Animon del selector (como Q/E del original), R3 alterna los poderes del Holoken, LT cura, RT revive y
##   Select cambia el uso automático de objetos.

static var en_uso := false   # el último control usado fue el mando

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_agregar("ui_accept", JOY_BUTTON_A)
	_agregar("ui_cancel", JOY_BUTTON_B)
	_agregar("ui_cancel", JOY_BUTTON_START)
	_agregar("ui_focus_next", JOY_BUTTON_RIGHT_SHOULDER)
	_agregar("ui_focus_prev", JOY_BUTTON_LEFT_SHOULDER)

func _agregar(accion: String, boton: JoyButton) -> void:
	if not InputMap.has_action(accion):
		return
	for e in InputMap.action_get_events(accion):
		if e is InputEventJoypadButton and e.button_index == boton:
			return
	var ev := InputEventJoypadButton.new()
	ev.button_index = boton
	InputMap.action_add_event(accion, ev)

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		en_uso = true
		var escena := get_tree().current_scene
		var en_partida: bool = escena != null and "run" in escena
		if get_viewport().gui_get_focus_owner() == null and (get_tree().paused or not en_partida):
			_enfocar_primero()
	elif e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey:
		en_uso = false

## Enfoca el primer botón visible y usable del menú de más arriba (capa más alta y, dentro de ella, la ventana
## abierta más reciente)
func _enfocar_primero() -> void:
	var mejor: Control = null
	var clave_max := Vector2i(-1000000, -1)
	for b in get_tree().root.find_children("*", "BaseButton", true, false):
		var c := b as BaseButton
		if not c.is_visible_in_tree() or c.disabled or c.focus_mode == Control.FOCUS_NONE or not c.can_process():
			continue
		var capa := 0
		var orden := 0
		var hijo: Node = c
		var p := c.get_parent()
		while p != null:
			if p is CanvasLayer:
				capa = (p as CanvasLayer).layer
				orden = hijo.get_index()
				break
			hijo = p
			p = p.get_parent()
		var clave := Vector2i(capa, orden)
		if clave.x > clave_max.x or (clave.x == clave_max.x and clave.y > clave_max.y):
			clave_max = clave
			mejor = c
	if mejor != null:
		mejor.grab_focus()
