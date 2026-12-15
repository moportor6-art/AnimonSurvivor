extends SceneTree
## Captura de pantalla de una partida (0.18.2), para comparar los mapas con las referencias de docs/referencias_3d.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tools/pruebas/captura.gd -- mapa=ruta1 seg=4 x=0 y=0 out=/tmp/c.png
## x/y: posición de Trey en píxeles del mapa (0 = la de inicio). Trey no recibe daño y no hay ventanas.

var args := {}
var g: Node = null
var t := 0.0

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		if p.size() == 2:
			args[p[0]] = p[1]
	var Data = root.get_node("Data")
	Data.mapa_id = args.get("mapa", "ruta1")
	Data.estrellas = 0
	change_scene_to_file("res://scenes/game.tscn")

func _process(delta: float) -> bool:
	if g == null:
		g = current_scene
		if g == null or not ("run" in g) or g.run == null:
			g = null
			return false
		g.mapa.limite = 1 << 30  # todos los sectores abiertos
		if args.has("x"):
			var p := Vector2(float(args["x"]), float(args["y"]))
			if p != Vector2.ZERO:
				g.tamer.global_position = p
		return false
	g.tamer.pv = g.tamer.pv_max
	if g.ui.panel != null and is_instance_valid(g.ui.panel):
		g.ui.cerrar()
	t += delta
	if t >= float(args.get("seg", "4")):
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(args.get("out", "/tmp/captura.png"))
		print("[captura] ", args.get("out", "/tmp/captura.png"), " trey ", g.tamer.global_position, " mapa ", g.mapa.tam)
		return true
	return false
