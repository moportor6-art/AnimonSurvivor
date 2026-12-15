extends Node
## Eventos en el mapa (0.19), con los datos del original (data/eventos_mapa.json, tools/eventos/compilar_mapa.py):
## - Tienda Lumen: un Lumen vendedor aparece en ciertos minutos con los productos de la tienda de su región
##   (ShopAction original) a su precio original; se paga con el dinero del juego. También en el campamento conquistado.
## - Beneficio temporal del campamento conquistado (CampData original: EXP, daño, perdidos, captura, botín, dinero).
## - Candados ancestrales (pedestal original SM_Potere_Holoken_Antico_Pedana): se activan con el poder Ancestral del
##   Holoken (sus 4 números, uno por golpe) y dan un cofre; a veces la Flauta mística.
## - Teletransportes anómalos (SM_Potere_Holoken_Anomalo_Teleport): el poder Anómalo los enciende y llevan de uno a otro.
## - «La gaceta Lumen»: un periódico con un titular y una foto originales.
## Todo configurable en balance.json > eventos_mapa.

const Meta := preload("res://scripts/meta/meta.gd")
const Contratos := preload("res://scripts/meta/contratos.gd")
const Kit := preload("res://scripts/ui/ui_kit.gd")

signal aviso(texto: String)

var game
var datos := {}
var activo := false
var tiendas: Array = []      # {pos, nodo, fin, cerca, regalo, objetos}
var candados: Array = []     # {pos, nodo, golpes, abierto}
var teleports: Array = []    # [{pos, nodo}, {pos, nodo}] por pareja, con "on"
var periodico := {}          # {pos, nodo}
var _tienda_i := 0
var _espera_tp := 0.0
var _beneficio := {}         # {efecto, fin, pct}
var _periodico_hecho := false

func cfg(k: String, def = null):
	return Config.g("eventos_mapa", k, def)

func setup(p_game) -> void:
	game = p_game
	Contratos.temporales.clear()
	activo = bool(cfg("activo", true)) and game.mapa.activo and FileAccess.file_exists("res://data/eventos_mapa.json")
	if not activo:
		return
	datos = JSON.parse_string(FileAccess.get_file_as_string("res://data/eventos_mapa.json"))
	for i in int(cfg("candados", 2)):
		var p: Vector2 = game.mapa.punto_aleatorio()
		var n: Sprite2D = game.mapa._sprite(game.mundo, "res://assets/eventos/candado.png", p, float(cfg("tam_prop", 64)), Color(0.75, 0.75, 0.8))
		var c := {"tipo": "candado", "pos": p, "nodo": n, "vivo": true, "poder": 8, "golpes": 0}
		candados.append(c)
		game.mapa.interactuables.append(c)
	for i in int(cfg("teletransportes", 1)):
		var a: Vector2 = game.mapa.punto_aleatorio()
		var b: Vector2 = a
		for k in 40:
			b = game.mapa.punto_aleatorio()
			if b.distance_to(a) >= float(cfg("teleport_dist_min", 900)):
				break
		var par := []
		for p in [a, b]:
			var n: Sprite2D = game.mapa._sprite(game.mundo, "res://assets/eventos/teleport.png", p, float(cfg("tam_prop", 64)), Color(0.55, 0.5, 0.6))
			n.offset = Vector2(0, -n.texture.get_height() * 0.2)
			n.z_index = -1
			var t := {"tipo": "teleport", "pos": p, "nodo": n, "vivo": true, "poder": 4, "par": i}
			par.append(t)
			game.mapa.interactuables.append(t)
		teleports.append({"on": false, "puntos": par})

## Marcas para el minimapa: [[pos, color]]
func marcas() -> Array:
	var r := []
	for t in tiendas:
		r.append([t["pos"], Color(1.0, 0.8, 0.25)])
	for c in candados:
		if not c.get("abierto", false):
			r.append([c["pos"], Color(0.85, 0.75, 0.5)])
	for par in teleports:
		for p in par["puntos"]:
			r.append([p["pos"], Color(0.95, 0.45, 0.85) if par["on"] else Color(0.55, 0.45, 0.6)])
	if not periodico.is_empty():
		r.append([periodico["pos"], Color(0.95, 0.95, 0.9)])
	return r

func actualizar(delta: float) -> void:
	if not activo:
		return
	var t: float = game.run.tiempo
	var mins: Array = cfg("tienda_min", [])
	if _tienda_i < mins.size() and t >= float(mins[_tienda_i]) * 60.0:
		_tienda_i += 1
		_crear_tienda(game.mapa.punto_en_anillo(game.tamer.global_position, 260.0, 520.0), false)
	if not _periodico_hecho and t >= float(cfg("periodico_min", 6)) * 60.0:
		_periodico_hecho = true
		_crear_periodico()
	_actualizar_tiendas(t)
	_actualizar_teleports(delta)
	_actualizar_periodico()
	if not _beneficio.is_empty() and t >= float(_beneficio["fin"]):
		_quitar_beneficio()

# ---------------------------------------------------------------- tienda
func _crear_tienda(pos: Vector2, regalo: bool) -> void:
	var region: String = game.mapa.def.get("tienda", "general")
	var lista: Array = datos["tiendas"].get(region, datos["tiendas"].get("general", []))
	if lista.is_empty():
		return
	var sel := lista.duplicate()
	sel.shuffle()
	sel = sel.slice(0, int(cfg("tienda_objetos", 6)))
	sel.sort_custom(func(a, b): return int(a["precio"]) < int(b["precio"]))
	var sprites := []
	for f in DirAccess.get_files_at("res://assets/lumen/"):
		if f.begins_with(region) and f.ends_with(".json"):
			sprites.append(f.get_basename())
	if sprites.is_empty():
		sprites = ["borgoiridelumen_reo"]
	var n: Node2D = game.lumen._npc(str(sprites[randi() % sprites.size()]), pos)
	var et := Label.new()
	et.text = str(datos["textos"].get("SHOP_LABEL", "Tienda"))
	et.add_theme_font_size_override("font_size", 15)
	et.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	et.add_theme_color_override("font_outline_color", Color.BLACK)
	et.add_theme_constant_override("outline_size", 5)
	et.position = Vector2(-26, -86)
	n.add_child(et)
	tiendas.append({"pos": pos, "nodo": n, "fin": game.run.tiempo + float(cfg("tienda_seg", 120)), "cerca": false, "regalo": regalo, "objetos": sel})
	aviso.emit("¡Un Lumen ha abierto una tienda cerca!")
	Audio.sfx("ui_map_pointofinterest_open")

func _actualizar_tiendas(t: float) -> void:
	for ti in tiendas.duplicate():
		if t >= float(ti["fin"]):
			ti["nodo"].queue_free()
			tiendas.erase(ti)
			continue
		game.lumen._animar(ti["nodo"], Vector2.ZERO, get_process_delta_time())
		var d: float = game.tamer.global_position.distance_to(ti["pos"])
		if d <= float(cfg("tienda_radio", 80)) and not ti["cerca"] and not game.ui.abierto():
			ti["cerca"] = true
			game.ui.pedir(_abrir_tienda.bind(ti))
		elif d > float(cfg("tienda_radio", 80)) * 1.8:
			ti["cerca"] = false

func _abrir_tienda(ti: Dictionary) -> void:
	var v: VBoxContainer = game.ui._abrir(str(datos["textos"].get("SHOP_LABEL", "Tienda")))
	var dinero := Label.new()
	dinero.add_theme_font_size_override("font_size", 18)
	dinero.add_theme_color_override("font_color", Color(1, 0.82, 0.3))
	v.add_child(dinero)
	var msj := Label.new()
	msj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msj.add_theme_font_size_override("font_size", 15)
	v.add_child(msj)
	if ti["regalo"] or randf() < float(cfg("regalo_prob", 0.35)) and not ti.has("dado"):
		ti["dado"] = true
		ti["regalo"] = false
		var g: Dictionary = ti["objetos"][0]
		game.objetos.obtener(str(g["id"]))
		msj.text = "%s (+1 %s)" % [datos["textos"].get("SHOP_BONUS_MESSAGE", ""), Data.objetos[g["id"]]["nombre"]]
	var botones := []
	for o in ti["objetos"]:
		var fila: Control = game.ui.fila_objeto(str(o["id"]))
		v.add_child(fila)
		var precio := int(round(float(o["precio"]) * float(cfg("tienda_precio_mult", 1.0))))
		var b: Button = Kit.boton(v, "Comprar · %d" % precio, _comprar.bind(str(o["id"]), precio, msj, dinero), 48)
		botones.append([b, precio])
	var refrescar := func():
		dinero.text = "Dinero: %d" % Meta.dinero()
		for bp in botones:
			bp[0].disabled = Meta.dinero() < int(bp[1])
	refrescar.call()
	v.set_meta("refrescar", refrescar)
	Kit.boton(v, "Volver", game.ui.cerrar, 52)

func _comprar(id: String, precio: int, msj: Label, dinero: Label) -> void:
	if Meta.dinero() < precio:
		return
	Meta.sumar_dinero(-precio)
	Meta.guardar()
	game.objetos.obtener(id)
	Audio.sfx("ui_extra_shop_purchase")
	msj.text = "%s (%s)" % [datos["textos"].get("SHOP_THANKS_TEXT", "¡Gracias!"), Data.objetos[id]["nombre"]]
	var v := msj.get_parent()
	if v != null and v.has_meta("refrescar"):
		v.get_meta("refrescar").call()

# ---------------------------------------------------------------- campamento conquistado
## Beneficio temporal del campamento de la zona (CampData) y una tienda con regalo de la casa
func campamento_conquistado(pos: Vector2) -> void:
	if not activo:
		return
	var c: Dictionary = datos["campamentos"].get(str(game.mapa.def.get("campamento", "")), {})
	if not c.is_empty():
		_quitar_beneficio()
		_beneficio = {"efecto": c["efecto"], "pct": int(c["pct"]), "fin": game.run.tiempo + float(c["seg"])}
		var k := 1.0 + float(c["pct"]) / 100.0
		match str(c["efecto"]):
			"xp":
				game.xp_sys.mult_base *= k
			"dano":
				game.upgrades.mods["dano"] += float(c["pct"]) / 100.0
			_:
				Contratos.temporales[str(c["efecto"])] = k
		aviso.emit("Beneficio del campamento (%d min): %s" % [int(float(c["seg"]) / 60.0), c["texto"]])
	_crear_tienda(game.mapa.cercano_transitable(pos + Vector2(90, 40)), true)

func _quitar_beneficio() -> void:
	if _beneficio.is_empty():
		return
	var k := 1.0 + float(_beneficio["pct"]) / 100.0
	match str(_beneficio["efecto"]):
		"xp":
			game.xp_sys.mult_base /= k
		"dano":
			game.upgrades.mods["dano"] -= float(_beneficio["pct"]) / 100.0
		_:
			Contratos.temporales.erase(str(_beneficio["efecto"]))
	_beneficio = {}

func texto_beneficio() -> String:
	if _beneficio.is_empty():
		return ""
	return "%s · %d s" % [str(_beneficio["efecto"]).capitalize(), int(float(_beneficio["fin"]) - game.run.tiempo)]

# ---------------------------------------------------------------- candados, teletransportes y flauta
## Lo llama game al golpear un interactuable de los eventos con el Holoken
func al_interactuar(tipo: String, pos: Vector2) -> void:
	match tipo:
		"candado":
			for c in candados:
				if c["pos"] == pos and not c.get("abierto", false):
					c["golpes"] = int(c["golpes"]) + 1
					var n: int = int(cfg("candado_golpes", 4))
					c["nodo"].modulate = Color(0.75, 0.75, 0.8).lerp(Color(1.25, 1.15, 0.8), float(c["golpes"]) / n)
					if int(c["golpes"]) >= n:
						_abrir_candado(c)
					else:
						Audio.sfx("holoken_ancient_power_rock_right")
						aviso.emit("Candado ancestral: %d/%d" % [c["golpes"], n])
		"candado_fallo":
			Audio.sfx("holoken_ancient_power_rock_wrong")
			aviso.emit("Este candado ancestral solo responde al poder Ancestral del Holoken")
		"teleport":
			for par in teleports:
				for p in par["puntos"]:
					if p["pos"] == pos and not par["on"]:
						par["on"] = true
						for q in par["puntos"]:
							q["nodo"].modulate = Color(1.2, 1.1, 1.25)
						Audio.sfx("holoken_power_anomalous")
						aviso.emit("¡El poder Anómalo activó los teletransportes!")
		"teleport_fallo":
			aviso.emit("Este teletransporte se activa con el poder Anómalo del Holoken")

func _abrir_candado(c: Dictionary) -> void:
	c["abierto"] = true
	c["vivo"] = false
	Audio.sfx("generic_unlock_holoken_power")
	game.fx.onda(c["pos"], Color(1, 0.9, 0.5, 0.8), 90.0)
	var tw := create_tween()
	tw.tween_property(c["nodo"], "modulate:a", 0.35, 1.0)
	game.objetos.soltar_cofre(game.mapa.cercano_transitable(c["pos"] + Vector2(0, 50)), "elite")
	aviso.emit("¡El candado ancestral se abrió!")
	if randf() < float(cfg("flauta_prob", 0.5)):
		_flauta(c["pos"])

## Flauta mística (adaptación: en el original es un objeto de la historia). Su melodía duerme a los Animon de alrededor.
func _flauta(pos: Vector2) -> void:
	Audio.sfx("ui_battle_trait")
	var r := float(cfg("flauta_radio", 340))
	game.fx.onda(game.tamer.global_position, Color(0.7, 0.85, 1.0, 0.7), r)
	for e in game.spawner.consultar(game.tamer.global_position, r):
		if e.activo and not e.es_jefe() and not e.segador:
			e.aturdido = maxf(e.aturdido, float(cfg("flauta_seg", 6.0)))
	aviso.emit("¡%s! Su melodía duerme a los Animon cercanos" % datos["textos"].get("flauta_nombre", "Flauta mística"))

func _actualizar_teleports(delta: float) -> void:
	_espera_tp = maxf(0.0, _espera_tp - delta)
	if _espera_tp > 0.0:
		return
	var tp: Vector2 = game.tamer.global_position
	for par in teleports:
		if not par["on"]:
			continue
		var pts: Array = par["puntos"]
		for i in pts.size():
			if tp.distance_to(pts[i]["pos"]) <= float(cfg("teleport_radio", 38)):
				var destino: Vector2 = game.mapa.cercano_transitable(pts[1 - i]["pos"] + Vector2(0, 46))
				game.fx.onda(tp, Color(0.95, 0.45, 0.85, 0.8), 60.0)
				game.tamer.global_position = destino
				game.camara.global_position = destino
				game.fx.onda(destino, Color(0.95, 0.45, 0.85, 0.8), 60.0)
				Audio.sfx("holoken_power_anomalous")
				_espera_tp = float(cfg("teleport_espera", 4.0))
				return

# ---------------------------------------------------------------- periódico
func _crear_periodico() -> void:
	var p: Vector2 = game.mapa.punto_en_anillo(game.tamer.global_position, 200.0, 420.0)
	var n: Sprite2D = game.mapa._sprite(game.mundo, "res://assets/eventos/periodico.png", p, 34.0, Color.WHITE)
	periodico = {"pos": p, "nodo": n}
	aviso.emit(str(datos["periodico"].get("aviso", "¡Hay una nueva edición del periódico!")))

func _actualizar_periodico() -> void:
	if periodico.is_empty() or game.ui.abierto():
		return
	if game.tamer.global_position.distance_to(periodico["pos"]) <= 40.0:
		periodico["nodo"].queue_free()
		periodico = {}
		game.ui.pedir(_abrir_periodico)

func _abrir_periodico() -> void:
	var P: Dictionary = datos["periodico"]
	var v: VBoxContainer = game.ui._abrir(str(P.get("cabecera", "La gaceta Lumen")))
	Audio.sfx("ui_menu_turning_page_0%d" % (1 + randi() % 5))
	var fotos: Array = P.get("fotos", [])
	if not fotos.is_empty():
		var f := TextureRect.new()
		f.texture = Data.tex(str(fotos[randi() % fotos.size()]))
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		f.custom_minimum_size = Vector2(0, 200)
		v.add_child(f)
	var t := Label.new()
	var tit: Array = P.get("titulares", [])
	t.text = str(tit[randi() % tit.size()]) if not tit.is_empty() else ""
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 22)
	v.add_child(t)
	var xp := float(cfg("periodico_xp", 40))
	game.xp_sys.ganar(xp)
	var nota := Label.new()
	nota.text = "Leer las noticias te da %d de EXP." % int(xp)
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nota.add_theme_font_size_override("font_size", 14)
	v.add_child(nota)
	Meta.sumar("periodicos")
	Kit.boton(v, "Continuar", game.ui.cerrar, 52)
