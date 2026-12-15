extends SceneTree
## Bot de partida (0.18.1): juega una partida sin pantalla y mide dinero y duración de jefes y élites.
## Uso: godot --headless --fixed-fps 30 --path . -s tools/pruebas/bot_economia.gd -- mapa=ruta1 estrellas=0 seg=1800 perfil=nuevo dios=1 comprar=0
## Escribe un resumen en JSON en user://bot_economia.json y lo imprime. Ver tools/pruebas/LEEME.md.

var Meta  # se carga en tiempo de ejecución: con -s los autoloads no existen al compilar

var args := {}
var g: Node = null
var t0_dinero := 0
var jefes := []      # {id, final, t_aparece, t_muere, pv}
var elites := {}     # instancia -> t_aparece
var t_elites := []
var _ultimo_min := -1
var _fin := false
var _frames := 0

func _initialize() -> void:
	Meta = load("res://scripts/meta/meta.gd")
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		if p.size() == 2:
			args[p[0]] = p[1]
	if args.get("perfil", "nuevo") == "nuevo":
		DirAccess.remove_absolute(Meta.RUTA)
	Meta.reiniciar()
	if args.get("comprar", "0") == "1":
		_comprar_todo()
	var Data = root.get_node("Data")
	Data.mapa_id = args.get("mapa", "ruta1")
	Data.estrellas = int(args.get("estrellas", "0"))
	t0_dinero = Meta.dinero()
	change_scene_to_file("res://scenes/game.tscn")

func _process(_delta: float) -> bool:
	_frames += 1
	if g == null:
		g = current_scene
		if g == null or not ("run" in g) or g.run == null:
			g = null
			return false
		g.run.duracion = float(args.get("seg", "1800"))
		g.waves.jefe_aparecio.connect(_al_jefe)
		g.run.termino.connect(func(_v): _fin = true)
		return false
	_pulsar_ventana()
	_mover()
	if args.get("dios", "1") == "1":  # mide una partida completa aunque el bot juegue peor que una persona
		g.tamer.pv = g.tamer.pv_max
	_seguir_jefes()
	var m := int(g.run.tiempo / 60.0)
	if m != _ultimo_min:
		_ultimo_min = m
		print("[bot] min %d  equipo %d/%d  nv %d  derrotados %d  dinero_ganado %d  botin %d  fps_sim %d" % [m, g.companions.activos().size(), g.companions.equipo.size(), g.companions.nivel_promedio(), g.run.derrotados, Meta.dinero() - t0_dinero, g.objetos.valor_botin(), _frames])
	if _fin:
		_resumen()
		return true
	return false

## Pulsa el primer botón útil de la ventana abierta (subida de nivel, cofre, captura, fin…)
func _pulsar_ventana() -> void:
	var p = g.ui.panel
	if p == null or not is_instance_valid(p):
		return
	var b := _primer_boton(p)
	if b != null:
		b.pressed.emit()

func _primer_boton(n: Node) -> Button:
	for c in n.get_children():
		if c is Button and c.visible and not c.disabled:
			return c
		var r := _primer_boton(c)
		if r != null:
			return r
	return null

## Se aleja de los enemigos cercanos y da vueltas (kiting simple)
func _mover() -> void:
	var t = g.tamer
	var huir := Vector2.ZERO
	for e in g.spawner.activos:
		var d: Vector2 = t.global_position - e.global_position
		var l := d.length()
		if l < 220.0 and l > 0.1:
			huir += d / (l * l)
	var giro := Vector2.RIGHT.rotated(g.run.tiempo * 0.35)
	t.dir_input = (huir.normalized() * 1.0 + giro * 0.6).normalized() if huir.length() > 0.0 else giro

func _al_jefe(e, final: bool) -> void:
	jefes.append({"id": e.id, "final": final, "t_aparece": g.run.tiempo, "t_muere": -1.0, "t_golpe": -1.0, "pv": e.pv_max, "fases": e.fases, "e": e})
	print("[bot] jefe%s %s pv %d fases %d (min %.1f)" % [" final" if final else "", e.id, e.pv_max, e.fases, g.run.tiempo / 60.0])

func _seguir_jefes() -> void:
	for j in jefes:
		if j["t_golpe"] < 0.0 and is_instance_valid(j["e"]) and j["e"].pv < j["e"].pv_max:
			j["t_golpe"] = g.run.tiempo
		if j["t_muere"] < 0.0 and (not is_instance_valid(j["e"]) or not j["e"].activo or j["e"].clase != "jefe"):
			j["t_muere"] = g.run.tiempo
			print("[bot] jefe %s derrotado: %.1f s desde que aparece, %.1f s de combate" % [j["id"], j["t_muere"] - j["t_aparece"], j["t_muere"] - j["t_golpe"]])
	for e in g.spawner.activos:
		if e.clase == "elite" and not elites.has(e):
			elites[e] = g.run.tiempo
	for e in elites.keys():
		if not is_instance_valid(e) or not e.activo or e.clase != "elite":
			t_elites.append(g.run.tiempo - elites[e])
			elites.erase(e)

func _resumen() -> void:
	var r := {"mapa": args.get("mapa", "ruta1"), "estrellas": int(args.get("estrellas", "0")), "seg": g.run.tiempo,
		"victoria": g.run.tiempo >= g.run.duracion - 1.0, "dinero_ganado": Meta.dinero() - t0_dinero,
		"tienda_total": coste_tienda_total(), "tienda_gastado": gastado_tienda(), "dinero_guardado": Meta.dinero(), "nivel_equipo": g.companions.nivel_promedio(),
		"jefes": [], "elite_seg_medio": 0.0}
	for j in jefes:
		r["jefes"].append({"id": j["id"], "final": j["final"], "seg": (j["t_muere"] - j["t_aparece"]) if j["t_muere"] >= 0.0 else -1.0, "combate": (j["t_muere"] - j["t_golpe"]) if j["t_muere"] >= 0.0 else -1.0, "pv": int(j["pv"])})
	if not t_elites.is_empty():
		var s := 0.0
		for x in t_elites:
			s += x
		r["elite_seg_medio"] = s / t_elites.size()
	var txt := JSON.stringify(r)
	print("[bot] RESUMEN " + txt)
	var f := FileAccess.open("user://bot_economia.json", FileAccess.WRITE)
	f.store_string(txt)

## Compra lo más barato que se pueda pagar hasta quedarse sin dinero (simula a un jugador entre partidas)
func _comprar_todo() -> void:
	while true:
		var mejor := ""
		for it in Meta.tienda():
			if Meta.puede_comprar(it["id"]) and (mejor == "" or Meta.coste(it["id"]) < Meta.coste(mejor)):
				mejor = it["id"]
		if mejor == "" or not Meta.comprar(mejor):
			break

func gastado_tienda() -> int:
	var t := 0
	for it in Meta.tienda():
		for n in Meta.nivel(it["id"]):
			t += int(round(float(it["coste"]) * pow(float(it["crece"]), n)))
	return t

func coste_tienda_total() -> int:
	var t := 0
	for it in Meta.tienda():
		for n in int(it["max"]):
			t += int(round(float(it["coste"]) * pow(float(it["crece"]), n)))
	return t
