## 1.5: captura el fondo de las cinemáticas desde el propio mapa horneado (sin HUD, sin jugador ni enemigos).
## Uso: MAPA=magnolia1 SALIDA=/tmp/x.png godot --path . -s tools/historia/fondo_mapa.gd (con pantalla, p. ej. xvfb-run)
extends SceneTree
var f := 0
func _ocultar(n: Node) -> void:
	if n is CanvasLayer:
		n.visible = false
	for c in n.get_children():
		_ocultar(c)
func _initialize():
	root.get_node("Data").mapa_id = OS.get_environment("MAPA")
	root.get_node("Data").starter = "cadedro"
	change_scene_to_file("res://scenes/game.tscn")
func _limpiar(_n: Node) -> void:
	# el mundo (primer hijo de la escena) solo conserva el mapa: se ocultan jugador, enemigos, drops, efectos y números
	var mundo := current_scene.get_child(0)
	for c in mundo.get_children():
		var sc = c.get_script()
		var r: String = sc.resource_path if sc else ""
		if not r.ends_with("/world/mapa.gd") and c is CanvasItem:
			c.visible = false
		else:
			_quitar_actores(c)
func _quitar_actores(n: Node) -> void:
	for c in n.get_children():
		var sc = c.get_script()
		var r: String = sc.resource_path if sc else ""
		if (r.contains("/enemies/") or r.contains("/animon/") or r.contains("/player/")) and c is CanvasItem:
			c.visible = false
		else:
			_quitar_actores(c)
func _process(_d):
	f += 1
	if f == 2:
		for nm in ["EnemySpawner", "WaveDirector", "CompanionManager", "CombatManager", "EventosMapa", "Lumen"]:
			var nd = current_scene.get_node_or_null(nm)
			if nd:
				nd.process_mode = Node.PROCESS_MODE_DISABLED
	if f > 2 and f < 84:
		_limpiar(current_scene)
	if f == 30:
		var cam = root.get_viewport().get_camera_2d()
		if cam:
			cam.zoom = cam.zoom * float(OS.get_environment("ZOOM") if OS.get_environment("ZOOM") != "" else "0.6")
	if f == 70:
		_ocultar(root)
	if f == 85:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SALIDA"))
		quit()
