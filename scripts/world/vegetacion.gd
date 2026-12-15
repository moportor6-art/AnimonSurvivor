extends Node2D
## Vegetación original de cada zona (0.14):
## - Hierba, flores y trigo de los detalles del Terrain original (cobertura por parche, texturas originales
##   T_Bush_Grass_*, T_Flowers_*, T_Grano_*), dibujados con MultiMesh (miles de matas sin coste).
## - Árboles del TreeVertexSpawner original (pinos, palmeras) en sus posiciones reales, pre-renderizados desde
##   su malla 3D. Se ordenan en profundidad con Trey y se vuelven transparentes cuando lo tapan.
## Densidad configurable (Opciones › Gráficos › Vegetación) y escalas en balance.json > vegetacion.

var mapa = null
var tamer = null
var arboles: Array = []   # Sprite2D
var _sombras: Array = []  # 0.18.2: sombra suave de cada árbol (x, y, radio)
var _t := 0.0

func cargar(p_mapa, mundo: Node2D, p_tamer) -> void:
	mapa = p_mapa
	tamer = p_tamer
	if mapa == null or not mapa.activo:
		return
	var dir: String = mapa.def["carpeta"]
	if not FileAccess.file_exists(dir + "vegetacion.json"):
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "vegetacion.json"))
	var V := Config.seccion("vegetacion")
	var dens: float = {"alta": 1.0, "media": 0.6, "baja": 0.3, "no": 0.0}.get(str(Opciones.g("vegetacion")), 1.0)
	var ppu := float(mapa.datos["ppu"])
	z_index = 0  # 0.18.2: con -1 quedaba debajo de las teselas del suelo (el mapa ya está en -2) y no se veía
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# 0.18.2: en la vista 3D las matas toman el verde de la zona y se oscurecen hacia la base, como en el original
	var tinte := Color(1, 1, 1)
	if mapa.vista3d:
		tinte = load("res://scripts/world/suelo.gd").color_verde(mapa)
	# hierba y flores
	if dens > 0.0:
		for tx in d["detalles"]:
			var tex: Texture2D = Data.tex(dir + "veg/%s.png" % tx)
			if tex == null:
				continue
			var es_hierba: bool = mapa.vista3d and (tx.begins_with("T_Bush") or tx.contains("Grass"))
			if es_hierba:
				tex = _base_oscura(tex, float(V.get("hierba_base", 0.55)))
			var lista: Array = d["detalles"][tx]
			var sel := []
			for it in lista:
				if rng.randf() <= dens * float(V["densidad"]):
					sel.append(it)
			if sel.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_2D
			mm.use_colors = true
			var q := QuadMesh.new()
			q.size = Vector2(1, 1)
			mm.mesh = q
			mm.instance_count = sel.size()
			var esc := float(V["escala_hierba"])
			for i in sel.size():
				var it: Array = sel[i]
				var alto: float = float(it[2]) * ppu * esc
				var ancho: float = float(it[3]) * ppu * esc * float(tex.get_width()) / max(1.0, float(tex.get_height())) * float(V.get("hierba_ancho", 1.0))
				var xf := Transform2D(0.0, Vector2(ancho * (1.0 if rng.randf() < 0.5 else -1.0), -alto), 0.0, Vector2(float(it[0]), float(it[1]) - alto * 0.5))
				mm.set_instance_transform_2d(i, xf)
				var v := rng.randf_range(0.9, 1.08)
				var c := Color(float(it[4]), float(it[5]), float(it[6])) * v if it.size() >= 7 else Color(v, v, v)
				if es_hierba:
					c = c * tinte * float(V.get("hierba_brillo", 1.15))
				c.a = 1.0
				mm.set_instance_color(i, c)
			var mi := MultiMeshInstance2D.new()
			mi.multimesh = mm
			mi.texture = tex
			add_child(mi)
	# árboles
	var ea := float(V["escala_arboles"])
	for k in d["arboles"]:
		var tex: Texture2D = Data.tex(dir + "veg/%s.png" % k)
		if tex == null:
			continue
		var alto_u := float(d["arbol_tam"][k][0])
		for it in d["arboles"][k]:
			var s := Sprite2D.new()
			s.texture = tex
			s.centered = false
			s.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height() * 0.97)
			var e: float = alto_u * float(it[2]) * ppu * ea / float(tex.get_height())
			s.scale = Vector2(e * (1.0 if rng.randf() < 0.5 else -1.0), e)
			s.position = Vector2(float(it[0]), float(it[1]))
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			mundo.add_child(s)
			arboles.append(s)
			_sombras.append(Vector3(s.position.x, s.position.y, tex.get_width() * e * 0.42))
			mapa.bloquear_circulo(s.position, float(V["tronco_radio"]) * ppu)

## 0.18.2: sombras suaves de los árboles en el suelo, hacia arriba a la izquierda como en el original
func _draw() -> void:
	var a := float(Config.g("vegetacion", "sombra_alfa", 0.22))
	for v in _sombras:
		var c := Vector2(v.x - v.z * 0.35, v.y - v.z * 0.12)
		draw_set_transform(c, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, v.z, Color(0.02, 0.08, 0.02, a * 0.6))
		draw_circle(Vector2.ZERO, v.z * 0.7, Color(0.02, 0.08, 0.02, a * 0.5))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## 0.18.2: copia de la textura de la mata más oscura hacia la base (las matas del original tienen sombra abajo)
static func _base_oscura(tex: Texture2D, base: float) -> Texture2D:
	var im := tex.get_image()
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	var h := im.get_height()
	for y in h:
		var k := lerpf(1.08, base, pow(float(y) / float(max(1, h - 1)), 1.3))
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			im.set_pixel(x, y, Color(c.r * k, c.g * k, c.b * k, c.a))
	return ImageTexture.create_from_image(im)

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or tamer == null or arboles.is_empty():
		return
	_t = 0.1
	var p: Vector2 = tamer.global_position
	for s in arboles:
		var r: Rect2 = Rect2(s.position + s.offset * s.scale.abs(), s.texture.get_size() * s.scale.abs())
		var tapa: bool = p.y < s.position.y and r.grow(-10).has_point(p + Vector2(0, -20))
		var obj := 0.45 if tapa else 1.0
		s.modulate.a = lerp(s.modulate.a, obj, 0.5)
