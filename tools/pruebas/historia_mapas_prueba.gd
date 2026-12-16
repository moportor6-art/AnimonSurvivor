extends SceneTree
## 1.12: modo historia integrado en el mapa de Talea: botón de historia, ★ en la ciudad del capítulo y mapas que abre la historia.
var f := 0
var ok := {}
func check(n: String, c: bool) -> void:
	ok[n] = c
	print("  ", "OK " if c else "FALLA", " ", n)
func _initialize():
	change_scene_to_file("res://scenes/menu.tscn")
func _process(_d):
	f += 1
	var M = load("res://scripts/meta/meta.gd")
	var H = load("res://scripts/historia/historia.gd")
	var U = load("res://scripts/ui/mundo_ui.gd")
	if f == 10:
		M.reiniciar()
		H.estado()["capitulo"] = 1
		var mem: Dictionary = root.get_node("Data").mapa_def("memorenia1")
		check("memorenia1 bloqueado en el capítulo 1", not U.desbloqueado(mem))
		check("el requisito menciona el capítulo de la historia", U.requisito(mem).contains("capítulo 10"))
		H.estado()["capitulo"] = 10
		check("memorenia1 se abre al llegar al capítulo 10", U.desbloqueado(mem))
		check("paradine3 también (capítulo 5 ya superado)", U.desbloqueado(root.get_node("Data").mapa_def("paradine3")))
		H.estado()["capitulo"] = 5
		check("capítulo 5: speranova1 sigue bloqueado", not U.desbloqueado(root.get_node("Data").mapa_def("speranova1")))
		check("capítulo 5: paradine2 abierto por la historia", U.desbloqueado(root.get_node("Data").mapa_def("paradine2")))
		var n := 0
		for m in root.get_node("Data").mapas:
			if int(m.get("historia_cap", 0)) > 0: n += 1
		check("los mapas de las ciudades llevan su capítulo (%d)" % n, n >= 30)
		current_scene._abrir_mundo("mapa")
	if f == 25:
		var u = current_scene.get_child(current_scene.get_child_count() - 1)
		var b = u.find_child("BotonHistoriaMapa", true, false)
		check("botón de historia en el mapa de Talea", b != null and b.text.contains("Cap. 5 Paradine"))
		check("la ciudad del capítulo se marca con ★", u._pins["Paradine"].get_child(0).text.contains("★") and not u._pins["Magnolia"].get_child(0).text.contains("★"))
		u._elegir("paradine1")
		check("la ficha del mapa dice su capítulo", u._info.text.contains("capítulo 5"))
		b.pressed.emit()
	if f == 45:
		check("el botón entra al modo historia", current_scene != null and str(current_scene.scene_file_path).contains("historia"))
		var fallas = ok.values().count(false)
		print("RESULTADO: %d pruebas, %d fallas" % [ok.size(), fallas])
		M.reiniciar()
		quit(1 if fallas else 0)
