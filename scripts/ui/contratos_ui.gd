extends CanvasLayer
## 0.16: ventanas del mapa de Talea para elegir personaje, ver las misiones de la zona y elegir desafío.

signal cerrado

const Kit := preload("res://scripts/ui/ui_kit.gd")
const Meta := preload("res://scripts/meta/meta.gd")
const Contratos := preload("res://scripts/meta/contratos.gd")

var modo := "personajes"
var mapa := "ruta1"

func abrir(p_modo: String, p_mapa: String) -> void:
	layer = 30
	modo = p_modo
	mapa = p_mapa
	_construir()

func _construir() -> void:
	for c in get_children():
		c.queue_free()
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.75)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 60
	panel.offset_right = -60
	panel.offset_top = 30
	panel.offset_bottom = -30
	panel.add_theme_stylebox_override("panel", Kit.estilo_panel())
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var t := Kit.label(28)
	t.add_theme_color_override("font_color", Kit.NARANJA)
	v.add_child(t)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	match modo:
		"personajes":
			t.text = "Personajes (%d/%d)" % [Contratos.n_personajes(), Contratos.personajes().size()]
			sc.add_child(_personajes())
		"misiones":
			t.text = "Misiones de %s (%d/%d)" % [Data.mapa_def(mapa).get("nombre", mapa), Contratos.completadas(mapa), Contratos.misiones(mapa).size()]
			sc.add_child(_misiones())
		"desafios":
			t.text = "Desafíos — %s" % Data.mapa_def(mapa).get("nombre", mapa)
			sc.add_child(_desafios())
	Kit.boton(v, "Volver", cerrar, 52)

func _personajes() -> Control:
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	for p in Contratos.personajes():
		var ok := Contratos.desbloqueado(p["id"])
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 250)
		b.toggle_mode = true
		b.button_pressed = p["id"] == Contratos.personaje
		b.disabled = not ok
		b.name = "pj_" + p["id"]
		Kit.estilo_boton(b)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.offset_left = 8
		col.offset_right = -8
		col.offset_top = 6
		b.add_child(col)
		var img := TextureRect.new()
		img.texture = load("res://assets/personajes/%s_retrato.png" % p["id"]) if p["id"] != "trey" else load("res://assets/personajes/trey_retrato.png")
		img.custom_minimum_size = Vector2(0, 96)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.modulate = Color.WHITE if ok else Color(0.1, 0.1, 0.12)
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(img)
		var l := RichTextLabel.new()
		l.bbcode_enabled = true
		l.fit_content = true
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_size_override("normal_font_size", 14)
		l.add_theme_font_size_override("bold_font_size", 19)
		if ok:
			l.text = "[center][b]%s[/b]\n[i]%s[/i]\n%s[/center]" % [p["nombre"], p["titulo"], p["desc"] + ("\n[color=#9fe39f]%s[/color]" % p["habilidad_desc"] if p.has("habilidad_desc") else "")]
		else:
			l.text = "[center][b]???[/b]\n[color=#ff8a5c]Bloqueado[/color]\n%s[/center]" % Contratos.requisito(p["id"])
		col.add_child(l)
		b.pressed.connect(func(): Contratos.elegir_personaje(p["id"]); Audio.sfx("mapa_pin"); _construir())
		g.add_child(b)
	return g

func _misiones() -> Control:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	for m in Contratos.misiones(mapa):
		var hecho := Contratos.completada(m["id"])
		var r := RichTextLabel.new()
		r.bbcode_enabled = true
		r.fit_content = true
		r.custom_minimum_size = Vector2(1000, 0)
		r.add_theme_font_size_override("normal_font_size", 17)
		r.add_theme_font_size_override("bold_font_size", 20)
		var premio := "+%d %s" % [int(m.get("dinero", 0)), Meta.defs["moneda"].to_lower()]
		for p in Contratos.personajes():
			if p.get("desbloqueo", {}).get("mision", "") == m["id"]:
				premio += " · desbloquea a [b]%s[/b]" % (p["nombre"] if hecho else "un personaje")
		r.text = "%s [b]%s[/b] — %s\n      [color=#ffd36b]%s[/color]" % ["[color=#9fe39f]✔[/color]" if hecho else "[color=#888]○[/color]", m["nombre"], m["desc"], premio]
		v.add_child(r)
	var n := Kit.label(14)
	n.text = "Las misiones se cumplen dentro de una sola partida en esta zona. Total: %d/%d misiones." % [Meta.contador("misiones"), Contratos.total_misiones()]
	v.add_child(n)
	return v

func _desafios() -> Control:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	var ninguno := Kit.boton(v, ("● " if Contratos.desafio == "" else "") + "Sin desafío (partida normal)", func(): Contratos.desafio = ""; _construir(), 44)
	ninguno.name = "dz_ninguno"
	for d in Contratos.desafios():
		var h := HBoxContainer.new()
		v.add_child(h)
		var b := Kit.boton(h, ("● " if Contratos.desafio == d["id"] else "") + d["nombre"], func(): Contratos.desafio = d["id"]; Audio.sfx("mapa_pin"); _construir(), 44)
		b.custom_minimum_size = Vector2(230, 44)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.name = "dz_" + d["id"]
		var r := RichTextLabel.new()
		r.bbcode_enabled = true
		r.fit_content = true
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.custom_minimum_size = Vector2(760, 0)
		r.add_theme_font_size_override("normal_font_size", 15)
		var est := "[color=#9fe39f]superado aquí[/color]" if Contratos.superado(d["id"], mapa) else "primera vez: +%d" % int(d.get("primera", 0))
		var extra := ""
		if d["id"] == "horda" and Meta.contador("horda_" + mapa) > 0:
			extra = " · récord %d min" % Meta.contador("horda_" + mapa)
		r.text = "%s [color=#ffd36b]Objetivo: %s[/color]\nDinero ×%.1f · %s%s" % [d["desc"], d["objetivo"], float(d.get("dinero_mult", 1.0)), est, extra]
		h.add_child(r)
	var n := Kit.label(14)
	n.text = "Desafíos superados: %d. El desafío elegido se aplica a la próxima partida." % Meta.contador("desafios_superados")
	v.add_child(n)
	return v

func cerrar() -> void:
	cerrado.emit()
	queue_free()
