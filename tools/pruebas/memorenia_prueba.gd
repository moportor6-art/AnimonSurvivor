extends SceneTree
## Pruebas 1.11: capítulo 10 (Memorenia): eventos compilados, combates Lumen y paso del capítulo 1 al 2; antes 0.15 (saltando escenas)
var frames := 0
var ok := {}
var H
var M
var combates := []
var fin := false
var t0 := 0
func check(k, v):
	ok[k] = v
	print(("  OK  " if v else "  FALLA ") + k)
func _initialize():
	H = load("res://scripts/historia/historia.gd")
	M = load("res://scripts/meta/meta.gd")
	M.reiniciar()
	H.datos = {}
	H._asegurar()
	H.estado()["capitulo"] = 9
	H.estado()["visto"] = true
	H.estado()["paso"] = H.pasos().size()
	H.ajustar_capitulo()
	check("al terminar el capítulo 9 se pasa al 10 (Memorenia)", H.capitulo() == 10 and H.nombre_capitulo() == "Memorenia" and int(H.estado()["paso"]) == 0)
	var tipos := ["dialogo", "fundido", "espera", "musica", "sfx", "volumen", "sacudida", "anim", "var", "rama", "tutorial", "flashback", "mision", "hora", "lugar", "objeto", "arranque", "combate", "nada"]
	var AU: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio.json"))
	var malos := []
	var faltan := []
	var lineas := 0
	for p in H.pasos():
		var ev: Dictionary = H.evento(p)
		for k in ev["n"]:
			var v: Dictionary = ev["n"][k]
			if not tipos.has(str(v["t"])): malos.append(str(v["t"]))
			for l in v.get("lineas", []):
				lineas += 1
				if str(l["mug"]) != "" and not ResourceLoader.exists(l["mug"]): faltan.append(l["mug"])
			if v.has("img") and str(v["img"]) != "" and not ResourceLoader.exists(v["img"]): faltan.append(v["img"])
			if str(v["t"]) == "musica" and str(v["k"]) != "" and not AU["musica"].has(v["k"]): faltan.append("musica " + str(v["k"]))
			if str(v["t"]) == "sfx" and not AU["sfx"].has(v["k"]): faltan.append("sfx " + str(v["k"]))
	check("16 escenas del capítulo 10 compiladas (37 del 9, 16 del 8, 20 del 7, 22 del 6, 17 del 5, 14 del 4, 21 del 3, 35 del 2, 32 del 1)", H.pasos().size() == 16 and H.pasos_de(9).size() == 37 and H.pasos_de(8).size() == 16 and H.pasos_de(7).size() == 20 and H.pasos_de(6).size() == 22 and H.pasos_de(5).size() == 17 and H.pasos_de(4).size() == 14 and H.pasos_de(3).size() == 21 and H.pasos_de(2).size() == 35 and H.pasos_de(1).size() == 32)
	check("todos los nodos son de tipos soportados", malos.is_empty())
	check("retratos, imágenes, música y sonidos existen (%d líneas de diálogo)" % lineas, faltan.is_empty() and lineas > 300)
	if not faltan.is_empty(): print(faltan.slice(0, 8))
	for k in ["Intro_Paper_BG", "Intro_Scene_1", "Intro_Scene_4"]:
		if not ResourceLoader.exists(H.datos["intro"][k]): faltan.append(k)
	check("paneles originales del documental", faltan.is_empty())
	check("tutoriales originales con imagen y texto", H.datos["tutoriales"]["LumenTutorial"]["paginas"][0]["txt"].length() > 20)
	H.reiniciar()
	check("reiniciar conserva el capítulo", H.capitulo() == 10)
	change_scene_to_file("res://scenes/historia.tscn")
	t0 = Time.get_ticks_msec()
func _process(_d):
	frames += 1
	var cs = current_scene
	if cs == null:
		return false
	if cs.name == "Historia" and cs.cin != null:
		cs.cin.saltando = true
		# responder preguntas finales
		for c in cs.get_children():
			if c is CanvasLayer and c != cs.cin:
				for b in c.find_children("*", "Button", true, false):
					b.pressed.emit()
					break
	if cs.has_method("_al_derrotar") and frames % 20 == 0 and not cs.run.terminada:
		var c: Dictionary = H.combate
		if combates.size() == 0 or combates[-1]["paso"] != c.get("paso", "") or combates[-1].get("ok", false):
			combates.append({"paso": c.get("paso", ""), "tipo": c.get("tipo", ""), "mapa": Data_mapa(), "jefe": c.get("jefe", ""), "ok": false})
			if str(c.get("tipo", "")) == "jefe":
				cs._aparecer_jefe_historia()
				combates[-1]["ok"] = cs.waves.jefe_final != null and cs.waves.jefe_final.clase == "jefe"
				cs.run.terminar(true)
			else:
				var esp: Array = c.get("especies", [])
				for i in int(c.get("cantidad", 20)):
					cs._progreso_historia({"id": esp[0] if not esp.is_empty() else "soblin", "clase": "normal"})
				combates[-1]["ok"] = cs.run.terminada and cs.waves.sin_jefes
	if cs.has_method("_al_derrotar") and cs.run.terminada and frames % 20 == 10:
		cs.ui._a_historia()
	if M.contador("historia_capitulo") > 0 and not fin:
		fin = true
		check("se juegan los %d combates de la historia como partidas" % combates.size(), combates.size() >= 5 and combates.all(func(x): return x["ok"]))
		print(combates.map(func(x): return x["jefe"]))
		check("los combates de Memorenia se juegan en su mapa", combates.all(func(x): return str(x["mapa"]).begins_with("memorenia")))
		check("jefe Primalong", combates.any(func(x): return x["jefe"] == "majetsune"))
		check("el capítulo 10 llega al final", H.capitulo_completo())
		var fallas = ok.values().count(false)
		print("RESULTADO: %d pruebas, %d fallas (%.1f s)" % [ok.size(), fallas, (Time.get_ticks_msec() - t0) / 1000.0])
		M.reiniciar()
		quit(1 if fallas else 0)
	if Time.get_ticks_msec() - t0 > 240000:
		print("TIEMPO AGOTADO en ", cs.name, " combates ", combates, " paso ", H.estado()["paso"])
		quit(1)
	return false

func Data_mapa() -> String:
	return root.get_node("Data").mapa_id
