extends Node2D
## Mapas originales horneados (0.11): zonas de las rutas de LumenTale pasadas de 3D a 2D (vista cenital) con sus
## colisiones (rejilla transitable de 0.5 unidades: acantilados, agua, muros, árboles y rocas originales).
## También: fuentes de descanso y objetos que se activan con los poderes del Holoken (cristales de anivita con
## Roca, bombas frutales con Fuego y ventiladores de Aura), como en el original.

signal interactuado(tipo: String, pos: Vector2)

var def := {}
var datos := {}
var activo := false
var cel_px := 12.0
var rejilla: PackedByteArray
var rw := 0
var rh := 0
var tam := Vector2.ZERO
var fuentes: Array = []      # {pos, recarga, t}
var interactuables: Array = []  # {tipo, pos, nodo, vivo}
var _mini: Texture2D

func cargar(id: String) -> void:
	for m in Data.mapas:
		if m["id"] == id:
			def = m
	if def.is_empty() or def.get("carpeta", "") == "":
		activo = false
		return
	var dir: String = def["carpeta"]
	datos = JSON.parse_string(FileAccess.get_file_as_string(dir + "mapa.json"))
	cel_px = float(datos["cel"]) * float(datos["ppu"])
	tam = Vector2(float(datos["ancho"]), float(datos["alto"]))
	z_index = -2
	for t in datos["teselas"]:
		var s := Sprite2D.new()
		s.texture = Data.tex(dir + t[0])
		s.centered = false
		s.position = Vector2(float(t[1]), float(t[2]))
		add_child(s)
	var img: Image = Data.tex(dir + "colision.png").get_image()
	img.convert(Image.FORMAT_L8)
	rw = img.get_width()
	rh = img.get_height()
	rejilla = img.get_data()
	_mini = Data.tex(dir + "mini.jpg")
	activo = true

func minimapa() -> Texture2D:
	return _mini

func inicio() -> Vector2:
	return Vector2(float(datos["inicio"][0]), float(datos["inicio"][1])) if activo else Vector2.ZERO

func transitable(p: Vector2) -> bool:
	if not activo:
		return true
	var i := int(p.x / cel_px)
	var j := int(p.y / cel_px)
	if i < 0 or j < 0 or i >= rw or j >= rh:
		return false
	return rejilla[j * rw + i] > 127

## Movimiento con deslizamiento por las paredes
func mover(desde: Vector2, hasta: Vector2) -> Vector2:
	if not activo or transitable(hasta):
		return hasta
	var sx := Vector2(hasta.x, desde.y)
	if transitable(sx):
		return sx
	var sy := Vector2(desde.x, hasta.y)
	if transitable(sy):
		return sy
	return desde if transitable(desde) else cercano_transitable(desde)

## Punto transitable más cercano (búsqueda en espiral por celdas)
func cercano_transitable(p: Vector2) -> Vector2:
	if not activo or transitable(p):
		return p
	var i0 := int(p.x / cel_px)
	var j0 := int(p.y / cel_px)
	for r in range(1, 60):
		for k in range(-r, r + 1):
			for q in [Vector2i(i0 + k, j0 - r), Vector2i(i0 + k, j0 + r), Vector2i(i0 - r, j0 + k), Vector2i(i0 + r, j0 + k)]:
				if q.x >= 0 and q.y >= 0 and q.x < rw and q.y < rh and rejilla[q.y * rw + q.x] > 127:
					return Vector2((q.x + 0.5) * cel_px, (q.y + 0.5) * cel_px)
	return inicio()

## Punto transitable a cierta distancia de un centro (para apariciones)
func punto_en_anillo(centro: Vector2, r_min: float, r_max: float) -> Vector2:
	for intento in 24:
		var p := centro + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(r_min, r_max)
		if transitable(p):
			return p
	return cercano_transitable(centro + Vector2.RIGHT.rotated(randf() * TAU) * r_max)

func punto_aleatorio() -> Vector2:
	for intento in 200:
		var p := Vector2(randf() * tam.x, randf() * tam.y)
		if transitable(p):
			return p
	return inicio()

func limites() -> Rect2:
	return Rect2(Vector2.ZERO, tam)

# ---------------------------------------------------------------- fuentes e interactuables
func poblar(mundo: Node2D) -> void:
	if not activo:
		return
	var M := Config.seccion("mapa")
	var ini := inicio()
	for i in int(M["fuentes"]):
		var p := punto_en_anillo(ini, 250.0, 900.0) if i > 0 else cercano_transitable(ini + Vector2(140, 0))
		fuentes.append({"pos": p, "t": 0.0, "recarga": 0.0})
		_sprite(mundo, "res://assets/ui/mapa/fuente_b.png", p, 1.0, Color(0.55, 0.9, 1.0, 0.9))
	for par in [["cristal", int(M["cristales"]), "res://assets/items/obj/anivite.png"], ["bomba", int(M["bombas"]), "res://assets/items/obj/pirite_ardente.png"], ["ventilador", int(M["ventiladores"]), "res://assets/ui/tipos/3.png"]]:
		for i in par[1]:
			var p := punto_aleatorio()
			var n := _sprite(mundo, par[2], p, 0.5, Color.WHITE)
			interactuables.append({"tipo": par[0], "pos": p, "nodo": n, "vivo": true})

func _sprite(mundo: Node2D, ruta: String, p: Vector2, esc: float, col: Color) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Data.tex(ruta)
	var t := s.texture.get_size()
	s.scale = Vector2.ONE * (40.0 / max(t.x, t.y)) * esc
	s.position = p
	s.offset = Vector2(0, -t.y * 0.4)
	s.modulate = col
	mundo.add_child(s)
	return s

## Fuentes: curan al equipo un rato y luego se recargan
func actualizar_fuentes(delta: float, tamer, companions) -> void:
	var M := Config.seccion("mapa")
	for f in fuentes:
		f["recarga"] = max(0.0, float(f["recarga"]) - delta)
		if f["t"] > 0.0:
			f["t"] -= delta
			tamer.curar(tamer.pv_max * float(M["fuente_cura_pct"]) * delta)
			for m in companions.activos():
				m.curar(m.pv_max * float(M["fuente_cura_pct"]) * delta)
			if f["t"] <= 0.0:
				f["recarga"] = float(M["fuente_recarga"])
		elif f["recarga"] <= 0.0 and tamer.global_position.distance_to(f["pos"]) < float(M["fuente_radio"]):
			f["t"] = float(M["fuente_seg"])
			interactuado.emit("fuente", f["pos"])

## El Holoken golpea un interactuable con su poder actual (tipo del poder: 5 Roca, 9 Fuego, 3 Aura)
func golpe_holoken(pos: Vector2, radio: float, poder: int) -> void:
	for it in interactuables:
		if not it["vivo"] or it["pos"].distance_to(pos) > radio + 20.0:
			continue
		var ok: bool = (it["tipo"] == "cristal" and poder == 5) or (it["tipo"] == "bomba" and poder == 9) or (it["tipo"] == "ventilador" and poder == 3)
		if ok:
			it["vivo"] = it["tipo"] == "ventilador"
			if it["tipo"] != "ventilador":
				it["nodo"].queue_free()
			interactuado.emit(it["tipo"], it["pos"])
