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
				disparar(e, (tamer.global_position - e.global_position).normalized(), e.dano_contacto * float(A("distancia")["dano_mult"]))
		"explosivo":
			if e.global_position.distance_to(tamer.global_position) < float(A("explosivo")["activar"]):
				explotar(e)
		"invocador":
			if e.hab_t <= 0.0:
				e.hab_t = float(A("invocador")["cada"])
				for i in int(A("invocador")["cantidad"]):
					invocar.emit("", max(1, e.nivel - 3), e.global_position + Vector2.RIGHT.rotated(randf() * TAU) * 30.0)
				fx.onda(e.global_position, Color(0.8, 0.6, 1, 0.5), 40.0)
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
	if tiene_distancia:
		var n := int(H["rafaga"])
		var ab := float(H["abanico"])
		for i in n:
			disparar(e, dir.rotated(-ab / 2.0 + ab * i / max(1, n - 1)), e.dano_contacto * 0.6)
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
		var n: int = int(J["anillo_balas"]) + 2 * (e.fase - 1)
		var off := randf() * TAU
		for i in n:
			disparar(e, Vector2.RIGHT.rotated(off + TAU * i / n), e.dano_contacto * 0.45)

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

# ---------------------------------------------------------------- proyectiles enemigos
func disparar(e, dir: Vector2, dano: float) -> void:
	balas.append({"pos": e.global_position + Vector2(0, -14), "vel": dir * float(A("distancia")["vel_bala"]), "dano": dano * e.dano_mult, "tipo": e.tipo_ataque, "t": 3.5, "skill": e.skill_ataque, "autor": e})
	if skillfx != null and not e.skill_ataque.is_empty():
		skillfx.lanzar(e.skill_ataque, e.global_position + Vector2(0, -14), e)

func actualizar(delta: float) -> void:
	var quedan := []
	for b in balas:
		b["t"] -= delta
		b["pos"] += b["vel"] * delta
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
	queue_redraw()

func _draw() -> void:
	for b in balas:
		var col: Color = Data.TIPO_COLOR[int(b["tipo"])] if int(b["tipo"]) > 0 else Color(0.9, 0.9, 0.9)
		draw_circle(b["pos"] - global_position, 6.0, Color(0, 0, 0, 0.5))
		draw_circle(b["pos"] - global_position, 4.5, col)
		draw_circle(b["pos"] - global_position, 2.0, Color(1, 1, 1, 0.9))
