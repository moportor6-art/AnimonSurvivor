extends RefCounted
## Vista 3D de los mapas (0.18, primera parte).
## Lo muy alto (torres) se comprime por encima de "corte" para no tapar media pantalla.
## El suelo se hornea con la malla 3D original en proyección oblicua (cámara cenital + cizalla: z' = z − y·k), así
## se ven los acantilados, puentes, farolas y rocas de lado como en LumenTale. La lógica sigue en 2D: cada cosa del
## mundo se dibuja desplazada hacia arriba según la altura del suelo bajo sus pies (alturas.png), con un shader de
## canvas_item heredado por todo el mundo. Opciones › Gráficos › Mapas en 3D.

const CODIGO := """shader_type canvas_item;
uniform sampler2D alturas : filter_linear;
uniform vec2 tam = vec2(1.0);
uniform float h_min = 0.0;
uniform float h_rango = 1.0;
uniform float desp = 0.0;
uniform bool por_vertice = false;
uniform float corte = 1000.0;
uniform float pendiente = 1.0;
uniform sampler2D oclusion : filter_nearest;
uniform bool ocluir = false;
uniform float margen = 48.0;
uniform vec4 silueta : source_color = vec4(0.3, 0.45, 0.8, 0.6);
varying vec2 wd;
varying float pie;
void vertex() {
	vec2 o = por_vertice ? (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy : MODEL_MATRIX[3].xy;
	float h = h_min + textureLod(alturas, clamp(o / tam, vec2(0.0), vec2(1.0)), 0.0).r * h_rango;
	h = h < corte ? h : corte + (h - corte) * pendiente;
	mat2 m = mat2(MODEL_MATRIX[0].xy, MODEL_MATRIX[1].xy);
	VERTEX += inverse(m) * vec2(0.0, -h * desp);
	wd = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	pie = MODEL_MATRIX[3].y;
}
void fragment() {
	// 0.18.2: si en este píxel se ve suelo de más al sur que los pies (acantilado, meseta), lo tapa: silueta
	if (ocluir) {
		vec2 e = texture(oclusion, clamp(wd / tam, vec2(0.0), vec2(1.0))).rg;
		float oz = (e.r * 65280.0 + e.g * 255.0) / 65535.0 * tam.y;
		if (oz > pie + margen) {
			COLOR.rgb = mix(COLOR.rgb, silueta.rgb, 0.65);
			COLOR.a *= silueta.a;
		}
	}
}
"""

static var _shader: Shader = null
static var _mv: ShaderMaterial = null

static func disponible(datos: Dictionary) -> bool:
	return datos.has("vista3d") and bool(Opciones.g("vista3d"))

static func material(mapa, por_vertice: bool) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODIGO
	var V: Dictionary = mapa.datos["vista3d"]
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("alturas", Data.tex(mapa.def["carpeta"] + str(V["alturas"])))
	m.set_shader_parameter("tam", mapa.tam)
	m.set_shader_parameter("h_min", float(V["h_min"]))
	m.set_shader_parameter("h_rango", float(V["h_max"]) - float(V["h_min"]))
	m.set_shader_parameter("desp", float(V["cizalla"]) * float(mapa.datos["ppu"]))
	m.set_shader_parameter("por_vertice", por_vertice)
	m.set_shader_parameter("corte", float(V.get("corte", 1000.0)))
	m.set_shader_parameter("pendiente", float(V.get("pendiente", 1.0)))
	return m

## Aplica la altura a todo lo que cuelga del mundo (también a lo que se cree después).
## ocluidos (0.18.2): nodos que se ven en silueta cuando un acantilado o una meseta de delante los tapa.
static func aplicar(mundo: Node2D, mapa, por_vertice: Array, ocluidos: Array = []) -> void:
	mundo.material = material(mapa, false)
	var ruta_o: String = mapa.def["carpeta"] + "oclusion.png"
	if ResourceLoader.exists(ruta_o):
		for n in ocluidos:
			if n == null:
				continue
			var mo := material(mapa, false)
			mo.set_shader_parameter("oclusion", Data.tex(ruta_o))
			mo.set_shader_parameter("ocluir", true)
			n.material = mo
			n.set_meta("vista3d", true)
	var mv := material(mapa, true)
	_mv = mv
	for n in por_vertice:
		if n != null:
			n.material = mv
			n.set_meta("vista3d", true)
	mapa.material = mv
	mapa.set_meta("vista3d", true)
	var f := func(n: Node): _configurar(n, mundo)
	for n in mundo.find_children("*", "CanvasItem", true, false):
		_configurar(n, mundo)
	mundo.get_tree().node_added.connect(f)

static func _configurar(n: Node, mundo: Node2D) -> void:
	if not (n is CanvasItem) or not is_instance_valid(mundo) or not mundo.is_ancestor_of(n):
		return
	var c := n as CanvasItem
	if c.has_meta("vista3d") or c.has_meta("sin_altura") or c.material != null:
		return
	# las partículas que emiten en coordenadas globales no tienen un origen útil: altura por vértice
	if (c is CPUParticles2D and not (c as CPUParticles2D).local_coords) or (c is GPUParticles2D and not (c as GPUParticles2D).local_coords):
		c.material = _mv
		return
	c.use_parent_material = true
