extends Node
## 0.15: Lumen rivales y campamentos de escuadrón durante las partidas (datos originales: LumenData, SquadronData,
## LUMENSPEECH, sprites LumenSquads y logos de escuadrón). Los Animon de su equipo salen como élites; el as del
## capitán del campamento, como jefe.

const Meta := preload("res://scripts/meta/meta.gd")

signal aviso(texto: String)

var game
var datos := {}
var activo := false
var _rival := {}            # encuentro en curso
var _rival_nodo: Node2D
var _rival_t := 0.0
var _seguidos: Array = []   # enemigos del Lumen en curso
var _hechos := 0
var camp := {}              # campamento del mapa
var camp_pos := Vector2.INF
var camp_estado := ""       # "" / "combate" / "conquistado"
var _camp_nodos: Array = []
var _camp_seguidos: Array = []
var musica := ""

func setup(p_game) -> void:
	game = p_game
	datos = JSON.parse_string(FileAccess.get_file_as_string("res://data/lumen.json"))
	activo = bool(Config.g("lumen", "activo", true))
	if activo and bool(Config.g("lumen", "campamento", true)) and game.mapa.activo:
		_crear_campamento()

func cfg(k: String, def = null):
	return Config.g("lumen", k, def)

# ---------------------------------------------------------------- sprites de Lumen (4 direcciones, andar/reposo)
func _npc(sprite: String, pos: Vector2) -> Node2D:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lumen/%s.json" % sprite))
	var n := Node2D.new()
	n.position = pos
	var s := Sprite2D.new()
	s.name = "S"
	s.texture = Data.tex("res://assets/lumen/%s.png" % sprite)
	s.hframes = int(d["columnas"])
	s.vframes = 8
	s.centered = false
	s.offset = Vector2(-float(d["celda"][0]) * 0.5, -float(d["celda"][1]) + 2.0)
	s.frame = 4 * s.hframes
	n.add_child(s)
	n.set_meta("frames", d["frames"])
	game.mundo.add_child(n)
	return n

func _animar(n: Node2D, mov: Vector2, delta: float) -> void:
	var s: Sprite2D = n.get_node("S")
	var fila := 0
	var dir: Vector2 = mov if mov.length() > 0.1 else (game.tamer.global_position - n.global_position)
	if abs(dir.x) > abs(dir.y) * 1.1:
		fila = 2 if dir.x < 0 else 3
	else:
		fila = 1 if dir.y < 0 else 0
	if mov.length() <= 0.1:
		fila += 4
	var t: float = float(n.get_meta("t", 0.0)) + delta * 8.0
	n.set_meta("t", t)
	var fr: Array = n.get_meta("frames")
	s.frame = fila * s.hframes + int(t) % maxi(1, int(fr[fila]))

# ---------------------------------------------------------------- rivales
func actualizar(delta: float) -> void:
	if not activo:
		return
	_actualizar_rival(delta)
	_actualizar_campamento(delta)
	var mins: Array = cfg("rival_min", [])
	if _rival.is_empty() and _hechos < mins.size() and game.run.tiempo >= float(mins[_hechos]) * 60.0:
		_hechos += 1
		_iniciar_rival()

func _iniciar_rival() -> void:
	var lista: Array = datos.get("rivales", [])
	# 1.1.2: los mapas de una región (p. ej. Magnolia) usan los Lumen de esa región
	var reg := str(game.mapa.def.get("lumen_region", ""))
	if reg != "":
		var de_reg: Array = lista.filter(func(r): return str(r.get("region", "")) == reg)
		if not de_reg.is_empty():
			lista = de_reg
	if lista.is_empty():
		return
	_rival = lista[randi() % lista.size()].duplicate()
	var dl: Array = datos.get("dialogos", [])
	_rival["dialogo"] = dl[randi() % dl.size()] if not dl.is_empty() else ["", ""]
	var pos: Vector2 = game.waves.punto_aparicion()
	_rival_nodo = _npc(str(_rival["sprite"]), pos)
	_rival_t = float(cfg("rival_retirada_seg", 90))
	var nombre := str(_rival.get("nombre", ""))
	_rival["titulo"] = nombre if nombre != "" else "Un Lumen de %s" % str(_rival["region"]).capitalize()
	aviso.emit("%s te desafía: «%s»" % [_rival["titulo"], _rival["dialogo"][0]])
	musica = "batalla_lumen"
	_seguidos.clear()
	var eq: Array = _rival["equipo"].slice(0, mini(_rival["equipo"].size(), 1 + _hechos))
	for i in eq.size():
		var m: Dictionary = eq[i]
		var id := str(m["id"])
		if id == "" or not Data.animon.has(id):
			id = game.waves.especie_aleatoria()
		var p: Vector2 = pos + Vector2(randf_range(-60, 60), randf_range(-60, 60))
		if game.mapa.activo:
			p = game.mapa.cercano_transitable(p)
		var e = game.spawner.crear(id, game.waves.nivel_enemigo() + int(cfg("rival_niveles_extra", 2)), p, "elite" if i == 0 else "normal")
		if e != null:
			_seguidos.append(e)

func _actualizar_rival(delta: float) -> void:
	if _rival.is_empty():
		return
	_rival_t -= delta
	# el Lumen se queda a media distancia mirando el combate
	var d: Vector2 = game.tamer.global_position - _rival_nodo.global_position
	var mov := Vector2.ZERO
	if d.length() > 260.0:
		mov = d.normalized() * 70.0
	elif d.length() < 180.0:
		mov = -d.normalized() * 60.0
	_rival_nodo.global_position += mov * delta
	_animar(_rival_nodo, mov, delta)
	if _seguidos.is_empty():
		var dinero := int(float(_rival.get("dinero", 100)) * float(cfg("rival_dinero_mult", 0.5)))
		Meta.sumar_dinero(dinero)
		Meta.sumar("lumen_vencidos")
		aviso.emit("¡Venciste a %s! «%s» (+%d)" % [_rival["titulo"], _rival["dialogo"][1], dinero])
		Audio.sfx("ui_battle_victory_exp")
		_terminar_rival()
	elif _rival_t <= 0.0:
		aviso.emit("%s se retira..." % _rival["titulo"])
		_terminar_rival()

func _terminar_rival() -> void:
	var n := _rival_nodo
	var tw := create_tween()
	tw.tween_property(n, "modulate:a", 0.0, 1.0)
	tw.tween_callback(n.queue_free)
	_rival = {}
	_rival_nodo = null
	_seguidos.clear()
	if camp_estado != "combate":
		musica = ""

func al_derrotar(info: Dictionary) -> void:
	var e = info.get("enemigo")
	if e == null:
		return
	_seguidos.erase(e)
	if _camp_seguidos.has(e):
		_camp_seguidos.erase(e)

# ---------------------------------------------------------------- campamentos de escuadrón
func _crear_campamento() -> void:
	var lista: Array = datos.get("campamentos", [])
	if lista.is_empty():
		return
	camp = lista[randi() % lista.size()]
	var cid := str(game.mapa.def.get("lumen_camp", ""))
	for c in lista:
		if cid != "" and str(c.get("id", "")) == cid:
			camp = c
	var ini: Vector2 = game.mapa.inicio()
	var mejor := Vector2.INF
	for i in 60:
		var p: Vector2 = game.mapa.punto_aleatorio()
		if p.distance_to(ini) >= float(cfg("campamento_dist_min", 900)):
			mejor = p
			break
		if mejor == Vector2.INF or p.distance_to(ini) > mejor.distance_to(ini):
			mejor = p
	camp_pos = mejor
	# logo del escuadrón en un poste y sus Lumen
	var logo := Sprite2D.new()
	logo.texture = load(str(camp["logo"]))
	logo.scale = Vector2.ONE * (72.0 / maxf(1.0, logo.texture.get_width()))
	logo.position = camp_pos + Vector2(0, -70)
	game.mundo.add_child(logo)
	_camp_nodos.append(logo)
	var sps: Array = camp.get("sprites", [])
	for i in mini(3, sps.size()):
		var n := _npc(str(sps[i]), camp_pos + Vector2((i - 1) * 46.0, 10.0 + abs(i - 1) * 8.0))
		_camp_nodos.append(n)
	game.mapa.campamento = camp_pos

func _actualizar_campamento(delta: float) -> void:
	if camp.is_empty() or camp_estado == "conquistado":
		return
	for n in _camp_nodos:
		if n.has_node("S"):
			_animar(n, Vector2.ZERO, delta)
	if camp_estado == "":
		if game.tamer.global_position.distance_to(camp_pos) <= float(cfg("campamento_radio", 170)):
			_iniciar_campamento()
	elif camp_estado == "combate" and _camp_seguidos.is_empty():
		var dinero := int(cfg("campamento_dinero", 350))
		Meta.sumar_dinero(dinero)
		Meta.sumar("campamentos")
		camp_estado = "conquistado"
		if game.eventos != null:
			game.eventos.campamento_conquistado(camp_pos)  # 0.19: beneficio temporal y tienda del campamento
		musica = ""
		game.mapa.campamento = Vector2.INF
		aviso.emit("¡Campamento del escuadrón %s conquistado! (+%d)" % [camp["nombre"], dinero])
		Audio.sfx("ui_extra_jinglemission_completed")
		for n in _camp_nodos:
			var tw := create_tween()
			tw.tween_property(n, "modulate:a", 0.0, 1.5)
			tw.tween_callback(n.queue_free)
		_camp_nodos.clear()

func _iniciar_campamento() -> void:
	camp_estado = "combate"
	musica = "batalla_capilumen"
	aviso.emit("¡Campamento del escuadrón %s! El capitán %s y su escuadrón te desafían" % [camp["nombre"], camp["capitan"]])
	var eq: Array = camp.get("equipo", [])
	for i in eq.size():
		var id := str(eq[i]["id"])
		if id == "" or not Data.animon.has(id):
			id = game.waves.especie_aleatoria()
		var p: Vector2 = camp_pos + Vector2.RIGHT.rotated(TAU * i / maxf(1.0, eq.size())) * 120.0
		if game.mapa.activo:
			p = game.mapa.cercano_transitable(p)
		var clase := "jefe" if i == 0 else ("elite" if i <= 2 else "normal")
		var e = game.spawner.crear(id, game.waves.nivel_enemigo() + int(cfg("campamento_niveles_extra", 4)), p, clase)
		if e != null:
			_camp_seguidos.append(e)
