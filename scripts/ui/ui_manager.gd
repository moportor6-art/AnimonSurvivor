extends Node
## UIManager: ventanas modales (subida de nivel, captura, pausa, fin) con cola y pausa del juego.

signal modal_cerrado

const Meta := preload("res://scripts/meta/meta.gd")
const Quirks := preload("res://scripts/animon/quirks.gd")
const Kit := preload("res://scripts/ui/ui_kit.gd")
const OpcionesUI := preload("res://scripts/ui/opciones_ui.gd")
const HudEditor := preload("res://scripts/ui/hud_editor.gd")
const Evolucion := preload("res://scripts/ui/evolucion.gd")

var capa: CanvasLayer
var panel: Control = null
var _cola: Array = []
var upgrades
var capture
var companions
var xp_sys
var run
var hud
var objetos
var resumen_meta := {}
var holoken
var juego = null

func setup(p_capa: CanvasLayer, p_upgrades, p_capture, p_companions, p_exp, p_run, p_hud) -> void:
	capa = p_capa
	upgrades = p_upgrades
	capture = p_capture
	companions = p_companions
	xp_sys = p_exp
	run = p_run
	hud = p_hud
	process_mode = Node.PROCESS_MODE_ALWAYS

func abierto() -> bool:
	return panel != null

## Encola una ventana; se abre cuando no haya otra
func pedir(f: Callable) -> void:
	_cola.append(f)
	if panel == null:
		_siguiente()

func _siguiente() -> void:
	if run.terminada and panel == null and not _cola.is_empty():
		_cola.clear()
	if _cola.is_empty():
		get_tree().paused = false
		modal_cerrado.emit()
		return
	var f: Callable = _cola.pop_front()
	f.call()

func _abrir(titulo: String) -> VBoxContainer:
	get_tree().paused = true
	hud.joy.activo = false
	var r: Array = Kit.panel_modal(titulo)
	panel = r[0]
	capa.add_child(panel)
	return r[1]

func cerrar() -> void:
	if panel:
		panel.queue_free()
		panel = null
	_siguiente()

# ---- escena de evolución (original adaptada)
func pedir_evolucion(viejo: String, nuevo: String) -> void:
	if not Opciones.g("escena_evolucion"):
		return
	pedir(_abrir_evolucion.bind(viejo, nuevo))

func _abrir_evolucion(viejo: String, nuevo: String) -> void:
	get_tree().paused = true
	hud.joy.activo = false
	var e = Evolucion.new()
	panel = e
	capa.add_child(e)
	e.abrir(viejo, nuevo)
	e.terminado.connect(cerrar)

# ---- subida de nivel
func pedir_subida() -> void:
	pedir(_abrir_subida)

func _abrir_subida() -> void:
	if xp_sys.pendientes <= 0:
		_siguiente()
		return
	var nivel_mostrado: int = xp_sys.nivel - xp_sys.pendientes + 1
	xp_sys.pendientes -= 1
	var v := _abrir("¡Nivel %d!" % nivel_mostrado)
	for op in upgrades.opciones():
		var b := Kit.boton(v, op["titulo"] + "\n" + op["desc"], _elegir.bind(op), 84)
		var ic := {"entrenar": "entrenar", "pv": "medicina", "regen": "medicina", "iman": "lumen", "multi": "importante"}
		b.icon = Kit.tex(ic.get(op["clave"], "nivel"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT

func _elegir(op: Dictionary) -> void:
	upgrades.aplicar(op)
	Audio.sfx("mejora", -3.0)
	cerrar()

# ---- cofres (cajas originales) con sus recompensas
const COFRE_TITULO := {"normal": "¡Cofre!", "elite": "¡Cofre de élite!", "jefe": "¡Cofre del jefe!"}

func pedir_cofre(recompensas: Array, clase: String) -> void:
	pedir(_abrir_cofre.bind(recompensas, clase))

func _abrir_cofre(recompensas: Array, clase: String) -> void:
	var v := _abrir(COFRE_TITULO.get(clase, "¡Cofre!"))
	var caja := TextureRect.new()
	caja.texture = Data.tex("res://assets/items/cofres/%s.png" % clase)
	caja.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	caja.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	caja.custom_minimum_size = Vector2(0, 90)
	v.add_child(caja)
	for r in recompensas:
		v.add_child(fila_objeto(r["id"], r["portador"]))
	Kit.boton(v, "Continuar", cerrar, 56)

## Fila con icono, nombre, descripción original y (si aplica) quién lo equipa
func fila_objeto(id: String, portador = null) -> Control:
	var o: Dictionary = Data.objetos[id]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var ic := TextureRect.new()
	if o["icono"] != "":
		ic.texture = Data.tex(o["icono"])
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(56, 56)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	h.add_child(ic)
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.custom_minimum_size = Vector2(470, 0)
	l.add_theme_font_size_override("normal_font_size", 16)
	l.add_theme_font_size_override("bold_font_size", 19)
	var extra := ""
	if o["categoria"] == "equipable":
		extra = "\n[color=#ffd36b]Equipado a %s[/color]" % Data.animon[portador.id]["nombre"] if portador != null else "\n[color=#ffd36b]Guardado: se equipará al próximo Animon libre[/color]"
	elif o["categoria"] == "comida":
		extra = "\n[color=#ffd36b]Receta: se come en combates difíciles (efecto a todo el equipo)[/color]"
	l.text = "[b]%s[/b]\n%s%s" % [o["nombre"], o["desc"], extra]
	h.add_child(l)
	return h

# ---- captura con equipo lleno
func pedir_captura(id: String, nv: int) -> void:
	pedir(_abrir_captura.bind(id, nv))

func _abrir_captura(id: String, nv: int) -> void:
	var v := _abrir("¡Capturaste a %s! (Nv %d)" % [Data.animon[id]["nombre"], nv])
	var h0 := HBoxContainer.new()
	h0.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h0)
	var ic := TextureRect.new()
	ic.texture = Data.icono(id)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(72, 72)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	h0.add_child(ic)
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.custom_minimum_size = Vector2(380, 0)
	l.add_theme_font_size_override("normal_font_size", 18)
	l.text = "%s · %s\nTu equipo está lleno. ¿A quién reemplaza?" % [Kit.bb_tipos(id), Data.ROL_NOMBRE[Data.rol(id)]]
	h0.add_child(l)
	var g := GridContainer.new()
	g.columns = 2
	v.add_child(g)
	for m in companions.equipo:
		var b := Kit.boton(g, "%s  Nv %d" % [Data.animon[m.id]["nombre"], m.nivel], _reemplazar.bind(m, id, nv), 56)
		b.custom_minimum_size.x = 260
		b.icon = Data.icono(m.id)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var h := HBoxContainer.new()
	v.add_child(h)
	var bl := Kit.boton(h, "Liberarlo (+XP)", _liberar, 48)
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bi := Kit.boton(h, "Cambio inteligente", _cambio_inteligente.bind(id, nv), 48)
	bi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bi.tooltip_text = "Elige solo al Animon más apto y ya no vuelve a preguntar (se cambia en Opciones)"
	var sug = capture.mejor_reemplazo(id, nv)
	var n := Kit.label(15)
	n.text = "Cambio inteligente: " + ("reemplazaría a %s. Activa el modo y ya no se te preguntará (se desactiva en Opciones)." % Data.animon[sug.id]["nombre"] if sug != null else "lo liberaría (tu equipo ya es mejor). Activa el modo y ya no se te preguntará (se desactiva en Opciones).")
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(540, 0)
	n.modulate = Color(1, 0.85, 0.5)
	v.add_child(n)

func _reemplazar(m, id: String, nv: int) -> void:
	capture.reemplazar(m, id, nv)
	cerrar()

func _cambio_inteligente(id: String, nv: int) -> void:
	Opciones.poner("cambio_inteligente", true)
	cerrar()
	capture.cambio_inteligente(id, nv)

func _liberar() -> void:
	cerrar()
	capture.liberar(xp_sys.nivel)

# ---- pausa
func abrir_pausa() -> void:
	if panel != null or run.terminada:
		return
	var v := _abrir("Pausa")
	var info := RichTextLabel.new()
	info.bbcode_enabled = true
	info.fit_content = true
	info.custom_minimum_size = Vector2(520, 0)
	info.add_theme_font_size_override("normal_font_size", 17)
	var t := ""
	for m in companions.equipo:
		var sk := []
		for s in m.skills:
			sk.append("%s %s %s %d" % [Kit.bb_categoria(int(s["categoria"])), "[img=16]res://assets/ui/tipos/%d.png[/img]" % int(s["tipo"]) if int(s["tipo"]) > 0 else "", s["nombre"], int(s["poder"])])
		var icp: String = Data.animon[m.id].get("icono", "")
		if m.equipado != "" and Data.objetos[m.equipado]["icono"] != "":
			t += "[img=22]%s[/img]" % Data.objetos[m.equipado]["icono"]
		t += ("[img=26]%s[/img] " % icp if icp != "" else "") + "[b]%s[/b] Nv %d · %s · [color=#%s]%s[/color]%s\n      %s\n" % [Data.animon[m.id]["nombre"], m.nivel, Kit.bb_tipos(m.id, 16), Data.ROL_COLOR[m.rol].to_html(false), Data.ROL_NOMBRE[m.rol], (" · [color=#ffd36b]%s[/color]" % Quirks.nombre(m.quirk) if m.quirk != "" else "") + (" · [img=16]res://assets/items/obj/bilia_%s.png[/img]%s" % [m.atributo, m.atributo.capitalize()] if m.atributo != "" else "") + (" · [color=#d9a8ff]Perdido[/color]" if m.perdido else "") + (" (debilitado)" if m.caido else ""), "   ".join(sk)]
	t += "\n[color=#ffd36b]" + companions.sinergias_texto() + "[/color]"
	if holoken != null:
		var pw := []
		for tp in holoken.poderes_disponibles():
			pw.append("[img=18]res://assets/ui/tipos/%d.png[/img]" % tp)
		t += "\n[b]Holoken:[/b] daño %d · poderes %s" % [int(holoken.dano()), " ".join(pw) if not pw.is_empty() else "ninguno"]
	if objetos != null:
		var inv := []
		for id in objetos.inv:
			inv.append("[img=24]%s[/img]x%d" % [Data.objetos[id]["icono"], objetos.inv[id]])
		for id in objetos.equipables:
			inv.append("[img=24]%s[/img]libre" % Data.objetos[id]["icono"])
		t += "\n[b]Bolsa:[/b] " + ("  ".join(inv) if not inv.is_empty() else "vacía")
		var extra := []
		for tp in objetos.piritas:
			extra.append("[img=18]res://assets/ui/tipos/%d.png[/img]+%d%%" % [tp, int(round((objetos.mult_pirita(tp) - 1.0) * 100))] if tp > 0 else "Sin tipo +%d%%" % int(round((objetos.mult_pirita(0) - 1.0) * 100)))
		for k in objetos.entrenamiento:
			extra.append("%s +%d%%" % [["Físico", "Especial", "Curación"][k], int(round((objetos.mult_entrenamiento(k) - 1.0) * 100))])
		if not extra.is_empty():
			t += "\n[b]Piritas y entrenamiento:[/b] " + "  ".join(extra)
		if not objetos.botin.is_empty():
			var nb := 0
			for id in objetos.botin:
				nb += objetos.botin[id]
			t += "\n[b]Botín para vender:[/b] %d objetos (unos %d de dinero)" % [nb, objetos.valor_botin()]
	if juego != null and juego.misiones != null:
		var dz: Dictionary = juego.Contratos.dz(juego.Contratos.desafio)
		if not dz.is_empty():
			t += "\n[b]Desafío:[/b] [color=#ff9a5c]%s[/color] — %s" % [dz["nombre"], dz["objetivo"]]
		var pm: String = juego.misiones.resumen()
		if pm != "":
			t += "\n[b]Misiones de la zona:[/b]\n[color=#9fe39f]" + pm.replace("\n", "\n") + "[/color]"
	info.text = t
	v.add_child(info)
	Kit.boton(v, "Continuar", cerrar, 56)
	var h := HBoxContainer.new()
	v.add_child(h)
	for par in [["Opciones", abrir_opciones.bind("")], ["Editar HUD", abrir_editor], ["Buscar actualización", abrir_opciones.bind("actualizador")]]:
		var b := Kit.boton(h, par[0], par[1], 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h2 := HBoxContainer.new()
	v.add_child(h2)
	var ba := Kit.boton(h2, "Objetos: " + ("INTELIGENTE" if Opciones.g("objetos_auto") else "MANUAL"), _alternar_auto, 46)
	ba.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bk := Kit.boton(h2, "Skills", _abrir_skills_pausa, 46)
	bk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bm := Kit.boton(h2, "Volver al menú", _al_menu, 46)
	bm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if juego != null:
		var bg := Kit.boton(h2, "Guardar y salir", _guardar_y_salir, 46)
		bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bg.icon = Data.tex("res://assets/ui/mapa/guardar_b.png")
		bg.expand_icon = true

# ---- skills: aprender / reemplazar (modo manual y Memopiedra)
func _txt_skill(s: Dictionary) -> String:
	return "%s %s [b]%s[/b] %d" % [Kit.bb_categoria(int(s["categoria"])), "[img=18]res://assets/ui/tipos/%d.png[/img]" % int(s["tipo"]) if int(s["tipo"]) > 0 else "", s["nombre"], int(s["poder"])]

func pedir_skill(m, s: Dictionary, titulo := "") -> void:
	pedir(_abrir_skill.bind(m, s, titulo))

func _abrir_skill(m, s: Dictionary, titulo: String) -> void:
	var v := _abrir(titulo if titulo != "" else "%s quiere aprender una skill" % Data.animon[m.id]["nombre"])
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.custom_minimum_size = Vector2(560, 0)
	r.add_theme_font_size_override("normal_font_size", 18)
	r.text = "[center]%s\n[color=#c9d3e6]%s[/color][/center]" % [_txt_skill(s), s.get("desc", "")]
	v.add_child(r)
	for i in m.skills.size():
		var b := Kit.boton(v, "", _elegir_skill.bind(m, s, i), 48)
		b.text = "Olvidar %s (%d)" % [m.skills[i]["nombre"], int(m.skills[i]["poder"])]
	Kit.boton(v, "No aprenderla", _elegir_skill.bind(m, s, -1), 44)

func _elegir_skill(m, s: Dictionary, ranura: int) -> void:
	companions.fijar_skill(m, s, ranura)
	cerrar()

## Pausa › Skills: cambiar las skills equipadas (recuperar olvidadas)
func _abrir_skills_pausa() -> void:
	cerrar()
	pedir(_abrir_lista_skills)

func _abrir_lista_skills() -> void:
	var v := _abrir("Skills del equipo")
	var nota := Kit.label(16)
	nota.text = "Toca una skill para equiparla en lugar de otra." + ("" if not Opciones.g("auto_skills") else " (Con auto-aprender activado, al subir de nivel se vuelven a elegir solas.)")
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.custom_minimum_size = Vector2(560, 0)
	v.add_child(nota)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(600, 380)
	v.add_child(sc)
	var lista := VBoxContainer.new()
	sc.add_child(lista)
	for m in companions.equipo:
		var t := Kit.label(19)
		t.text = "%s (Nv %d)" % [Data.animon[m.id]["nombre"], m.nivel]
		t.add_theme_color_override("font_color", Kit.NARANJA)
		lista.add_child(t)
		var h := HFlowContainer.new()
		lista.add_child(h)
		var equipadas := []
		for s in m.skills:
			equipadas.append(s["nombre"])
		for s in m.aprendibles():
			var b := Button.new()
			b.text = "%s %d%s" % [s["nombre"], int(s["poder"]), " (equipada)" if equipadas.has(s["nombre"]) else ""]
			b.focus_mode = Control.FOCUS_NONE
			b.disabled = equipadas.has(s["nombre"])
			b.add_theme_font_size_override("font_size", 16)
			b.pressed.connect(_cambiar_desde_lista.bind(m, s))
			h.add_child(b)
	Kit.boton(v, "Volver", func(): cerrar(); abrir_pausa(), 46)

func _cambiar_desde_lista(m, s: Dictionary) -> void:
	cerrar()
	pedir(_abrir_skill.bind(m, s, "Equipar %s a %s" % [s["nombre"], Data.animon[m.id]["nombre"]]))

func _alternar_auto() -> void:
	Opciones.poner("objetos_auto", not Opciones.g("objetos_auto"))
	cerrar()
	abrir_pausa()

# ---- opciones y editor de HUD
func abrir_opciones(pestana := "") -> void:
	var o = OpcionesUI.new()
	add_child(o)
	o.abrir(pestana)
	o.editar_hud.connect(_editar_desde_opciones.bind(o))

func _editar_desde_opciones(o) -> void:
	o.cerrar()
	abrir_editor()

func abrir_editor() -> void:
	if panel:
		panel.visible = false
	var e = HudEditor.new()
	add_child(e)
	e.abrir(hud)
	e.cerrado.connect(_al_cerrar_editor)

func _al_cerrar_editor() -> void:
	if panel:
		panel.visible = true
		get_tree().paused = true

# ---- fin
func abrir_fin(victoria: bool) -> void:
	_cola.clear()
	if panel:
		panel.queue_free()
		panel = null
	var v := _abrir("¡Victoria! Talea está a salvo" if victoria else "Trey se desmayó...")
	var l := Kit.label(20)
	l.text = "Tiempo: %s   ·   Nivel: %d   ·   Derrotados: %d   ·   Capturas: %d" % [run.texto_tiempo(), xp_sys.nivel, run.derrotados, run.capturas]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	if not resumen_meta.is_empty():
		var r := RichTextLabel.new()
		r.bbcode_enabled = true
		r.fit_content = true
		r.custom_minimum_size = Vector2(560, 0)
		r.add_theme_font_size_override("normal_font_size", 18)
		var t := "[center][img=26]res://assets/ui/meta/moneda.png[/img] [color=#ffd36b]+%d %s[/color]  (total %d)%s[/center]" % [int(resumen_meta["dinero"]), Meta.defs["moneda"].to_lower(), Meta.dinero(), ("  · venta del botín +%d" % int(resumen_meta.get("venta", 0))) if int(resumen_meta.get("venta", 0)) > 0 else ""]
		for mi in resumen_meta.get("misiones", []):
			t += "\n[color=#9fe39f]Misión cumplida:[/color] [b]%s[/b] (+%d)" % [mi["nombre"], int(mi.get("dinero", 0))]
		var dz: Dictionary = resumen_meta.get("desafio", {})
		if not dz.is_empty():
			t += "\n[color=#ff9a5c]Desafío «%s»:[/color] %s" % [dz["nombre"], "¡superado!" if resumen_meta.get("desafio_ok", false) else "no superado"]
		for lg in resumen_meta["logros"]:
			t += "\n[img=22]res://assets/ui/meta/logro_%d.png[/img] Logro: [b]%s[/b] (+%d)" % [clampi(int(lg["rareza"]), 0, 3), lg["nombre"], Meta.recompensa(lg)]
		r.text = t
		v.add_child(r)
	var H = load("res://scripts/historia/historia.gd")
	if not H.combate.is_empty():
		H.resultado = "victoria" if victoria else "derrota"
		if victoria:
			Kit.boton(v, "Continuar la historia", _a_historia, 56)
		else:
			Kit.boton(v, "Reintentar el combate", _reintentar, 56)
			Kit.boton(v, "Volver a la historia", _a_historia, 48)
		return
	Kit.boton(v, "Reintentar", _reintentar, 56)
	Kit.boton(v, "Menú", _al_menu, 48)

func _guardar_y_salir() -> void:
	juego.guardar_y_salir()
	_al_menu()

func _a_historia() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/historia.tscn")

func _al_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _reintentar() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
