extends SceneTree
## Hornea un glTF de mapa a una imagen cenital ortográfica.
## args: --gltf ruta --out png --x0 --z0 --x1 --z1 --ppu px_por_unidad --tile px
var args := {}
var vp: SubViewport
var cam: Camera3D
var tiles := []
var ti := 0
var esperar := 0
var img: Image
func _initialize():
	var a := OS.get_cmdline_user_args()
	for i in range(0, a.size(), 2):
		args[a[i].trim_prefix("--")] = a[i + 1]
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var err := doc.append_from_file(args["gltf"], st)
	if err != OK:
		print("ERROR gltf ", err); quit(1); return
	var escena := doc.generate_scene(st)
	vp = SubViewport.new()
	var T := int(args["tile"])
	vp.size = Vector2i(T, T)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_DISABLED if args.get("modo", "") == "altura" else Viewport.MSAA_4X
	root.add_child(vp)
	vp.add_child(escena)
	# 0.18: proyección oblicua (vista 3D): z' = z - y * cizalla; la cámara sigue siendo cenital
	if args.has("cizalla"):
		var t := float(args["cizalla"])
		var S := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, -t), Vector3(0, 0, 1)), Vector3.ZERO)
		pass
	if args.get("modo", "") == "altura":
		_modo_altura(escena)
	elif args.has("mats"):
		_materiales_originales(escena)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = float(args.get("ambiente", "0.75"))
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment = e
	vp.add_child(env)
	vp.transparent_bg = true
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-62, 35, 0)
	sol.light_energy = float(args.get("sol", "0.55"))
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 400.0
	vp.add_child(sol)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var ppu := float(args["ppu"])
	cam.size = T / ppu
	cam.near = 0.5
	cam.far = 2000.0
	vp.add_child(cam)
	var x0 := float(args["x0"]); var z0 := float(args["z0"]); var x1 := float(args["x1"]); var z1 := float(args["z1"])
	var W := int(ceil((x1 - x0) * ppu)); var H := int(ceil((z1 - z0) * ppu))
	img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	var paso := T / ppu
	var z := z0
	var ty := 0
	while z < z1:
		var x := x0
		var tx := 0
		while x < x1:
			tiles.append([x + paso / 2.0, z + paso / 2.0, tx * T, ty * T])
			x += paso; tx += 1
		z += paso; ty += 1
	print("tiles ", tiles.size(), " imagen ", W, "x", H)
## Pasada de alturas: cada píxel guarda la altura del mundo (R+G, 16 bits) y si es agua (B)
func _modo_altura(n: Node) -> void:
	var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode unshaded, cull_disabled; uniform float agua = 0.0; varying float h; void vertex(){ h = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; } void fragment(){ float v = clamp((h + 100.0) / 200.0, 0.0, 1.0) * 65535.0; vec3 c = vec3(floor(v / 256.0) / 255.0, mod(v, 256.0) / 255.0, agua); ALBEDO = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }"
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(i)
			var nombre := mt.resource_name if mt else ""
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("agua", 1.0 if ("Water" in nombre or "Acqua" in nombre or "Sea" in nombre) else 0.0)
			mi.set_surface_override_material(i, sm)

const COMUN := "shader_type spatial; render_mode unshaded, cull_disabled, depth_draw_opaque; varying vec3 wp; void vertex(){ vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wp = w; float f = w.y < CORTE ? w.y : CORTE + (w.y - CORTE) * PEND; w.z -= f * CIZ; VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; } float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); } float noise(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); } vec3 normal_mundo(){ return normalize(cross(dFdx(wp), dFdy(wp))); } float luz(vec3 n){ vec3 L = normalize(vec3(-0.4, 0.85, 0.35)); float k = 0.74 + 0.36 * max(dot(n * sign(n.y + 0.0001), L), 0.0); return k * mix(LADO, 1.0, smoothstep(0.35, 0.75, abs(n.y))); }"
const TRIPLANAR := "uniform sampler2D ta : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D tb : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D tc : source_color, filter_linear_mipmap, repeat_enable; uniform vec4 ca = vec4(1.0); uniform vec4 cb = vec4(1.0); uniform vec4 cc = vec4(1.0); uniform float esc = 0.2; uniform float esc_c = 0.12; uniform float mult = 1.0; uniform float tiene_c = 1.0; void fragment(){ vec3 n = normal_mundo(); float top = smoothstep(0.5, 0.8, abs(n.y)); vec3 A = texture(ta, wp.xz * esc).rgb * ca.rgb; vec3 B = texture(tb, wp.xz * esc).rgb * cb.rgb; float k = smoothstep(0.3, 0.7, noise(wp.xz * 0.035) * 0.75 + noise(wp.xz * 0.14) * 0.25); vec3 topc = mix(A, B, k); vec3 w = abs(n); w /= (w.x + w.y + w.z); vec3 C = (texture(tc, wp.zy * esc_c).rgb * w.x + texture(tc, wp.xz * esc_c).rgb * w.y + texture(tc, wp.xy * esc_c).rgb * w.z) * cc.rgb; vec3 col = mix(mix(topc * 0.7, C, tiene_c), topc, top) * mult; ALBEDO = col * luz(n); }"
const CAMINO := "uniform sampler2D ta : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D tb : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D tt : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D tm : filter_linear_mipmap, repeat_enable; uniform vec2 tt_tile = vec2(1.0); uniform float esc = 0.2; uniform float mult = 1.0; void fragment(){ vec3 n = normal_mundo(); vec3 A = texture(ta, wp.xz * esc).rgb; vec3 B = texture(tb, wp.xz * esc).rgb; float k = smoothstep(0.3, 0.7, noise(wp.xz * 0.035)); vec3 g = mix(A, B, k); vec3 t = texture(tt, wp.xz * 0.18 * tt_tile).rgb; float m = texture(tm, UV).r; ALBEDO = mix(t, g, m) * mult * luz(n); }"
const BORDE := "uniform sampler2D ta : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D tb : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D tm : filter_linear_mipmap, repeat_enable; uniform vec4 ca = vec4(1.0); uniform vec4 cb = vec4(1.0); uniform float esc = 0.2; uniform float mult = 1.0; void fragment(){ vec3 n = normal_mundo(); vec3 A = texture(ta, wp.xz * esc).rgb * ca.rgb; vec3 B = texture(tb, wp.xz * esc).rgb * cb.rgb; float k = smoothstep(0.3, 0.7, noise(wp.xz * 0.035)); float m = texture(tm, UV).r; if (m < 0.35) { discard; } ALBEDO = mix(A, B, k) * mult * luz(n); }"
const BASICO := "uniform sampler2D tx : source_color, filter_linear_mipmap, repeat_enable; uniform vec4 col = vec4(1.0); uniform float mult = 1.0; uniform vec4 uvt = vec4(1.0, 1.0, 0.0, 0.0); void fragment(){ vec4 c = texture(tx, UV * uvt.xy + uvt.zw); if (c.a < 0.4) { discard; } ALBEDO = c.rgb * col.rgb * mult * luz(normal_mundo()); }"
const AGUA := "void fragment(){ float n = noise(wp.xz * 0.05) * 0.7 + noise(wp.xz * 0.21) * 0.3; float o = smoothstep(0.55, 0.75, noise(wp.xz * 0.35 + vec2(3.0, 7.0))) * 0.18; vec3 c = mix(vec3(0.22, 0.48, 0.8), vec3(0.38, 0.68, 0.94), n); ALBEDO = mix(c, vec3(0.8, 0.92, 1.0), o); }"
var _shaders := {}
var _texs := {}
func _sh(cod: String) -> Shader:
	if not _shaders.has(cod):
		var s := Shader.new()
		s.code = (COMUN + cod).replace("CIZ", "%.4f" % float(args.get("cizalla", "0.0"))).replace("LADO", "%.4f" % float(args.get("lado", "1.0"))).replace("CORTE", "%.4f" % float(args.get("corte", "1000.0"))).replace("PEND", "%.4f" % float(args.get("pend", "1.0")))
		_shaders[cod] = s
	return _shaders[cod]
func _tex(dir: String, f: String) -> Texture2D:
	if f == "":
		return null
	if not _texs.has(f):
		var im := Image.load_from_file(dir + "/" + f)
		im.generate_mipmaps()
		_texs[f] = ImageTexture.create_from_image(im)
	return _texs[f]
## Textura en escala de grises (hierba que el shader original tiñe con _Grass_Color)
func _gris(dir: String, f: String) -> bool:
	if f == "":
		return false
	var im := Image.load_from_file(dir + "/" + f)
	var sat := 0.0
	for k in 64:
		var c := im.get_pixel((k * 37) % im.get_width(), (k * 53) % im.get_height())
		sat += max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b))
	return sat / 64.0 < 0.06
func _c(info: Dictionary, k: String, def := Color.WHITE) -> Color:
	var v = info["colores"].get(k, null)
	return Color(v[0], v[1], v[2], 1.0) if v != null else def
## Reconstruye a mano los shaders originales (triplanar de acantilados, caminos, bordes y básico) desde materiales.json
func _materiales_originales(n: Node) -> void:
	var dir: String = args["mats"]
	var M: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/materiales.json"))
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(i)
			var nombre := mt.resource_name if mt else ""
			if not M.has(nombre):
				_basico_desde(mi, i, mt)
				continue
			var info: Dictionary = M[nombre]
			var dbg := OS.get_environment("DBGMAT")
			if OS.get_environment("DBGALL") != "":
				var hh := float(abs(nombre.hash()) % 360) / 360.0
				var dm2 := StandardMaterial3D.new()
				dm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				dm2.albedo_color = Color.from_hsv(hh, 1.0, 1.0)
				mi.set_surface_override_material(i, dm2)
				print("MATHUE ", nombre, " ", int(hh * 360))
				continue
			if dbg != "":
				for par in dbg.split(";"):
					var kv := par.split(":")
					if kv[0] == nombre:
						var dm := StandardMaterial3D.new()
						dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
						dm.albedo_color = Color(kv[1])
						mi.set_surface_override_material(i, dm)
				if mi.get_surface_override_material(i) != null:
					continue
			var sh: String = info["shader"]
			var T: Dictionary = info["tex"]
			var F: Dictionary = info["floats"]
			var sm := ShaderMaterial.new()
			var mult := float(F.get("_Color_Multi", 1.0))
			if "Water" in sh or "Water" in nombre and not "Vegetation" in nombre:
				sm.shader = _sh(AGUA)
				sm.set_shader_parameter("mult", 1.0)
				mi.set_surface_override_material(i, sm)
				continue
			if ("TriPlanar" in sh or "CliffEnvironment" in sh) and not "Road" in sh and T.has("_Tex_A"):
				sm.shader = _sh(TRIPLANAR)
				sm.set_shader_parameter("ta", _tex(dir, T.get("_Tex_A", "")))
				sm.set_shader_parameter("tb", _tex(dir, T.get("_Tex_B", T.get("_Tex_A", ""))))
				sm.set_shader_parameter("tc", _tex(dir, T.get("_Tex_C", T.get("_Tex_A", ""))))
				sm.set_shader_parameter("tiene_c", 1.0 if T.has("_Tex_C") else 0.0)
				var g := _c(info, "_Grass_Color", Color(0, 0, 0))
				if g.r + g.g + g.b > 0.1 and _gris(dir, T.get("_Tex_A", "")):
					# hierba en gris teñida con el color de hierba del material original
					sm.set_shader_parameter("ca", g.lerp(Color(0.75, 0.85, 0.45), 0.45) * 1.15)
					sm.set_shader_parameter("cb", g.lerp(Color(0.85, 0.85, 0.4), 0.5) * 1.15)
				else:
					sm.set_shader_parameter("ca", _c(info, "_Tex_A_Color"))
					sm.set_shader_parameter("cb", _c(info, "_Tex_B_Color"))
				sm.set_shader_parameter("cc", _c(info, "_Tex_C_Color"))
				sm.set_shader_parameter("esc", float(F.get("_Tex_A_B_Scale", F.get("_Texture_Scale", 0.18))))
			elif "Road" in sh and T.has("_Terrain"):
				sm.shader = _sh(CAMINO)
				sm.set_shader_parameter("ta", _tex(dir, T.get("_Tex_A", "")))
				sm.set_shader_parameter("tb", _tex(dir, T.get("_Tex_B", T.get("_Tex_A", ""))))
				sm.set_shader_parameter("tt", _tex(dir, T["_Terrain"]))
				sm.set_shader_parameter("tm", _tex(dir, T.get("_Transition_Mask", "")))
				var tt = info["colores"].get("_Terrain_Tile", [1, 1, 0, 0])
				sm.set_shader_parameter("tt_tile", Vector2(abs(tt[0]) * 2.0, abs(tt[1]) * 2.0))
			elif "EnviTriplanar" in sh and T.has("_Main_Tex"):
				# 1.12: montañas/rocas originales (SG_EnviTriplanar): lados con _Main_Tex, parte alta con _Top_Tex_A/B y sus colores
				sm.shader = _sh(TRIPLANAR)
				sm.set_shader_parameter("ta", _tex(dir, T.get("_Top_Tex_A", T["_Main_Tex"])))
				sm.set_shader_parameter("tb", _tex(dir, T.get("_Top_Tex_B", T["_Main_Tex"])))
				sm.set_shader_parameter("tc", _tex(dir, T["_Main_Tex"]))
				sm.set_shader_parameter("tiene_c", 1.0)
				sm.set_shader_parameter("ca", _c(info, "_Color_Top_Tex_A") * 0.8)
				sm.set_shader_parameter("cb", _c(info, "_Color_Top_Tex_B") * 0.8)
				sm.set_shader_parameter("cc", _c(info, "_Color_Main_Tex") * 1.1)
				sm.set_shader_parameter("esc", 0.06)
				sm.set_shader_parameter("esc_c", 0.05)
			elif "Bordino" in sh and T.has("_Tex_A"):
				sm.shader = _sh(BORDE)
				sm.set_shader_parameter("ta", _tex(dir, T["_Tex_A"]))
				sm.set_shader_parameter("tb", _tex(dir, T.get("_Tex_B", T["_Tex_A"])))
				sm.set_shader_parameter("tm", _tex(dir, T.get("_Transition_Mask", "")))
				var g := _c(info, "_Grass_Color", Color(0, 0, 0))
				if g.r + g.g + g.b > 0.1 and _gris(dir, T.get("_Tex_A", "")):
					# hierba en gris teñida con el color de hierba del material original
					sm.set_shader_parameter("ca", g.lerp(Color(0.75, 0.85, 0.45), 0.45) * 1.15)
					sm.set_shader_parameter("cb", g.lerp(Color(0.85, 0.85, 0.4), 0.5) * 1.15)
				else:
					sm.set_shader_parameter("ca", _c(info, "_Tex_A_Color"))
					sm.set_shader_parameter("cb", _c(info, "_Tex_B_Color"))
				sm.set_shader_parameter("esc", float(F.get("_Tex_A_B_Scale", F.get("_Texture_Scale", 0.18))))
			else:
				var f := ""
				var uvt := Vector4(1, 1, 0, 0)
				for k in ["_MainTex", "_BaseMap", "_Texture2D", "_Tex_A", "_FoliageTex", "_TextureSample"]:
					if T.has(k):
						f = T[k]
						var e: Array = info["esc"][k]
						uvt = Vector4(e[0], e[1], e[2], e[3])
						break
				if f == "":
					_basico_desde(mi, i, mt)
					continue
				sm.shader = _sh(BASICO)
				sm.set_shader_parameter("tx", _tex(dir, f))
				sm.set_shader_parameter("uvt", uvt)
				var col := _c(info, "_BaseColor")
				if info["colores"].has("_Color") and not info["colores"].has("_BaseColor"):
					col = _c(info, "_Color")
				sm.set_shader_parameter("col", col)
			sm.set_shader_parameter("mult", mult)
			mi.set_surface_override_material(i, sm)

## Materiales sin equivalente: su color/textura base con el shader básico (así también se cizallan)
var _blanca: Texture2D = null
func _basico_desde(mi: MeshInstance3D, i: int, mt: Material) -> void:
	if not args.has("cizalla"):
		return
	var sm := ShaderMaterial.new()
	sm.shader = _sh(BASICO)
	var tx: Texture2D = null
	var col := Color.WHITE
	if mt is BaseMaterial3D:
		tx = (mt as BaseMaterial3D).albedo_texture
		col = (mt as BaseMaterial3D).albedo_color
	if tx == null:
		if _blanca == null:
			var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
			im.fill(Color.WHITE)
			_blanca = ImageTexture.create_from_image(im)
		tx = _blanca
	sm.set_shader_parameter("tx", tx)
	sm.set_shader_parameter("col", col)
	sm.set_shader_parameter("mult", 1.0)
	mi.set_surface_override_material(i, sm)

func _process(_d):
	if ti >= tiles.size():
		img.save_png(args["out"])
		print("OK ", args["out"])
		quit()
		return false
	var t: Array = tiles[ti]
	if esperar == 0:
		# cámara arriba mirando hacia abajo: pantalla x = +X, pantalla y = +Z
		cam.global_transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(t[0], 300.0, t[1]))
		esperar = 3
		return false
	esperar -= 1
	if esperar == 0:
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		img.blit_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(t[2], t[3]))
		ti += 1
	return false
