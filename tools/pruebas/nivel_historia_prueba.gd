extends SceneTree
## 1.13: al entrar a un nivel cuya escena de la historia está pendiente se ofrece verla o saltarla.
var f := 0
var ok := {}
var fase := 0
var t0 := 0
var vio_prompt := false
func check(n: String, c: bool) -> void:
	ok[n] = c
	print("  ", "OK " if c else "FALLA", " ", n)
func _initialize():
	change_scene_to_file("res://scenes/menu.tscn")
func _fin() -> void:
	var fallas = ok.values().count(false)
	print("RESULTADO: %d pruebas, %d fallas" % [ok.size(), fallas])
	load("res://scripts/meta/meta.gd").reiniciar()
	quit(1 if fallas else 0)
func _process(_d):
	f += 1
	var H = load("res://scripts/historia/historia.gd")
	var D = root.get_node("Data")
	var cs = current_scene
	if cs == null:
		return false
	if fase == 0 and f == 10:
		load("res://scripts/meta/meta.gd").reiniciar()
		H.estado()["capitulo"] = 5
		H.estado()["paso"] = 0
		check("la primera escena de Paradine ocurre en paradine1", H.mapa_de_paso(H.pasos()[0]) == "paradine1")
		check("hay historia pendiente en paradine1 y no en paradine2", H.pendiente_en("paradine1") and not H.pendiente_en("paradine2"))
		check("ni en un mapa de otra ciudad", not H.pendiente_en("magnolia1") and not H.pendiente_en("memorenia1"))
		cs._abrir_mundo("mapa")
		fase = 1
	elif fase == 1 and f == 25:
		var u = cs.get_child(cs.get_child_count() - 1)
		u._elegir("paradine1")
		u._jugar()
		check("al entrar al nivel se ofrece la historia", u.get_node_or_null("OfertaHistoria") != null)
		check("con las dos opciones", u.find_child("VerHistoria", true, false) != null and u.find_child("SaltarHistoria", true, false) != null)
		u.find_child("SaltarHistoria", true, false).pressed.emit()
		fase = 2
	elif fase == 2 and cs.has_method("_al_derrotar") and f > 40:
		check("«Saltar a la partida» va directo al juego en ese mapa", cs.has_method("_al_derrotar") and D.mapa_id == "paradine1" and H.modo_nivel == "")
		check("saltar no avanza la historia", int(H.estado()["paso"]) == 0)
		change_scene_to_file("res://scenes/menu.tscn")
		fase = 3
	elif fase == 3 and cs.scene_file_path.contains("menu") and cs.has_method("_abrir_mundo"):
		cs._abrir_mundo("mapa")
		fase = 4
		f = 0
	elif fase == 4 and f == 15:
		var u = cs.get_child(cs.get_child_count() - 1)
		u._elegir("paradine1")
		u._jugar()
		u.find_child("VerHistoria", true, false).pressed.emit()
		t0 = Time.get_ticks_msec()
		fase = 5
	elif fase == 5:
		if cs.name == "Historia" and cs.cin != null:
			check_modo(H)
			cs.cin.saltando = true
			for c in cs.get_children():
				if c is CanvasLayer and c != cs.cin:
					for b in c.find_children("*", "Button", true, false):
						vio_prompt = true
						b.pressed.emit()
						break
		if cs.has_method("_al_derrotar"):
			check("la historia del nivel llega a su combate en el mapa de la ciudad", str(D.mapa_id).begins_with("paradine") and int(H.estado()["paso"]) >= 0 and H.modo_nivel == "paradine1")
			_fin()
		elif cs.scene_file_path.contains("menu"):
			check("o termina las escenas de ese mapa y avisa dónde sigue (sin modo nivel)", H.modo_nivel == "" and int(H.estado()["paso"]) > 0)
			_fin()
		if Time.get_ticks_msec() - t0 > 120000:
			check("tiempo agotado", false)
			_fin()
	return false
var _chk := false
func check_modo(H) -> void:
	if not _chk:
		_chk = true
		check("la historia del nivel arranca en modo nivel", H.modo_nivel == "paradine1")
