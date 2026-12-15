extends Node2D
## Habilidades de los Animon salvajes (0.10):
##  - Arquetipos: curandero (cura a los cercanos con su skill original de curación), a distancia (dispara su
##    skill de daño a distancia), explosivo (estalla al acercarse o al caer), invocador (llama Animon débiles).
##  - Ladrones: roban Lumen del suelo y huyen; si los derrotas, devuelven lo robado con bonus.
##  - Élites con habilidades: ráfaga con su skill a distancia, embestida o mejora propia (según sus skills).
##  - Jefes con fases (ExtraHealthBars de BossData): en cada fase se enfurecen, invocan, lanzan una onda y
##    anillos de proyectiles; rasgos originales Desenvaine (Knequital), Cambio de fase (Blumester → forma Sur)
##    y Espíritu flamígero (Morsiver).
## Proyectiles enemigos dibujados aquí; dañan a Trey y a los Animon.

signal aviso(texto: String)
signal invocar(id: String, nivel: int, pos: Vector2)

var skillfx = null
var spawner
var tamer
var companions
var combat
var fx
var loot
var balas: Array = []
var zonas: Array = []   # 0.18: áreas marcadas en el suelo antes de estallar (skills de área)

func setup(p_spawner, p_tamer, p_companions, p_combat, p_fx, p_loot) -> void:
	spawner = p_spawner
	tamer = p_tamer
	companions = p_companions
	combat = p_combat
	fx = p_fx
	loot = p_loot
	z_index = 15

func A(arq: String) -> Dictionary:
	return Config.seccion("arquetipos")[arq]

## Una vez por enemigo y frame (desde EnemySpawner)
func actualizar_enemigo(e, delta: float) -> void:
	if e.aturdido > 0.0:
		return
	e.hab_t -= delta
	if e.clase == "jefe":
		_jefe(e, delta)
	elif e.clase == "elite":
		_elite(e)
	match e.arquetipo:
		"curandero":
			if e.hab_t <= 0.0:
				e.hab_t = float(A("curandero")["cada"])
				var curo := false
				for o in spawner.consultar(e.global_position, float(A("curandero")["radio"])):
					if o.activo and o != e and o.pv < o.pv_max and not o.segador:
						o.pv = min(o.pv_max, o.pv + o.pv_max * float(A("curandero")["cura_pct"]))
						curo = true
				if curo:
					fx.onda(e.global_position, Color(0.5, 1, 0.6, 0.5), float(A("curandero")["radio"]) * 0.6)
		"distancia":
			if e.hab_t <= 0.0:
				e.hab_t = float(A("distancia")["cada"])
				usar_skill(e, float(A("distancia")["dano_mult"]))
		"explosivo":
			if e.global_position.distance_to(tamer.global_position) < float(A("explosivo")["activar"]):
				explotar(e)
		"invocador":
			if e.hab_t <= 0.0:
				e.hab_t = float(A("invocador")["cada"])
				for i in int(A("invocador")["cantidad"]):
					invocar.emit("", max(1, e.nivel - 3), e.global_position + Vector2.RIGHT.rotated(randf() * TAU) * 30.0)
				fx.onda(e.global_position, Color(0.8, 0.6, 1, 0.5), 40.0)
	# 0.18: el resto también usa sus skills originales de vez en cuando (no solo el contacto)
	if e.clase == "normal" and e.arquetipo == "" and not e.repertorio.is_empty():
		e.skill_t -= delta
		if e.skill_t <= 0.0:
			var R := Config.seccion("skills_enemigas")
			e.skill_t = randf_range(float(R["normal_cada"][0]), float(R["normal_cada"][1]))
			if randf() < float(R["normal_prob"]) and e.global_position.distance_to(tamer.global_position) < float(R["alcance"]):
				usar_skill(e, float(R["normal_dano"]))
	if e.comportamiento == "ladron" and e.robado == 0:
		var C := Config.seccion("comportamientos")
		for p in loot.activos:
			if p.tipo == "xp" and p.global_position.distance_to(e.global_position) < float(C["ladron_toma"]):
				e.robado += int(max(1.0, p.valor))
				loot.robar(p)
				fx.texto(e.global_position + Vector2(0, -30), "¡Robó Lumen!", Color(1, 0.8, 0.3), 0.8)
				break

## Al morir (desde el sistema de derrotas)
func al_morir(e) -> void:
	if e.arquetipo == "explosivo":
		explotar(e, false)

func explotar(e, matar := true) -> void:
	var r := float(A("explosivo")["radio"])
	var d: float = e.dano_contacto * float(A("explosivo")["dano_mult"])
	fx.onda(e.global_position, Color(1, 0.55, 0.2, 0.8), r)
	if e.global_position.distance_to(tamer.global_position) < r:
		tamer.recibir_dano(d)
	for m in companions.activos():
		if m.global_position.distance_to(e.global_position) < r and m.invuln <= 0.0:
			combat.dano_directo_companion(m, d, e.tipo_ataque)
	if matar and e.activo:
		e.arquetipo = ""
		combat.golpear_directo(e, e.pv + 1.0)

# ---------------------------------------------------------------- élites
func _elite(e) -> void:
	if e.hab_t > 0.0:
		return
	var H := Config.seccion("elite_hab")
	e.hab_t = float(H["cada"])
	var dir: Vector2 = (tamer.global_position - e.global_position).normalized()
	var tiene_distancia := false
	var tiene_buff := false
	for s in Data.skills_activas(e.id, e.nivel, 4):
		if int(s.get("contacto", 0)) == 0:
			tiene_distancia = true
	if not Data.skills_estado(e.id, e.nivel)["mejora"].is_empty():
		tiene_buff = true
	if tiene_distancia or not e.repertorio.is_empty() and randf() < 0.6:
		usar_skill(e, 0.7, 1.6)
	elif tiene_buff and randf() < 0.5:
		e.estados.agregar("stat", 1.0, float(H["buff_seg"]), true, 1 | 16)
		fx.icono(e.global_position + Vector2(0, -40), "stat_sube", Color.WHITE, 0.7, 0.3, "ATQ")
	else:
		e.empuje += dir * float(H["embestida_vel"])
		fx.onda(e.global_position, Color(1, 0.85, 0.3, 0.5), 24.0)

# ---------------------------------------------------------------- jefes
func _jefe(e, delta: float) -> void:
	var J := Config.seccion("jefe_fases")
	if e.cambio_fase:
		e.cambio_fase = false
		_nueva_fase(e)
	if e.rasgo_jefe == "MagmaHeart":
		e.dano_mult = min(1.0 + float(J["magma_max"]), e.dano_mult + float(J["magma_por_seg"]) * delta)
	if e.hab_t <= 0.0:
		e.hab_t = float(J["anillo_cada"]) / (1.0 + 0.25 * (e.fase - 1))
		e.rep_i += 1
		if e.rep_i % 2 == 1 and not e.repertorio.is_empty():
			usar_skill(e, 0.6, 1.0 + 0.5 * e.fase)
		else:
			var n: int = int(J["anillo_balas"]) + 2 * (e.fase - 1)
			var off := randf() * TAU
			var sk: Dictionary = e.repertorio[randi() % e.repertorio.size()] if not e.repertorio.is_empty() else e.skill_ataque
			for i in n:
				disparar(e, Vector2.RIGHT.rotated(off + TAU * i / n), e.dano_contacto * 0.45, sk, "orbe" if i % 2 == 0 else "dardo")

func _nueva_fase(e) -> void:
	var J := Config.seccion("jefe_fases")
	e.vel *= 1.0 + float(J["vel_por_fase"])
	e.dano_contacto *= 1.0 + float(J["dano_por_fase"])
	var nombre: String = Data.animon[e.id]["nombre"]
	var extra := ""
	match e.rasgo_jefe:
		"Draw":
			if e.fase == e.fases:
				e.dano_contacto *= float(J["desenvaine_mult"])
				extra = " ¡Desenvaine: saca sus espadas!"
		"PhaseSwitch":
			var jo: Dictionary = Config.seccion("jefes_originales").get(e.id, {})
			if jo.has("forma_fase") and e.forma != jo["forma_fase"]:
				e.forma = jo["forma_fase"]
				e._spr.sprite_frames = Data.frames_variante(e.id, e.forma, false)
				e._spr.play("down")
				extra = " ¡Cambio de fase: se da la vuelta!"
		"MagmaHeart":
			extra = " Su espíritu flamígero arde más."
	aviso.emit("¡%s entra en la fase %d/%d!%s" % [nombre, e.fase, e.fases, extra])
	fx.onda(e.global_position, Color(1, 0.4, 0.3, 0.7), float(J["onda_radio"]))
	for m in companions.activos():
		var d: Vector2 = m.global_position - e.global_position
		if d.length() < float(J["onda_radio"]):
			m.global_position += d.normalized() * 30.0
	var dt: Vector2 = tamer.global_position - e.global_position
	if dt.length() < float(J["onda_radio"]):
		tamer.global_position += dt.normalized() * 40.0
	for i in int(J["invocar"]):
		invocar.emit("", max(1, e.nivel - 6), e.global_position + Vector2.RIGHT.rotated(TAU * i / float(J["invocar"])) * 60.0)

# ---------------------------------------------------------------- skills originales (0.18)
## Forma de ataque según la skill original: contacto → embestida; área (AOE) → zona marcada que estalla;
## estado → orbe lento que persigue; físico → dardos; especial → orbes en ráfaga o abanico según su poder.
static func patron(s: Dictionary) -> String:
	if s.is_empty():
		return "dardo"
	if int(s.get("contacto", 0)) == 1:
		return "embestida"
	if int(s.get("aoe", 0)) > 0:
		return "zona"
	if int(s.get("categoria", 1)) == 0:
		return "dardo"
	# especiales con efecto añadido (quemar, bajar características…) persiguen un poco
	if int(s.get("categoria", 1)) == 2 or not s.get("efectos", []).is_empty():
		return "orbe_guiado"
	return "orbe"

func usar_skill(e, mult := 1.0, extra := 1.0) -> void:
	if e.repertorio.is_empty():
		disparar(e, (tamer.global_position - e.global_position).normalized(), e.dano_contacto * mult)
		return
	e.rep_i = (e.rep_i + 1) % e.repertorio.size()
	var s: Dictionary = e.repertorio[e.rep_i]
	var R := Config.seccion("skills_enemigas")
	var dir: Vector2 = (tamer.global_position - e.global_position).normalized()
	var dano: float = e.dano_contacto * mult * (0.7 + float(s.get("poder", 60)) / 200.0)
	var pt := patron(s)
	if skillfx != null:
		skillfx.lanzar(s, e.global_position + Vector2(0, -14), e)
	match pt:
		"embestida":
			if e.global_position.distance_to(tamer.global_position) > float(R["embestida_alcance"]):
				pt = "dardo"
			else:
				e.empuje += dir * float(R["embestida_vel"])
				e.set_meta("embiste", {"t": 0.45, "skill": s, "dano": dano * 1.2})
				fx.onda(e.global_position, Color(Data.TIPO_COLOR[int(s["tipo"])], 0.5), 22.0)
				return
		"zona":
			var r: float = float(R["zona_radio"]) * (1.4 if int(s.get("aoe", 0)) >= 3 else 1.0) * minf(extra, 1.6)
			var n := 1 if extra < 1.5 else 3
			for i in n:
				var pos: Vector2 = tamer.global_position + (Vector2.ZERO if i == 0 else Vector2.RIGHT.rotated(randf() * TAU) * r * 1.3)
				zonas.append({"pos": pos, "r": r, "t": float(R["zona_aviso"]), "total": float(R["zona_aviso"]), "skill": s, "dano": dano * float(R["zona_mult"]), "autor": e})
			return
	var n := 1
	var poder := int(s.get("poder", 60))
	if poder >= 90:
		n = 5
	elif poder >= 60:
		n = 3
	n = int(round(n * extra)) | 1
	var ab: float = float(R["abanico"]) * (1.0 if n > 1 else 0.0)
	for i in n:
		var a: float = (-ab / 2.0 + ab * i / max(1, n - 1)) if n > 1 else 0.0
		disparar(e, dir.rotated(a), dano, s, pt, i > 0)

# ---------------------------------------------------------------- proyectiles enemigos
func disparar(e, dir: Vector2, dano: float, s: Dictionary = {}, forma := "orbe", sin_fx := false) -> void:
	if s.is_empty():
		s = e.skill_ataque
	var vel: float = float(A("distancia")["vel_bala"]) * (1.35 if forma == "dardo" else (0.6 if forma == "orbe_guiado" else 1.0))
	balas.append({"pos": e.global_position + Vector2(0, -14), "vel": dir * vel, "dano": dano * e.dano_mult, "tipo": int(s.get("tipo", e.tipo_ataque)), "t": 3.5, "skill": s, "autor": e, "forma": forma, "rastro": [], "edad": 0.0})
	if skillfx != null and not s.is_empty() and not sin_fx:
		skillfx.lanzar(s, e.global_position + Vector2(0, -14), e)

func _golpe_area(pos: Vector2, r: float, dano: float, tipo: int) -> void:
	if pos.distance_to(tamer.global_position) < r:
		tamer.recibir_dano(dano)
	for m in companions.activos():
		if m.invuln <= 0.0 and m.global_position.distance_to(pos) < r:
			combat.dano_directo_companion(m, dano, tipo)

func actualizar(delta: float) -> void:
	var quedan := []
	for b in balas:
		b["t"] -= delta
		b["edad"] += delta
		if b["forma"] == "orbe_guiado" and b["edad"] < 1.6:
			var quiero: Vector2 = (tamer.global_position + Vector2(0, -16) - b["pos"]).normalized() * b["vel"].length()
			b["vel"] = b["vel"].lerp(quiero, clampf(delta * 2.2, 0.0, 1.0))
		b["pos"] += b["vel"] * delta
		var r: Array = b["rastro"]
		r.push_front(b["pos"])
		if r.size() > 6:
			r.pop_back()
		var golpeo := false
		if b["pos"].distance_to(tamer.global_position + Vector2(0, -16)) < 14.0:
			tamer.recibir_dano(b["dano"])
			golpeo = true
		else:
			for m in companions.activos():
				if m.invuln <= 0.0 and b["pos"].distance_to(m.global_position + Vector2(0, -12)) < 14.0:
					combat.dano_directo_companion(m, b["dano"], b["tipo"])
					golpeo = true
					break
		if golpeo and skillfx != null and not b["skill"].is_empty():
			skillfx.jugar(b["skill"], b["pos"], b["autor"] if is_instance_valid(b["autor"]) else null)
		if not golpeo and b["t"] > 0.0:
			quedan.append(b)
	balas = quedan
	# zonas marcadas
	var zq := []
	for z in zonas:
		z["t"] -= delta
		if z["t"] <= 0.0:
			if skillfx != null:
				skillfx.jugar(z["skill"], z["pos"], null)
			fx.onda(z["pos"], Color(Data.TIPO_COLOR[int(z["skill"]["tipo"])], 0.7), z["r"])
			_golpe_area(z["pos"], z["r"], z["dano"], int(z["skill"]["tipo"]))
		else:
			zq.append(z)
	zonas = zq
	# embestidas con la skill de contacto
	for e in spawner.activos:
		if not e.activo or not e.has_meta("embiste"):
			continue
		var em: Dictionary = e.get_meta("embiste")
		em["t"] -= delta
		if e.global_position.distance_to(tamer.global_position) < e.radio + 18.0:
			if skillfx != null:
				skillfx.jugar(em["skill"], tamer.global_position + Vector2(0, -14), e)
			tamer.recibir_dano(em["dano"])
			em["t"] = 0.0
		if em["t"] <= 0.0:
			e.remove_meta("embiste")
	queue_redraw()

func _draw() -> void:
	for z in zonas:
		var col: Color = Data.TIPO_COLOR[int(z["skill"]["tipo"])]
		var k: float = 1.0 - z["t"] / z["total"]
		var p: Vector2 = z["pos"] - global_position
		draw_circle(p, z["r"], Color(col, 0.12))
		draw_circle(p, z["r"] * k, Color(col, 0.22))
		draw_arc(p, z["r"], 0.0, TAU, 40, Color(col, 0.85), 2.0)
	for b in balas:
		var col: Color = Data.TIPO_COLOR[int(b["tipo"])] if int(b["tipo"]) > 0 else Color(0.9, 0.9, 0.9)
		var p: Vector2 = b["pos"] - global_position
		var r: Array = b["rastro"]
		for i in range(1, r.size()):
			draw_line(r[i - 1] - global_position, r[i] - global_position, Color(col, 0.5 * (1.0 - float(i) / r.size())), 5.0 - i * 0.6)
		match b["forma"]:
			"dardo":
				var d: Vector2 = b["vel"].normalized()
				var pts := PackedVector2Array([p + d * 9.0, p + d.orthogonal() * 3.5 - d * 4.0, p - d.orthogonal() * 3.5 - d * 4.0])
				draw_colored_polygon(pts, col)
				draw_line(p - d * 4.0, p + d * 6.0, Color(1, 1, 1, 0.9), 1.5)
			"orbe_guiado":
				var pul: float = 1.0 + 0.2 * sin(b["edad"] * 14.0)
				draw_circle(p, 9.0 * pul, Color(col, 0.25))
				draw_circle(p, 5.5, col)
				draw_arc(p, 7.5 * pul, b["edad"] * 6.0, b["edad"] * 6.0 + 4.0, 10, Color(1, 1, 1, 0.8), 1.5)
			_:
				draw_circle(p, 8.0, Color(col, 0.3))
				draw_circle(p, 4.5, col)
				draw_circle(p, 2.0, Color(1, 1, 1, 0.9))
