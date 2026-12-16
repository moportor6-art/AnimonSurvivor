extends SceneTree
## 1.14: historia completa de punta a punta (capítulos 1 a 10) por el flujo real de escenas: escenas saltadas, combates como partidas, avance entre capítulos.
var frames := 0
var ok := {}
var H
var M
var combates := []
var fin := false
var t0 := 0
var ultimo_cap := 0
var caps_vistos := {}
const CIUDAD := {1: "ruta", 2: "magnolia", 3: "costalinda", 4: "mirasilva", 5: "paradine", 6: "speranova", 7: "voltar", 8: "altipetra", 9: "arsilia", 10: "memorenia"}
func check(k, v):
	ok[k] = v
	print(("  OK  " if v else "  FALLA ") + k)
func _initialize():
	H = load("res://scripts/historia/historia.gd")
	M = load("res://scripts/meta/meta.gd")
	M.reiniciar()
	H.datos = {}
	H._asegurar()
	H.estado()["visto"] = true
	check("la historia arranca en el capítulo 1", H.capitulo() == 1 and int(H.estado()["paso"]) == 0)
	var total := 0
	for c in range(1, 11):
		total += H.pasos_de(c).size()
	check("10 capítulos con %d escenas" % total, total == 230)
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
			combates.append({"cap": H.capitulo(), "paso": c.get("paso", ""), "tipo": c.get("tipo", ""), "mapa": Data_mapa(), "jefe": c.get("jefe", ""), "ok": false})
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
	if int(M.contador("historia_capitulo")) != ultimo_cap:
		ultimo_cap = int(M.contador("historia_capitulo"))
		caps_vistos[ultimo_cap] = true
		print("  capítulo %d completado (%.0f s, %d combates)" % [ultimo_cap, (Time.get_ticks_msec() - t0) / 1000.0, combates.size()])
	if ultimo_cap >= 10 and not fin and cs.scene_file_path.contains("menu"):
		fin = true
		check("se completan los 10 capítulos en orden", caps_vistos.size() == 10)
		check("todos los combates se juegan como partida (%d)" % combates.size(), combates.size() >= 40 and combates.all(func(x): return x["ok"]))
		var mal := []
		for x in combates:
			if not str(x["mapa"]).begins_with(CIUDAD[int(x["cap"])]):
				mal.append(str(x["cap"]) + "/" + str(x["mapa"]))
		check("cada combate se juega en el mapa de su ciudad", mal.is_empty())
		if not mal.is_empty(): print(mal.slice(0, 8))
		var fallas = ok.values().count(false)
		print("RESULTADO: %d pruebas, %d fallas (%.1f s)" % [ok.size(), fallas, (Time.get_ticks_msec() - t0) / 1000.0])
		M.reiniciar()
		quit(1 if fallas else 0)
	if Time.get_ticks_msec() - t0 > 1500000:
		print("TIEMPO AGOTADO en ", cs.name, " cap ", H.capitulo(), " paso ", H.estado()["paso"], " combates ", combates.size())
		quit(1)
	return false

func Data_mapa() -> String:
	return root.get_node("Data").mapa_id
