extends Control
## Selector de equipo como el del original (1.0): abajo a la derecha, el Animon elegido en el círculo grande y
## sus vecinos a los lados, con las teclas Q/E (o LB/RB del mando). Como en LumenTale, el Animon elegido imbuye el
## Holoken con su tipo; R vuelve a alternar los poderes. En táctil se toca un lateral para cambiar.

const Kit := preload("res://scripts/ui/ui_kit.gd")
const Mando := preload("res://scripts/core/mando.gd")
const MASCARA := """shader_type canvas_item;
uniform float borde = 0.04;
void fragment() {
	float d = distance(UV, vec2(0.5));
	COLOR = texture(TEXTURE, UV);
	COLOR.a *= 1.0 - smoothstep(0.5 - borde, 0.5, d);
}
"""

var companions = null
var holoken = null
var fx = null
var tamer = null
var sel := 0
var _retratos: Array = []   # TextureRect: izquierda, centro, derecha
var _tipo: TextureRect
var _teclas: Array = []     # Label: Q, E, R
var _mat: ShaderMaterial
var _equipo_n := -1
var _boton_l: Texture2D = preload("res://assets/ui/original/boton_l.png")
var _boton_r: Texture2D = preload("res://assets/ui/original/boton_r.png")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = MASCARA
	for i in 3:
		var t := TextureRect.new()
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		t.material = _mat
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(t)
		_retratos.append(t)
	_tipo = TextureRect.new()
	_tipo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tipo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_tipo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tipo)
	for k in ["Q", "E", "R"]:
		var l := Label.new()
		l.text = k
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", Color(0.1, 0.1, 0.12))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.97, 0.97, 0.95)
		sb.set_corner_radius_all(4)
		l.add_theme_stylebox_override("normal", sb)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		_teclas.append(l)

func _equipo() -> Array:
	return companions.equipo if companions != null else []

## Elige el Animon i del equipo: su tipo (si el Holoken lo tiene desbloqueado) pasa a ser el poder fijo
func elegir(i: int) -> void:
	var eq := _equipo()
	if eq.is_empty():
		return
	sel = posmod(i, eq.size())
	var m = eq[sel]
	var disp: Array = holoken.poderes_disponibles() if holoken != null else []
	var poder := 0
	for t in Data.animon[m.id]["tipos"]:
		if disp.has(int(t)):
			poder = int(t)
			break
	if holoken != null:
		holoken.poder_fijo = poder
	if fx != null and tamer != null:
		var txt := "Holoken: poder de %s" % holoken.NOMBRE_PODER[poder] if poder > 0 else "%s: sin poder desbloqueado para el Holoken" % Data.animon[m.id]["nombre"]
		fx.texto(tamer.global_position + Vector2(0, -74), txt, Color(0.85, 0.95, 1), 0.9)
	Audio.sfx("ui_animon_switchmenu", -6.0)
	queue_redraw()

func alternar() -> void:
	if holoken != null:
		holoken.poder_fijo = 0
		if fx != null and tamer != null:
			fx.texto(tamer.global_position + Vector2(0, -74), "Holoken: alterna poderes", Color(0.85, 0.95, 1), 0.9)
	queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if get_tree().paused or not is_visible_in_tree():
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_Q: elegir(sel - 1)
			KEY_E: elegir(sel + 1)
			KEY_R: alternar()
			_: return
		get_viewport().set_input_as_handled()

func _gui_input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		var x: float = e.position.x / max(1.0, size.x)
		if x < 0.33:
			elegir(sel - 1)
		elif x > 0.67:
			elegir(sel + 1)
		else:
			alternar()
		accept_event()

func _process(_d: float) -> void:
	var eq := _equipo()
	if eq.size() != _equipo_n:
		_equipo_n = eq.size()
		sel = clampi(sel, 0, maxi(0, eq.size() - 1))
	var h := size.y
	var rc := h * 0.42          # radio del círculo grande
	var rl := h * 0.27          # radios laterales
	var c := Vector2(size.x * 0.5, h * 0.48)
	var pos := [c + Vector2(-rc - rl * 0.75, rc * 0.35), c, c + Vector2(rc + rl * 0.75, rc * 0.35)]
	var radios := [rl, rc, rl]
	for i in 3:
		var t: TextureRect = _retratos[i]
		var m = null
		if not eq.is_empty() and (i == 1 or eq.size() > 1):
			m = eq[posmod(sel + i - 1, eq.size())]
		t.visible = m != null
		if m != null:
			t.texture = Data.icono(m.id)
			t.size = Vector2.ONE * radios[i] * 2.0 * 0.9
			t.position = pos[i] - t.size * 0.5
			t.modulate = Color(0.4, 0.4, 0.45) if m.caido else Color.WHITE
	var actual = eq[sel] if not eq.is_empty() else null
	_tipo.visible = actual != null
	if actual != null:
		var pf: int = holoken.poder_fijo if holoken != null else 0
		_tipo.texture = Kit.icono_tipo(pf if pf > 0 else int(Data.animon[actual.id]["tipos"][-1]))
		_tipo.modulate = Color.WHITE if pf > 0 else Color(0.55, 0.55, 0.6)
		_tipo.size = Vector2.ONE * rc * 0.5
		_tipo.position = c + Vector2(0, rc * 0.82) - _tipo.size * 0.5
	# teclas según el dispositivo: Q/E/R, LB/RB/Y del mando o nada en táctil
	var tactil := DisplayServer.is_touchscreen_available() and not Mando.en_uso
	var textos := ["LB", "RB", "R3"] if Mando.en_uso else ["Q", "E", "R"]
	var lugares := [pos[0] + Vector2(-rl - 14, -rl * 0.2), pos[2] + Vector2(rl + 14, -rl * 0.2), c + Vector2(-rc * 0.55, -rc - 8)]
	for i in 3:
		var l: Label = _teclas[i]
		# con mando se dibujan los botones originales L/R (en _draw)
		l.visible = not tactil and (i == 2 or eq.size() > 1) and not (Mando.en_uso and i < 2)
		l.text = textos[i]
		l.size = Vector2(26 if textos[i].length() == 1 else 34, 24)
		l.position = lugares[i] - l.size * 0.5
	queue_redraw()

func _draw() -> void:
	var eq := _equipo()
	var h := size.y
	var rc := h * 0.42
	var rl := h * 0.27
	var c := Vector2(size.x * 0.5, h * 0.48)
	# cápsula de fondo que une los tres círculos, como el original
	if eq.size() > 1:
		var a := c + Vector2(-rc - rl * 0.75, rc * 0.35)
		var b := c + Vector2(rc + rl * 0.75, rc * 0.35)
		draw_line(a, b, Color(0.93, 0.93, 0.9, 0.85), rl * 2.0 + 8.0)
		draw_circle(a, rl + 4.0, Color(0.93, 0.93, 0.9, 0.85))
		draw_circle(b, rl + 4.0, Color(0.93, 0.93, 0.9, 0.85))
		draw_circle(a, rl, Color(0.12, 0.12, 0.16))
		draw_circle(b, rl, Color(0.12, 0.12, 0.16))
	if Mando.en_uso and eq.size() > 1:
		var a2 := c + Vector2(-rc - rl * 0.75, rc * 0.35)
		var b2 := c + Vector2(rc + rl * 0.75, rc * 0.35)
		draw_texture_rect(_boton_l, Rect2(a2 + Vector2(-rl - 40, -rl * 0.2 - 12), Vector2(44, 22)), false)
		draw_texture_rect(_boton_r, Rect2(b2 + Vector2(rl - 4, -rl * 0.2 - 12), Vector2(44, 22)), false)
	draw_circle(c, rc + 6.0, Color(0.96, 0.95, 0.9))
	draw_circle(c, rc, Color(0.12, 0.12, 0.16))
	if not eq.is_empty():
		draw_circle(c + Vector2(0, rc * 0.82), rc * 0.32, Color(0.12, 0.12, 0.16))
		draw_arc(c + Vector2(0, rc * 0.82), rc * 0.32, 0, TAU, 24, Color(0.96, 0.95, 0.9), 2.0)
