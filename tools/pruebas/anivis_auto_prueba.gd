extends SceneTree
var f := 0
var g
func _process(_d):
	f += 1
	if f == 2:
		g = load("res://scenes/game.tscn").instantiate()
		root.add_child(g)
	if f == 10:
		if not g.activos.disponibles.has("anivis"):
			g.activos.disponibles.append("anivis")
		g.activos.cds["anivis"] = 0.0
		g.activos.activo_t["anivis"] = 0.0
		print("sin enemigos usos=", g.activos.usos.get("anivis", 0))
	if f == 14: print("sin enemigos tras 4f usos=", g.activos.usos.get("anivis", 0))
	if f == 15:
		for i in 4: g.spawner.crear("rushog", 5, g.tamer.global_position + Vector2(60 + i * 10, 0))
	if f == 22: print("con enemigos usos=", g.activos.usos.get("anivis", 0), " cd=", g.activos.cds["anivis"])
	if f == 24: quit()
