extends SceneTree
## Prueba del soporte de mando (0.20): godot --headless --path . -s tools/pruebas/mando_prueba.gd

var paso := 0
var espera := 0
var fallos := 0
var g = null

func ok(c: bool, t: String) -> void:
	print(("OK    " if c else "FALLO ") + t)
	if not c:
		fallos += 1

func boton(b: JoyButton, pulsado := true) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = pulsado
	Input.parse_input_event(e)

func _process(_d: float) -> bool:
	if espera > 0:
		espera -= 1
		return false
	match paso:
		0:
			var acepta := false
			for e in InputMap.action_get_events("ui_accept"):
				acepta = acepta or (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A)
			ok(acepta, "A acepta en los menús")
			var vuelve := false
			for e in InputMap.action_get_events("ui_cancel"):
				vuelve = vuelve or (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_START)
			ok(vuelve, "Start abre la pausa / B vuelve")
			change_scene_to_file("res://scenes/menu.tscn")
			paso = 1; espera = 10
		1:
			boton(JOY_BUTTON_DPAD_DOWN)
			boton(JOY_BUTTON_DPAD_DOWN, false)
			paso = 2; espera = 3
		2:
			ok(root.get_viewport().gui_get_focus_owner() is BaseButton, "en el menú principal el mando enfoca un botón")
			root.get_node("Data").mapa_id = "ruta1"
			change_scene_to_file("res://scenes/game.tscn")
			paso = 3; espera = 20
		3:
			g = current_scene
			while g.ui.panel != null:
				g.ui.cerrar()
			var e := InputEventJoypadMotion.new()
			e.axis = JOY_AXIS_LEFT_X
			e.axis_value = 1.0
			Input.parse_input_event(e)
			paso = 4; espera = 3
		4:
			var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
			ok(v.x > 0.5, "el stick izquierdo mueve a Trey")
			var e := InputEventJoypadMotion.new()
			e.axis = JOY_AXIS_LEFT_X
			e.axis_value = 0.0
			Input.parse_input_event(e)
			boton(JOY_BUTTON_START)
			boton(JOY_BUTTON_START, false)
			paso = 5; espera = 3
		5:
			ok(g.ui.panel != null and paused, "Start abre la pausa")
			boton(JOY_BUTTON_DPAD_DOWN)
			boton(JOY_BUTTON_DPAD_DOWN, false)
			paso = 6; espera = 3
		6:
			var f = root.get_viewport().gui_get_focus_owner()
			print("foco: ", f.get_path() if f else null, " panel: ", g.ui.panel.get_path())
			ok(f is BaseButton and g.ui.panel.is_ancestor_of(f), "en la pausa el mando enfoca sus botones")
			print("RESULTADO: %s" % ("todo bien" if fallos == 0 else "%d fallos" % fallos))
			quit(1 if fallos > 0 else 0)
	return false
