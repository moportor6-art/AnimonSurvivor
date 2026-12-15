extends Node
## Ajuste de ventanas modales (0.18): el cuerpo va en un ScrollContainer que crece hasta el contenido
## y nunca pasa del alto de la pantalla; los botones finales quedan fijos abajo (pie) mientras quepan.

var panel: Control
var sc: ScrollContainer
var cuerpo: Control
var pie: VBoxContainer
var titulo: Control
var _pie_hecho := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_d: float) -> void:
	if panel == null or not is_instance_valid(panel):
		return
	if not _pie_hecho:
		_pie_hecho = true
		_mover_pie()
	ajustar()

func _es_accion(c: Node) -> bool:
	if c is Button:
		return true
	if c is HBoxContainer or c is HFlowContainer:
		if c.get_child_count() == 0:
			return false
		for h in c.get_children():
			if not (h is Button):
				return false
		return true
	return false

## Los botones del final pasan al pie (siempre visibles) si no ocupan más del 40 % del alto
func _mover_pie() -> void:
	var vp := panel.get_viewport_rect().size
	var hijos := cuerpo.get_children()
	var mover: Array = []
	var alto := 0.0
	for i in range(hijos.size() - 1, 0, -1):
		var c: Node = hijos[i]
		if not _es_accion(c):
			break
		var h: float = (c as Control).get_combined_minimum_size().y + 10.0
		if alto + h > vp.y * 0.4:
			break
		alto += h
		mover.push_front(c)
	if mover.size() == hijos.size():
		return
	for c in mover:
		c.reparent(pie, false)

func ajustar() -> void:
	var vp := panel.get_viewport_rect().size
	var sb := panel.get_theme_stylebox("panel")
	var marg_v: float = (sb.get_margin(SIDE_TOP) + sb.get_margin(SIDE_BOTTOM)) if sb else 36.0
	var marg_h: float = (sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT)) if sb else 68.0
	var otros := 0.0
	var sep := 10.0
	if titulo and titulo.visible:
		otros += titulo.get_combined_minimum_size().y + sep
	if pie.get_child_count() > 0:
		otros += pie.get_combined_minimum_size().y + sep
	var max_h: float = maxf(120.0, vp.y - 28.0 - marg_v - otros)
	var max_w: float = maxf(240.0, vp.x - 40.0 - marg_h)
	var c := cuerpo.get_combined_minimum_size()
	var barra := 0.0
	if c.y > max_h:
		barra = sc.get_v_scroll_bar().get_combined_minimum_size().x + 6.0
	var objetivo := Vector2(minf(c.x + barra, max_w), minf(c.y, max_h))
	if not sc.custom_minimum_size.is_equal_approx(objetivo):
		sc.custom_minimum_size = objetivo
	# siempre centrado aunque cambie de tamaño
	panel.reset_size()
	panel.position = ((vp - panel.size) * 0.5).floor()
