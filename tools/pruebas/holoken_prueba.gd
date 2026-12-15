extends SceneTree
var f := 0
var g
func _process(_d):
	f += 1
	if f == 2:
		root.get_node("Data").starter = "cadedro"
		g = load("res://scenes/game.tscn").instantiate() if ResourceLoader.exists("res://scenes/game.tscn") else null
		if g == null:
			g = load("res://scripts/game.gd").new()
		root.add_child(g)
	if f == 40:
		var e = g.spawner.crear("rushog", 5, g.tamer.global_position + Vector2(120, 0))
		g.holoken._cd = 0.0
	if f >= 42 and f <= 60 and f % 3 == 0:
		print(f, " estado=", g.holoken._estado, " pos=", g.holoken._pos, " vis spr=", g.holoken._spr.visible, " cord=", g.holoken._cordon.visible, " pts=", g.holoken._cordon.points, " modul=", g.holoken._spr.modulate, " z=", g.holoken.z_index)
		root.get_viewport().get_texture().get_image().save_png("/tmp/holo_%d.png" % f)
	if f == 62: quit()
