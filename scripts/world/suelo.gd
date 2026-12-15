extends RefCounted
## Suelo con el aspecto del original (0.18.2), sobre las teselas horneadas en 3D:
## - Colores de LumenTale: el horneado sale muy claro (verde lima); la hierba se lleva al verde de cada zona
##   (data/mapas.json > suelo > verde, multiplicador sobre el horneado) con manchas suaves, y el resto se oscurece
##   un poco (suelo > exposicion).
## - Agua animada: azul oscuro con ondas, cáusticas, destellos y espuma blanca en la orilla. Dónde hay agua lo dice
##   assets/mapas/<zona>/agua.png (tools/hornear/agua_mascara.py).
## Por defecto en balance.json > suelo; cada zona puede cambiarlo en data/mapas.json > suelo.

const CODIGO := """shader_type canvas_item;
uniform sampler2D agua : filter_linear;
uniform bool hay_agua = false;
uniform vec2 tam = vec2(1.0);
uniform vec3 verde = vec3(0.45, 0.55, 0.2);
uniform float exposicion = 0.92;
uniform float manchas = 0.22;
uniform vec3 agua_hondo : source_color = vec3(0.07, 0.17, 0.3);
uniform vec3 agua_claro : source_color = vec3(0.13, 0.3, 0.46);
uniform float espuma = 1.0;
varying vec2 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// hierba: cuánto de verde tiene el píxel horneado
	float gw = clamp((c.g - max(c.r, c.b)) * 4.0 - 0.1, 0.0, 1.0) * smoothstep(0.25, 0.4, c.g - c.b);  // el turquesa no
	float v = 1.0 + manchas * ((ruido(wp * 0.004) - 0.5) * 1.4 + (ruido(wp * 0.017) - 0.5) * 0.6);
	vec3 col = mix(c.rgb * exposicion, c.rgb * verde * v, gw);
	if (hay_agua) {
		vec2 m = texture(agua, wp / tam).rg;
		if (m.r > 0.02) {
			float t = TIME;
			float o = ruido(wp * 0.006 + vec2(t * 0.03, t * 0.017)) * 0.6 + ruido(wp * 0.02 - vec2(t * 0.05, t * 0.02)) * 0.4;
			vec3 w = mix(agua_hondo, agua_claro, o);
			// cáusticas: líneas finas que se mueven
			float ca = abs(ruido(wp * 0.035 + vec2(t * 0.12, -t * 0.08)) - ruido(wp * 0.031 - vec2(t * 0.1, t * 0.06)));
			w += vec3(0.1, 0.16, 0.2) * smoothstep(0.06, 0.0, ca) * 0.6;
			// destellos que parpadean
			vec2 cel = floor(wp / 46.0);
			float h = hash(cel);
			float brillo = step(0.93, h) * pow(max(0.0, sin(t * (1.5 + h * 2.0) + h * 40.0)), 12.0);
			vec2 cen = (cel + 0.5 + (vec2(hash(cel + 3.1), hash(cel + 7.7)) - 0.5) * 0.6) * 46.0;
			w += vec3(1.0) * brillo * smoothstep(4.0, 0.0, length(wp - cen));
			// espuma: franja dentada en la orilla que va y viene
			// (r - g) vale ~0,5 justo en la orilla y baja hacia dentro del agua
			float borde = m.r - m.g + (ruido(wp * 0.08 + vec2(t * 0.25, 0.0)) - 0.5) * 0.08;
			float f = smoothstep(0.33, 0.38, borde);
			// segunda línea más fina que va y viene
			float ola = 0.22 + 0.04 * sin(t * 1.4 + ruido(wp * 0.01) * 6.0);
			f = max(f, smoothstep(0.015, 0.0, abs(borde - ola)) * 0.7);
			f *= espuma;
			w = mix(w, vec3(0.93, 0.97, 1.0), f);
			col = mix(col, w, smoothstep(0.35, 0.6, m.r));
		}
	}
	COLOR = vec4(col, c.a);
}
"""

static var _shader: Shader = null

## Aplica el material a las teselas del suelo del mapa (solo en la vista 3D)
static func aplicar(mapa, teselas: Array) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODIGO
	var S := ajustes(mapa)
	var m := ShaderMaterial.new()
	m.shader = _shader
	var ruta: String = mapa.def["carpeta"] + "agua.png"
	if ResourceLoader.exists(ruta) or FileAccess.file_exists(ruta):
		m.set_shader_parameter("agua", Data.tex(ruta))
		m.set_shader_parameter("hay_agua", true)
	m.set_shader_parameter("tam", mapa.tam)
	m.set_shader_parameter("verde", _v3(S["verde"]))
	m.set_shader_parameter("exposicion", float(S["exposicion"]))
	m.set_shader_parameter("manchas", float(S["manchas"]))
	m.set_shader_parameter("agua_hondo", Color(str(S["agua_hondo"])))
	m.set_shader_parameter("agua_claro", Color(str(S["agua_claro"])))
	m.set_shader_parameter("espuma", float(S["espuma"]))
	for s in teselas:
		s.material = m

## balance.json > suelo con lo que cambie la zona en data/mapas.json > suelo
static func ajustes(mapa) -> Dictionary:
	var S: Dictionary = Config.seccion("suelo").duplicate()
	if mapa != null and not mapa.def.is_empty():
		S.merge(mapa.def.get("suelo", {}), true)
	return S

## Multiplicador de la hierba de la zona (también para teñir las matas de la vegetación)
static func color_verde(mapa) -> Color:
	var v: Vector3 = _v3(ajustes(mapa)["verde"])
	return Color(v.x, v.y, v.z)

## Minimapa (0.18.2): mismo verde que el suelo y el agua azul oscuro
const MINI := """shader_type canvas_item;
uniform vec3 verde = vec3(0.45, 0.55, 0.2);
uniform vec3 agua : source_color = vec3(0.13, 0.3, 0.46);
varying float es_mapa;
void vertex() {
	// solo el mapa (dibujado sin modular); los iconos y marcas llevan su color y no se tocan
	es_mapa = step(0.99, min(COLOR.r, min(COLOR.g, COLOR.b)));
}
void fragment() {
	vec4 c = COLOR;  // ya viene multiplicado por la textura
	float gw = clamp((c.g - max(c.r, c.b)) * 4.0 - 0.1, 0.0, 1.0) * smoothstep(0.25, 0.4, c.g - c.b) * es_mapa;
	vec3 col = mix(c.rgb, c.rgb * verde * 1.25, gw);
	float aw = smoothstep(0.06, 0.12, c.b - c.r) * es_mapa;  // el agua de la miniatura es azul muy claro
	COLOR = vec4(mix(col, agua, aw), c.a);
}
"""

static func material_minimapa(mapa) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = MINI
	var S := ajustes(mapa)
	m.set_shader_parameter("verde", _v3(S["verde"]))
	m.set_shader_parameter("agua", Color(str(S["agua_claro"])))
	return m

static func _v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
