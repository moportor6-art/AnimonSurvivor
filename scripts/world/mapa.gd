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
## Sectores (0.14): distancia por pasos desde el inicio; se abren con el tiempo de partida
var dist: PackedInt32Array
var dist_max := 1
var sector := 0
var n_sectores := 1
var limite := 1 << 30
var _borde := PackedVector2Array()
var vista3d := false
var _alt: Image = null
var _alt_k := 0.0
var campamento := Vector2.INF  # 0.15: campamento de escuadrón Lumen (minimapa)

func cargar(id: String) -> void:
	for m in Data.mapas:
		if m["id"] == id:
			def = m
	if def.is_empty() or def.get("carpeta", "") == "":
		activo = false
		return
	# 1.14: calidad de mapas "alta" usa el horneado a 16 px/unidad si existe (assets/mapas_hd/<id>/)
	if Opciones.g("calidad_mapas") == "alta" and FileAccess.file_exists("res://assets/mapas_hd/%s/mapa.json" % id):
		def = def.duplicate()
		def["carpeta"] = "res://assets/mapas_hd/%s/" % id
	var dir: String = def["carpeta"]
	datos = JSON.parse_string(FileAccess.get_file_as_string(dir + "mapa.json"))
	cel_px = float(datos["cel"]) * float(datos["ppu"])
	tam = Vector2(float(datos["ancho"]), float(datos["alto"]))
	z_index = -2
	# 0.18: vista 3D (suelo horneado en oblicua) si el mapa la tiene y está activada
	vista3d = load("res://scripts/world/vista3d.gd").disponible(datos)
	var tes: Array = datos["vista3d"]["teselas"] if vista3d else datos["teselas"]
	var sprites := []
	for t in tes:
		var s := Sprite2D.new()
		s.texture = Data.tex(dir + t[0])
		s.centered = false
		s.position = Vector2(float(t[1]), float(t[2]))
		s.set_meta("sin_altura", true)
		add_child(s)
		sprites.append(s)
	if vista3d:
		load("res://scripts/world/suelo.gd").aplicar(self, sprites)  # 0.18.2: colores y agua del original
		var ia: Image = Data.tex(dir + str(datos["vista3d"]["alturas"])).get_image()
		ia.convert(Image.FORMAT_L8)
		_alt = ia
		_alt_k = float(datos["vista3d"]["cizalla"]) * float(datos["ppu"])
	var img: Image = Data.tex(dir + "colision.png").get_image()
	img.convert(Image.FORMAT_L8)
	rw = img.get_width()
	rh = img.get_height()
	rejilla = img.get_data()
	_mini = Data.tex(dir + "mini.jpg")
	activo = true

## 0.18: desplazamiento vertical en pantalla por la altura del suelo (vista 3D); 0 en 2D
func elevacion(p: Vector2) -> float:
	if _alt == null:
		return 0.0
	var V: Dictionary = datos["vista3d"]
	var x := clampi(int(p.x / tam.x * _alt.get_width()), 0, _alt.get_width() - 1)
	var y := clampi(int(p.y / tam.y * _alt.get_height()), 0, _alt.get_height() - 1)
	var h: float = float(V["h_min"]) + _alt.get_pixel(x, y).r * (float(V["h_max"]) - float(V["h_min"]))
	var c: float = float(V.get("corte", 1000.0))
	if h > c:
		h = c + (h - c) * float(V.get("pendiente", 1.0))
	return h * _alt_k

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
	var k := j * rw + i
	return rejilla[k] > 127 and (dist.is_empty() or dist[k] <= limite)

# ---------------------------------------------------------------- sectores
## Calcula la distancia a pie (BFS por celdas transitables) desde el inicio y abre el primer sector
func preparar_sectores(n: int) -> void:
	if not activo or n <= 1:
		return
	n_sectores = n
	dist = PackedInt32Array()
	dist.resize(rw * rh)
	dist.fill(1 << 30)
	var ini := inicio()
	var s := Vector2i(int(ini.x / cel_px), int(ini.y / cel_px))
	var cola := PackedInt32Array([s.y * rw + s.x])
	dist[s.y * rw + s.x] = 0
	var h := 0
	while h < cola.size():
		var k := cola[h]
		h += 1
		var d := dist[k] + 1
		var x := k % rw
		var y := k / rw
		for v in [k - 1 if x > 0 else -1, k + 1 if x < rw - 1 else -1, k - rw if y > 0 else -1, k + rw if y < rh - 1 else -1]:
			if v >= 0 and rejilla[v] > 127 and dist[v] > d:
				dist[v] = d
				cola.append(v)
	dist_max = max(1, dist[cola[cola.size() - 1]])
	abrir_sector(0)

func abrir_sector(i: int) -> void:
	sector = clampi(i, 0, n_sectores - 1)
	limite = (1 << 30) if sector >= n_sectores - 1 else int(dist_max * float(sector + 1) / n_sectores)
	_borde = PackedVector2Array()
	if limite < (1 << 30):
		for k in dist.size():
			if dist[k] <= limite and dist[k] > limite - 2:
				_borde.append(Vector2((k % rw + 0.5) * cel_px, (k / rw + 0.5) * cel_px))
	queue_redraw()

func _draw() -> void:
	if _borde.is_empty():
		return
	var c := Color(Config.g("progreso_mapa", "color_barrera", "66e6ff"))
	c.a = 0.55
	for p in _borde:
		draw_rect(Rect2(p - Vector2(cel_px, cel_px) * 0.5, Vector2(cel_px, cel_px)), c)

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
	for r in range(1, 200):
		for k in range(-r, r + 1):
			for q in [Vector2i(i0 + k, j0 - r), Vector2i(i0 + k, j0 + r), Vector2i(i0 - r, j0 + k), Vector2i(i0 + r, j0 + k)]:
				if q.x >= 0 and q.y >= 0 and q.x < rw and q.y < rh and rejilla[q.y * rw + q.x] > 127 and (dist.is_empty() or dist[q.y * rw + q.x] <= limite):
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

## Bloquea un círculo de la rejilla (troncos de los árboles originales)
func bloquear_circulo(c: Vector2, r: float) -> void:
	if not activo:
		return
	var i0 := int((c.x - r) / cel_px)
	var i1 := int((c.x + r) / cel_px)
	var j0 := int((c.y - r) / cel_px)
	var j1 := int((c.y + r) / cel_px)
	for j in range(max(0, j0), min(rh, j1 + 1)):
		for i in range(max(0, i0), min(rw, i1 + 1)):
			if Vector2((i + 0.5) * cel_px, (j + 0.5) * cel_px).distance_to(c) <= r:
				rejilla[j * rw + i] = 0

func limites() -> Rect2:
	return Rect2(Vector2.ZERO, tam)

# ---------------------------------------------------------------- fuentes e interactuables
## Fuentes de recuperación y props del Holoken con sus modelos originales pre-renderizados (0.14).
## Si la zona original tiene esos objetos (p. ej. cristales Anivis de la Zona 14), se usan sus posiciones.
func poblar(mundo: Node2D, originales: Array = []) -> void:
	if not activo:
		return
	var M := Config.seccion("mapa")
	var ini := inicio()
	var region: String = def.get("region", "centro")
	var fuente_tex := "res://assets/props/fuente_%s.png" % {"norte": "norte", "sur": "sur"}.get(region, "centro")
	for i in int(M["fuentes"]):
		var p := punto_en_anillo(ini, 250.0, 900.0) if i > 0 else cercano_transitable(ini + Vector2(140, 0))
		fuentes.append({"pos": p, "t": 0.0, "recarga": 0.0})
		_sprite(mundo, fuente_tex, p, float(M["tam_fuente"]), Color.WHITE)
	var props := {"cristal": "res://assets/props/cristal.png", "bomba": "res://assets/props/bomba.png", "ventilador": "res://assets/props/ventilador.png"}
	var tintes := {"cristal": Color(1, 1, 1), "bomba": Color.WHITE, "ventilador": Color.WHITE}
	for tipo in ["cristal", "bomba", "ventilador"]:
		var n_max := int(M[{"cristal": "cristales", "bomba": "bombas", "ventilador": "ventiladores"}[tipo]])
		var pos_orig: Array = originales.filter(func(o): return o["tipo"] == tipo).map(func(o): return Vector2(float(o["pos"][0]), float(o["pos"][1])))
		pos_orig.shuffle()
		for i in n_max:
			var p: Vector2 = cercano_transitable(pos_orig[i]) if i < pos_orig.size() else punto_aleatorio()
			var n := _sprite(mundo, props[tipo], p, float(M["tam_prop"]), tintes[tipo])
			interactuables.append({"tipo": tipo, "pos": p, "nodo": n, "vivo": true})

func _sprite(mundo: Node2D, ruta: String, p: Vector2, alto_px: float, col: Color) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Data.tex(ruta)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var t := s.texture.get_size()
	s.scale = Vector2.ONE * (alto_px / t.y)
	s.position = p
	s.offset = Vector2(0, -t.y * 0.45)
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
		# 0.19: los props de los eventos (candados, teletransportes) llevan su poder y avisan si no es el suyo
		if it.has("poder"):
			if poder == int(it["poder"]):
				interactuado.emit(it["tipo"], it["pos"])
			elif poder != 0:
				interactuado.emit(it["tipo"] + "_fallo", it["pos"])
			continue
		var ok: bool = (it["tipo"] == "cristal" and poder == 5) or (it["tipo"] == "bomba" and poder == 9) or (it["tipo"] == "ventilador" and poder == 3)
		if ok:
			it["vivo"] = it["tipo"] == "ventilador"
			if it["tipo"] != "ventilador":
				it["nodo"].queue_free()
			interactuado.emit(it["tipo"], it["pos"])
