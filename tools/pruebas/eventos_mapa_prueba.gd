extends SceneTree
## Prueba de la 0.19 (eventos en el mapa) en una partida real sin pantalla:
## godot --headless --path . -s tools/pruebas/eventos_mapa_prueba.gd -- mapa=ruta1

var g: Node = null
var paso := 0
var espera := 0
var fallos := 0
var Meta
var Contratos

func _cfg(k: String):
	return root.get_node("Config").g("eventos_mapa", k)

func ok(c: bool, t: String) -> void:
	print(("OK    " if c else "FALLO ") + t)
	if not c:
		fallos += 1

func _initialize() -> void:
	Meta = load("res://scripts/meta/meta.gd")
	Contratos = load("res://scripts/meta/contratos.gd")
	var mapa := "ruta1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mapa="):
			mapa = a.substr(5)
	root.get_node("Data").mapa_id = mapa
	change_scene_to_file("res://scenes/game.tscn")

func _process(_d: float) -> bool:
	if g == null:
		g = current_scene
		if g == null or not ("eventos" in g) or g.eventos == null or g.run == null:
			g = null
		return false
	if espera > 0:
		espera -= 1
		return false
	g.tamer.pv = g.tamer.pv_max
	g.mapa.limite = 1 << 30
	var E = g.eventos
	match paso:
		0:
			ok(E.activo, "eventos activos en el mapa")
			ok(E.candados.size() == int(_cfg("candados")), "candados ancestrales colocados")
			ok(E.teleports.size() == int(_cfg("teletransportes")), "teletransportes colocados")
			ok(not E.datos["tiendas"].get(g.mapa.def.get("tienda", ""), []).is_empty(), "tienda de la región con productos originales")
			while g.ui.panel != null:
				g.ui.cerrar()
			Meta.sumar_dinero(100000 - Meta.dinero())
			E._crear_tienda(g.tamer.global_position + Vector2(30, 0), false)
			paso = 1; espera = 5
		1:
			ok(g.ui.panel != null, "al acercarse se abre la tienda")
			var ti: Dictionary = E.tiendas[-1]
			var o: Dictionary = ti["objetos"][0]
			for x in ti["objetos"]:
				if str(root.get_node("Data").objetos[x["id"]].get("categoria", "")) in ["consumible", "comida"]:
					o = x
			var antes: int = Meta.dinero()
			var bolsa_antes: int = int(g.objetos.inv.get(o["id"], 0)) if str(root.get_node("Data").objetos[o["id"]].get("categoria", "")) == "consumible" else -1
			E._comprar(str(o["id"]), int(o["precio"]), Label.new(), Label.new())
			ok(Meta.dinero() == antes - int(o["precio"]), "comprar cobra su precio (%d)" % int(o["precio"]))
			if bolsa_antes >= 0:
				ok(int(g.objetos.inv.get(o["id"], 0)) > bolsa_antes, "el objeto comprado va a la bolsa")
			while g.ui.panel != null:
				g.ui.cerrar()
			var xp0: float = g.xp_sys.mult_base
			var dano0: float = g.upgrades.mods["dano"]
			E.campamento_conquistado(g.tamer.global_position)
			var c: Dictionary = E.datos["campamentos"].get(str(g.mapa.def.get("campamento", "")), {})
			ok(not c.is_empty(), "el campamento de la zona tiene su beneficio original")
			if c.get("efecto", "") == "xp":
				ok(g.xp_sys.mult_base > xp0, "beneficio de EXP aplicado")
			elif c.get("efecto", "") == "dano":
				ok(g.upgrades.mods["dano"] > dano0, "beneficio de daño aplicado")
			else:
				ok(Contratos.temporal(str(c["efecto"])) > 1.0, "beneficio temporal aplicado")
			E._beneficio["fin"] = 0.0
			E.actualizar(0.0)
			ok(E._beneficio.is_empty() and absf(g.xp_sys.mult_base - xp0) < 0.001 and absf(g.upgrades.mods["dano"] - dano0) < 0.001, "al acabar, el beneficio se retira")
			for t in E.tiendas:
				t["fin"] = 0.0
			paso = 2; espera = 3
		2:
			while g.ui.panel != null:
				g.ui.cerrar()
			var c: Dictionary = E.candados[0]
			g.mapa.golpe_holoken(c["pos"], 10.0, 5)
			ok(int(c["golpes"]) == 0, "otro poder no abre el candado")
			var cofres0 := 0
			for p in g.loot.activos:
				if p.tipo == "cofre":
					cofres0 += 1
			for i in int(_cfg("candado_golpes")):
				g.mapa.golpe_holoken(c["pos"], 10.0, 8)
			var cofres := 0
			for p in g.loot.activos:
				if p.tipo == "cofre":
					cofres += 1
			ok(c.get("abierto", false), "el poder Ancestral abre el candado")
			ok(cofres > cofres0, "el candado deja un cofre")
			var par: Dictionary = E.teleports[0]
			g.mapa.golpe_holoken(par["puntos"][0]["pos"], 10.0, 4)
			ok(par["on"], "el poder Anómalo enciende los teletransportes")
			g.tamer.global_position = par["puntos"][0]["pos"]
			paso = 3; espera = 3
		3:
			var par: Dictionary = E.teleports[0]
			ok(g.tamer.global_position.distance_to(par["puntos"][1]["pos"]) < 120.0, "el teletransporte lleva al otro")
			while g.ui.panel != null:
				g.ui.cerrar()
			E._crear_periodico()
			g.tamer.global_position = E.periodico["pos"]
			paso = 4; espera = 3
		4:
			ok(g.ui.panel != null and E.periodico.is_empty(), "el periódico se recoge y se lee")
			ok(not E.marcas().is_empty(), "el minimapa tiene marcas de eventos")
			print("RESULTADO: %s" % ("todo bien" if fallos == 0 else "%d fallos" % fallos))
			quit(1 if fallos > 0 else 0)
	return false
