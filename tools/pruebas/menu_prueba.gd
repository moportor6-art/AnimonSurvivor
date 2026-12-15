extends SceneTree
## 1.1: menú rediseñado, editor de menú, botones de desarrollador y margen seguro
const TAM := [Vector2i(1280, 720), Vector2i(2400, 1080), Vector2i(1600, 1200), Vector2i(1024, 768), Vector2i(1920, 800)]
var ok := {}
var f := 0
var paso := 0
var m: Node = null
var espera := 0
var O: Node
var Meta
var Kit
var Contratos
var Guardado
var Dt: Node

func check(k, v):
	ok[k] = v
	print(("  OK  " if v else "  FALLA ") + k)

func _initialize():
	O = root.get_node("Opciones")
	Dt = root.get_node("Data")
	Meta = load("res://scripts/meta/meta.gd")
	Kit = load("res://scripts/ui/ui_kit.gd")
	Contratos = load("res://scripts/meta/contratos.gd")
	Guardado = load("res://scripts/meta/guardado.gd")
	Meta.reiniciar()
	O.datos["dev"] = false
	O.datos["menu"] = {"tactil": {}, "pc": {}}
	# margen seguro (cálculo puro): muesca de 60 px a la izquierda y 40 a la derecha en una pantalla 2400x1080
	var mg: Vector4 = Kit.margen_de(Rect2i(60, 0, 2300, 1080), Vector2i(2400, 1080), Vector2(0, 0), Vector2(2400, 1080), Vector2(1600, 720), 22.0)
	check("margen: muesca izquierda respetada", mg.x > 22.0 and mg.x < 80.0)
	check("margen: derecha 40 px reales", mg.z > 22.0 and mg.z < 50.0)
	check("margen: arriba y abajo en el mínimo", mg.y == 22.0 and mg.w == 22.0)
	var mg2: Vector4 = Kit.margen_de(Rect2i(0, 0, 1280, 720), Vector2i(1280, 720), Vector2(0, 0), Vector2(2400, 1080), Vector2(1600, 720), 22.0)
	check("margen: ventana mayor que la pantalla = mínimo", mg2 == Vector4(22, 22, 22, 22))

func _process(_d):
	f += 1
	if f < 3 or espera > 0:
		espera = max(0, espera - 1)
		return false
	if paso < TAM.size():
		root.size = TAM[paso]
		if m: m.queue_free()
		m = load("res://scenes/menu.tscn").instantiate()
		root.add_child(m)
		espera = 6
		paso += 1
		if paso > 0:
			call_deferred("_revisar_menu", TAM[paso - 1])
		return false
	if paso == TAM.size():
		paso += 1
		_pruebas_funcionales()
		quit(0 if not ok.values().has(false) else 1)
	return false

func _revisar_menu(t: Vector2i):
	await create_timer(0.3).timeout
	var vp: Vector2 = m.get_viewport_rect().size
	var etiqueta := "%dx%d" % [t.x, t.y]
	var dentro := true
	var solapa := false
	var ids: Array = m.piezas.keys()
	for id in ids:
		var p: Control = m.piezas[id]
		var r := Rect2(p.global_position, p.size)
		if r.position.x < 20.0 or r.position.y < 20.0 or r.end.x > vp.x - 20.0 or r.end.y > vp.y - 20.0:
			dentro = false
			print("    fuera: ", id, " ", r, " vp ", vp)
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a := Rect2(m.piezas[ids[i]].global_position, m.piezas[ids[i]].size)
			var b := Rect2(m.piezas[ids[j]].global_position, m.piezas[ids[j]].size)
			if a.intersects(b, false):
				solapa = true
				print("    solapan: ", ids[i], " ", ids[j], " ", a, " ", b)
	check("menú %s: todo dentro del margen seguro" % etiqueta, dentro)
	check("menú %s: ninguna pieza se solapa" % etiqueta, not solapa)
	var c0: Button = m._botones["cadedro"]
	check("menú %s: cartas de al menos 120 px de ancho" % etiqueta, c0.size.x >= 120.0)
	var cab: Rect2 = Rect2(m._bt_editar.global_position, m._bt_editar.size)
	check("menú %s: botón Editar menú a la vista" % etiqueta, cab.position.x >= 0 and cab.end.x <= vp.x and cab.end.y <= vp.y)

func _pruebas_funcionales():
	print("-- desarrollador")
	Meta.reiniciar()
	Contratos.defs = {}
	check("antes: Crocobit bloqueado", not Meta.inicial_desbloqueado("crocobit"))
	check("antes: Ales bloqueada", not Contratos.desbloqueado("ales"))
	Meta.dev_poner_todo(true)
	var todos := true
	for p in Contratos.personajes():
		todos = todos and Contratos.desbloqueado(p["id"])
	for id in Dt.STARTERS:
		todos = todos and Meta.inicial_desbloqueado(id)
	check("desbloquear todo: personajes e iniciales", todos)
	Contratos.elegir_personaje("nada")
	check("desbloquear todo: se puede elegir a Nada", Contratos.actual() == "nada")
	Meta.dev_poner_todo(false)
	check("quitar desbloqueo: vuelven los bloqueos", not Meta.inicial_desbloqueado("crocobit"))
	# datos para borrar
	Meta.sumar_dinero(5000)
	Meta.sumar("derrotados", 77)
	Meta.datos["aniespacio"] = [{"id": "cadedro", "nivel": 9, "quirk": "", "perdido": false}]
	Meta.datos["historia"] = {"paso": 5, "nodo": "x", "vars": {}, "misiones": {}, "visto": true}
	Meta.guardar()
	Guardado.escribir(2, {"version": 1, "tiempo": 100, "mapa": "campo", "xp": {"nivel": 3}, "equipo": []})
	O.datos["vol_musica"] = 0.33
	O.datos["menu"]["pc"] = {"logo": {"x": 0.1}}
	O.guardar(false)
	check("antes de borrar: hay dinero y partida", Meta.dinero() == 5000 and Guardado.existe(2))
	var D = load("res://scripts/ui/dev_ui.gd").new()
	root.add_child(D)
	D.abrir()
	D.borrar_ya()
	check("borrar: dinero a 0", Meta.dinero() == 0)
	check("borrar: contadores a 0", Meta.contador("derrotados") == 0)
	check("borrar: Aniespacio vacío", Guardado.caja().is_empty())
	check("borrar: historia en el principio", int(Meta.datos["historia"]["paso"]) == 0 if Meta.datos.has("historia") else true)
	check("borrar: partidas guardadas fuera", not Guardado.existe(2))
	check("borrar: personaje vuelve a Trey", Contratos.actual() == "trey")
	check("borrar: iniciales bloqueados otra vez", not Meta.inicial_desbloqueado("crocobit"))
	check("borrar: no toca las opciones", is_equal_approx(float(O.datos["vol_musica"]), 0.33) and O.datos["menu"]["pc"].has("logo"))
	# mantener pulsado: soltar antes de tiempo no borra; mantener los 2,5 s borra
	Meta.sumar_dinero(777)
	D._pedir_borrado()
	D._mantener.button_down.emit()
	D._process(1.0)
	D._mantener.button_up.emit()
	D._process(1.0)
	check("mantener pulsado: soltar antes no borra", Meta.dinero() == 777)
	D._mantener.button_down.emit()
	D._process(1.3)
	D._process(1.3)
	check("mantener pulsado 2,5 s: borra", Meta.dinero() == 0)
	D.queue_free()

	print("-- 7 toques y botón DEV")
	m = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	check("DEV oculto al principio", not m._bt_dev.visible)
	for i in 7:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		m._toque_texto(ev)
	check("7 toques activan el modo desarrollador", bool(O.g("dev")) and m._bt_dev.visible)
	for i in 7:
		var ev2 := InputEventMouseButton.new()
		ev2.button_index = MOUSE_BUTTON_LEFT
		ev2.pressed = true
		m._toque_texto(ev2)
	check("otros 7 toques lo ocultan", not bool(O.g("dev")) and not m._bt_dev.visible)

	print("-- editor de menú")
	var base_logo: Rect2 = m.rect_pieza("logo")
	var E = load("res://scripts/ui/menu_editor.gd").new()
	root.add_child(E)
	E.abrir(m)
	E._elegir("logo")
	E._cambiar("esc", 1.5)
	check("editor: tamaño del logo", is_equal_approx(m.rect_pieza("logo").size.x, base_logo.size.x * 1.5))
	E._cambiar("op", 0.5)
	check("editor: opacidad", is_equal_approx(m.piezas["logo"].modulate.a, 0.5))
	E._alternar_oculto()
	check("editor: ocultar el logo", bool(m.valores("logo")["oculto"]))
	check("editor: en edición el logo oculto sigue visible (tenue)", m.piezas["logo"].visible)
	E._elegir("cartas")
	E._alternar_oculto()
	check("editor: las cartas no se pueden ocultar", not bool(m.valores("cartas")["oculto"]))
	E._elegir("jugar")
	E._alternar_oculto()
	check("editor: Jugar no se puede ocultar", not bool(m.valores("jugar")["oculto"]))
	E._elegir("info")
	var antes: Rect2 = m.rect_pieza("info")
	E._escribir("info", "x", -0.1)
	E._guardar()
	check("editor: mover la ficha", m.rect_pieza("info").position.x < antes.position.x - 50.0)
	E._deshacer_paso()
	E._restablecer_todo()
	E._preajuste("Espejo")
	check("editor: espejo mueve las cartas a la derecha", m.rect_pieza("cartas").position.x > m.rect_pieza("info").position.x)
	var mov: Rect2 = m.rect_pieza("cartas")
	E._guardar_diseno()
	E._restablecer_todo()
	check("editor: restablecer todo", is_equal_approx(m.rect_pieza("cartas").position.x, m.base["cartas"].position.x))
	E._cargar_diseno()
	check("editor: guardar y cargar diseño", is_equal_approx(m.rect_pieza("cartas").position.x, mov.position.x))
	E._restablecer_todo()
	E.cerrar()
	check("editor: sale de la edición", not m.modo_edicion)
	check("el Jugar sigue usable", not m._start.disabled and m.piezas["jugar"].visible)
