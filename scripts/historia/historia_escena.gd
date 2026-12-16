extends Node
## 0.15: modo Historia. Reproduce en orden los eventos originales del capítulo 1 (Pueblo Iris) y, cuando un evento
## pide un combate, lo juega como partida survivor en el mapa correspondiente y luego continúa donde se quedó.

const Historia := preload("res://scripts/historia/historia.gd")
const Cinematica := preload("res://scripts/historia/cinematica.gd")
const Contratos := preload("res://scripts/meta/contratos.gd")
const Meta := preload("res://scripts/meta/meta.gd")
const Kit := preload("res://scripts/ui/ui_kit.gd")

var cin

func _ready() -> void:
	Historia._asegurar()
	cin = Cinematica.new()
	add_child(cin)
	_correr()

func _correr() -> void:
	var est := Historia.estado()
	est["visto"] = true
	# vuelta de un combate
	if Historia.resultado == "derrota":
		Historia.resultado = ""
		if await _preguntar("Trey se desmayó en el combate.", ["Reintentar el combate", "Volver al menú"]) == 0:
			_ir_al_combate()
		else:
			Historia.combate = {}
			Historia.modo_nivel = ""
			get_tree().change_scene_to_file("res://scenes/menu.tscn")
		return
	if Historia.resultado == "victoria":
		Historia.resultado = ""
		Historia.combate = {}
	var pasos := Historia.pasos()
	while int(est["paso"]) < pasos.size():
		var pid: String = pasos[int(est["paso"])]
		if Historia.modo_nivel != "" and Historia.mapa_de_paso(pid) != Historia.modo_nivel:
			# 1.13: entraste por un nivel; la siguiente escena ocurre en otro mapa
			var sig: String = Historia.mapa_de_paso(pid)
			Historia.modo_nivel = ""
			Historia.guardar()
			await _preguntar("La historia continúa en %s." % Data.mapa_def(sig).get("nombre", sig), ["Volver al mapa de Talea"])
			get_tree().change_scene_to_file("res://scenes/menu.tscn")
			return
		cin.paso_id = pid
		cin.saltando = false
		cin.poner_fondo(Historia.fondo(pid))
		var res: Dictionary = await cin.reproducir(Historia.evento(pid), str(est.get("nodo", "")))
		if res.has("combate"):
			est["nodo"] = str(res["sig"])
			var c: Dictionary = res["combate"].duplicate()
			c["paso"] = pid
			c["mapa"] = Historia.mapa_combate(pid)
			Historia.combate = c
			Historia.guardar()
			_ir_al_combate()
			return
		est["paso"] = int(est["paso"]) + 1
		est["nodo"] = ""
		Historia.guardar()
	Historia.modo_nivel = ""
	var cap: int = Historia.capitulo()
	Meta.maximo("historia_capitulo", cap)
	Meta.guardar()
	if Historia.hay_siguiente():
		var sig: int = cap + 1
		var opc: int = await _preguntar("Fin del capítulo %d: %s." % [cap, Historia.nombre_capitulo()], ["Seguir con el capítulo %d: %s" % [sig, Historia.nombre_capitulo(sig)], "Volver al menú"])
		Historia.avanzar_capitulo()
		if opc == 0:
			get_tree().reload_current_scene()
			return
	else:
		await _preguntar("Fin del capítulo %d: %s.\n(Continuará en próximas versiones)" % [cap, Historia.nombre_capitulo()], ["Volver al menú"])
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _ir_al_combate() -> void:
	var c: Dictionary = Historia.combate
	Data.mapa_id = str(c.get("mapa", "ruta1"))
	Data.estrellas = 0
	Contratos.desafio = ""
	load("res://scripts/meta/guardado.gd").cargar_al_iniciar = {}
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _preguntar(texto: String, opciones: Array) -> int:
	var capa := CanvasLayer.new()
	capa.layer = 60
	add_child(capa)
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.custom_minimum_size = Vector2(700, 260)
	p.position = Vector2(-350, -130)
	p.add_theme_stylebox_override("panel", Kit.estilo_panel())
	capa.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var l := Kit.label(24)
	l.text = texto
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var r := [-1]
	for i in opciones.size():
		Kit.boton(v, str(opciones[i]), func(): r[0] = i, 52)
	while r[0] < 0:
		await get_tree().process_frame
	capa.queue_free()
	return r[0]
