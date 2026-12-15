extends SceneTree
## Pre-renderiza las mallas de las animaciones originales (Cylinder001, SM_VFX_Slash01, anillos, rocas…)
## a sprites PNG con su textura original (o la celda de su hoja de animación), en vista 3/4 del survivor.
var trabajos: Array = []
var i := 0
var vp: SubViewport
var cam: Camera3D
var mi: MeshInstance3D
var paso := 0
var salida := ""

func _initialize():
	var a := OS.get_cmdline_user_args()
	trabajos = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	salida = a[1]
	vp = SubViewport.new()
	vp.size = Vector2i(160, 160)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	mi = MeshInstance3D.new()
	vp.add_child(mi)

func obj(path: String) -> ArrayMesh:
	var vs := []
	var ts := []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in FileAccess.get_file_as_string(path).split("\n"):
		var p := l.strip_edges().split(" ", false)
		if p.is_empty(): continue
		if p[0] == "v": vs.append(Vector3(float(p[1]), float(p[2]), float(p[3])))
		elif p[0] == "vt": ts.append(Vector2(float(p[1]), 1.0 - float(p[2])))
		elif p[0] == "f":
			var idx := []
			for k in range(1, p.size()):
				var q := p[k].split("/")
				idx.append([int(q[0]) - 1, (int(q[1]) - 1) if q.size() > 1 and q[1] != "" else -1])
			for k in range(1, idx.size() - 1):
				for c in [idx[0], idx[k + 1], idx[k]]:
					if c[1] >= 0 and c[1] < ts.size(): st.set_uv(ts[c[1]])
					st.add_vertex(vs[c[0]])
	return st.commit()

func _process(_d):
	if i >= trabajos.size():
		quit()
		return false
	var t: Dictionary = trabajos[i]
	if paso == 0:
		var m := obj(t["obj"])
		mi.mesh = m
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if t.get("aditivo", false):
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		if t.get("tex", "") != "":
			var img := Image.load_from_file(t["tex"])
			mat.albedo_texture = ImageTexture.create_from_image(img)
			if t.has("celda"):
				var c: Array = t["celda"]  # [hf, vf, frame]
				var hf := int(c[0]); var vf := int(c[1]); var fr := int(c[2])
				mat.uv1_scale = Vector3(1.0 / hf, 1.0 / vf, 1)
				mat.uv1_offset = Vector3(float(fr % hf) / hf, float(fr / hf) / vf, 0)
		else:
			mat.albedo_color = Color(1, 1, 1, 0.9)
		mi.material_override = mat
		var aabb := m.get_aabb()
		mi.position = -aabb.get_center()
		var r: float = max(0.01, aabb.size.length() * 0.55)
		cam.size = r * 2.0
		# vista 3/4 como la cámara del survivor (desde arriba con inclinación)
		cam.position = Vector3(0, r * 2.2, r * 1.6)
		cam.look_at(Vector3.ZERO, Vector3.UP)
		paso = 1
	elif paso < 4:
		paso += 1
	else:
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var u := img.get_used_rect()
		if u.size.x > 2 and u.size.y > 2:
			img = img.get_region(u)
		img.save_png(salida + "/" + t["nombre"] + ".png")
		i += 1
		paso = 0
	return false
