extends SceneTree
## 1.14: calidad de mapas opcional (Normal / Alta). Alta usa assets/mapas_hd/<id>/ a 16 px/unidad.
var ok := {}
var f := 0
func check(n: String, c: bool) -> void:
	ok[n] = c
	print("  ", "OK " if c else "FALLA", " ", n)
func _initialize():
	change_scene_to_file("res://scenes/menu.tscn")
func _process(_d):
	f += 1
	if f != 10:
		return false
	var O = root.get_node("Opciones")
	check("por defecto la calidad es normal", O.DEFECTO["calidad_mapas"] == "normal")
	for id in ["speranova1", "voltar1", "arsilia1", "memorenia1"]:
		O.poner("calidad_mapas", "normal")
		var m = load("res://scripts/world/mapa.gd").new()
		root.add_child(m)
		m.cargar(id)
		var pn := float(m.datos["ppu"]); var wn := float(m.datos["ancho"])
		check("%s normal: carpeta original" % id, String(m.def["carpeta"]).begins_with("res://assets/mapas/"))
		m.queue_free()
		O.poner("calidad_mapas", "alta")
		var h = load("res://scripts/world/mapa.gd").new()
		root.add_child(h)
		h.cargar(id)
		check("%s alta: carpeta HD y 16 px/unidad" % id, String(h.def["carpeta"]).begins_with("res://assets/mapas_hd/") and float(h.datos["ppu"]) == 16.0)
		check("%s alta: mapa %.2fx más grande" % [id, 16.0 / pn], float(h.datos["ancho"]) > wn * 1.2)
		check("%s alta: inicio caminable" % id, h.datos["inicio"][0] > 0 and h.datos["inicio"][0] < h.datos["ancho"])
		h.queue_free()
	O.poner("calidad_mapas", "alta")
	var r = load("res://scripts/world/mapa.gd").new()
	root.add_child(r)
	r.cargar("paradine1")
	check("un mapa sin versión HD sigue igual con Alta", String(r.def["carpeta"]).begins_with("res://assets/mapas/"))
	O.poner("calidad_mapas", "normal")
	var fallas = ok.values().count(false)
	print("RESULTADO: %d pruebas, %d fallas" % [ok.size(), fallas])
	quit(1 if fallas else 0)
