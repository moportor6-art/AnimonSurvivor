extends CanvasLayer
## Ciclo de día y noche y clima original de LumenTale (0.11).
## Climas con los iconos originales del minimapa. Efectos de las pantallas de carga originales:
##  lluvia (Agua más fuerte; skills baratas cuestan más), ceniza (Fuego más fuerte y puede explotar),
##  niebla (menos precisión; Hielo, Digital y Virus más fuertes y Aura más débil),
##  tormenta de arena (Roca más fuerte; los Animon de Aura dañan a los cercanos al atacar).
##  Adaptados (sin texto original): nieve, granizo, sol abrasador y arcoíris. Todo en balance.json > clima/ciclo.

signal cambio_clima(clima: String)
signal cambio_hora(es_noche: bool)

const NOMBRE := {"clear": "Despejado", "rain": "Lluvia", "heavy_rain": "Lluvia intensa", "snow": "Nieve", "hail": "Granizo",
	"fog": "Niebla", "sandstorm": "Tormenta de arena", "ashes_rain": "Lluvia de ceniza", "harsh_sun": "Sol abrasador", "rainbow": "Arcoíris"}

var actual := "clear"
var posibles: Array = ["clear"]
## climas que necesita alguna evolución del equipo (salen más a menudo)
var preferir: Array = []
var dia_noche := true
var t_dia := 0.0
var t_clima := 0.0
var noche := false
var tinte: CanvasModulate
var _capa: Node2D
var _part: CPUParticles2D
var _velo: ColorRect

func setup(mundo: Node2D, mapa_def: Dictionary) -> void:
	layer = 5
	posibles = mapa_def.get("climas", ["clear"])
	dia_noche = mapa_def.get("dia_noche", true)
	tinte = CanvasModulate.new()
	mundo.get_parent().add_child(tinte)
	_velo = ColorRect.new()
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.color = Color(1, 1, 1, 0)
	add_child(_velo)
	_part = CPUParticles2D.new()
	_part.emitting = false
	_part.amount = 260
	_part.lifetime = 1.6
	_part.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_part.local_coords = false
	_part.emission_rect_extents = Vector2(900, 10)
	_part.position = Vector2(640, -20)
	add_child(_part)
	t_dia = Config.f("ciclo", "duracion_seg") * Config.f("ciclo", "empieza")
	t_clima = _rango("pausa")
	poner("clear")
	Opciones.cambiadas.connect(func(): poner(actual))

## 0.14.1: el clima ya no se queda toda la partida; dura un rato y vuelve a despejarse
func _rango(k: String) -> float:
	var r: Array = Config.seccion("clima").get(k, [120, 180])
	return randf_range(float(r[0]), float(r[1]))

func _int() -> float:
	return clampf(float(Opciones.g("clima_intensidad")), 0.0, 1.0)

func cfg(k: String) -> Dictionary:
	return Config.seccion("clima")["efectos"].get(k, {})

func poner(c: String) -> void:
	actual = c
	var e := cfg(c)
	_part.emitting = false
	_velo.color = Color(1, 1, 1, 0)
	match c:
		"rain", "heavy_rain":
			_lluvia(Color(0.75, 0.85, 1.0, 0.6), 900.0, 260 if c == "rain" else 520, Vector2(-0.25, 1), 0.11, "lluvia", 2, 1)
			_velo.color = Color(0.15, 0.2, 0.35, 0.12 if c == "rain" else 0.22)
		"snow":
			_lluvia(Color(1, 1, 1, 0.9), 110.0, 220, Vector2(0.15, 1), 0.07, "nieve", 2, 2)
		"hail":
			_lluvia(Color(0.85, 0.95, 1, 0.95), 600.0, 160, Vector2(-0.1, 1), 0.06, "nieve", 2, 2)
		"ashes_rain":
			_lluvia(Color(0.3, 0.26, 0.26, 0.85), 120.0, 240, Vector2(0.3, 1), 0.05, "nieve", 2, 2)
			_velo.color = Color(0.4, 0.2, 0.1, 0.15)
		"sandstorm":
			_lluvia(Color(0.92, 0.76, 0.45, 0.35), 700.0, 160, Vector2(1, 0.2), 0.5, "nube", 1, 1)
			_velo.color = Color(0.85, 0.65, 0.3, 0.22)
		"fog":
			_velo.color = Color(0.85, 0.88, 0.92, 0.08)
			_lluvia(Color(1, 1, 1, 0.05), 35.0, 10, Vector2(1, 0.1), 2.2, "nube", 1, 1)
		"harsh_sun":
			_velo.color = Color(1.0, 0.85, 0.4, 0.1)
		"rainbow":
			_velo.color = Color(0.9, 0.7, 1.0, 0.06)
	var k := _int()
	_velo.color.a *= k
	_part.color.a *= k
	if k <= 0.01:
		_part.emitting = false
	cambio_clima.emit(c)

## Texturas de partícula: gota alargada (lluvia, granizo, arena) o copo redondo (nieve, ceniza)
func _tex_particula(gota: bool) -> Texture2D:
	var img := Image.create(8 if not gota else 3, 8 if not gota else 18, false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var a := 1.0
			if gota:
				a = clamp(float(y) / img.get_height(), 0.15, 1.0)
			else:
				a = clamp(1.0 - Vector2(x - 3.5, y - 3.5).length() / 4.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)

## Partículas con las texturas originales del juego (VFX_Res: t_piercingRainDrop, Snow4; Fog: T_ParticleCloud)
func _lluvia(col: Color, vel: float, n: int, dir: Vector2, tam: float, tex: String, hf: int, vf: int) -> void:
	_part.texture = Data.tex("res://assets/fx/clima/%s.png" % tex)
	_part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_part.particle_flag_align_y = tex == "lluvia"
	var mat := CanvasItemMaterial.new()
	if hf * vf > 1:
		mat.particles_animation = true
		mat.particles_anim_h_frames = hf
		mat.particles_anim_v_frames = vf
	_part.material = mat
	_part.anim_offset_min = 0.0
	_part.anim_offset_max = 1.0
	_part.angle_min = 0.0 if tex == "lluvia" else -180.0
	_part.angle_max = 0.0 if tex == "lluvia" else 180.0
	_part.amount = n
	_part.color = col
	_part.direction = dir.normalized()
	_part.spread = 4.0
	_part.gravity = Vector2.ZERO
	_part.initial_velocity_min = vel * 0.8
	_part.initial_velocity_max = vel * 1.1
	_part.scale_amount_min = tam
	_part.scale_amount_max = tam * 1.6
	_part.lifetime = 900.0 / vel if vel > 200 else (30.0 if vel < 50 else 6.0)
	if dir.x > 0.6:
		_part.position = Vector2(-20, 360)
		_part.emission_rect_extents = Vector2(10, 500)
	else:
		_part.position = Vector2(640, -20)
		_part.emission_rect_extents = Vector2(900, 10)
	_part.emitting = true

func actualizar(delta: float) -> void:
	# clima
	t_clima -= delta
	if t_clima <= 0.0:
		var nuevo := "clear"
		if actual == "clear":
			var lst: Array = posibles.filter(func(x): return x != "clear")
			if not preferir.is_empty() and randf() < Config.f("clima", "prob_preferido"):
				nuevo = str(preferir[randi() % preferir.size()])
			elif not lst.is_empty() and randf() >= Config.f("clima", "prob_despejado"):
				nuevo = str(lst[randi() % lst.size()])
		t_clima = _rango("pausa") if nuevo == "clear" else _rango("duracion")
		if nuevo != actual:
			poner(nuevo)
	# día y noche
	if not dia_noche:
		tinte.color = Color.WHITE
		return
	var C := Config.seccion("ciclo")
	var dur := float(C["duracion_seg"])
	t_dia = fmod(t_dia + delta, dur)
	var f := t_dia / dur
	var d := float(C["dia"]); var a := float(C["atardecer"]); var n := float(C["noche"])
	var col_n := Color(C["noche_color"]); var col_a := Color(C["atardecer_color"])
	var col := Color.WHITE
	if f < d:
		col = Color.WHITE
	elif f < d + a:
		var k := (f - d) / a
		col = Color.WHITE.lerp(col_a, min(1.0, k * 2.0)).lerp(col_n, max(0.0, k * 2.0 - 1.0))
	elif f < d + a + n:
		col = col_n
	else:
		col = col_n.lerp(Color.WHITE, (f - d - a - n) / max(0.001, 1.0 - d - a - n))
	tinte.color = col
	var es_noche := f >= d + a * 0.5 and f < d + a + n + (1.0 - d - a - n) * 0.5
	if es_noche != noche:
		noche = es_noche
		cambio_hora.emit(noche)

# ---------------------------------------------------------------- efectos en combate
func mult_tipo(tipo: int) -> float:
	return float(cfg(actual).get("tipos", {}).get(str(tipo), 1.0))

func mult_cd(s: Dictionary) -> float:
	return float(cfg(actual).get("cd_baratas", 1.0)) if int(s.get("coste", 1)) <= 2 else 1.0

func fallo() -> bool:
	return randf() < float(cfg(actual).get("fallos", 0.0))

func mult_criticos() -> float:
	return float(cfg(actual).get("criticos", 1.0))

func icono() -> String:
	return "res://assets/ui/mapa/clima_%s.png" % actual

func nombre() -> String:
	return NOMBRE.get(actual, actual)

func hora_texto() -> String:
	return "Noche" if noche else "Día"
