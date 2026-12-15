extends Node2D
## AnimonBase: un Animon del equipo (estado, vida, animación y movimiento).
## El daño y los enfriamientos los calcula CombatManager; el comportamiento, CompanionManager.

const Estados := preload("res://scripts/combat/estados.gd")

signal cayo(companion)
signal reanimado(companion)

var id := ""
var nivel := 1
var bonus_cap := 0
var equipado := ""
var bonus_stat := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var t_instascudo := 0.0
# rasgo original (quirk) y su estado
var quirk := ""
var atributo := ""
var perdido := false
var q_bono := 0.0
var q_usado := false
var q_presa = null
var q_t := 0.0
var q_debil_t := 0.0
var q_stun_t := 0.0
# skills: aprendidas con Memopiedra y elegidas a mano (si "auto-aprender skills" está apagado)
var mapa = null
var extra_skills: Array = []
var fijadas: Array = []
var rechazadas: Array = []
var rol := "atacante"
var cds: Array = [0.0, 0.0]
var skills: Array = []
var apoyo := {}
var estado_skills := {}
var estados = Estados.new()
var objetivo = null
var modo := "formacion"
var t_decidir := 0.0
var cd_apoyo := 3.0
# supervivencia
var pv := 1.0
var pv_max := 1.0
var caido := false
var afecto_mult := 1.0  # 1.0: bono de daño por afecto
var t_reanimar := 0.0
var reanimaciones := 0
var invuln := 0.0
var escudo := 0.0
var escudo_max := 0.0
var escudo_mitig := 0.0
var escudo_reflejo := 0.0
var escudo_t := 0.0
var provocando := 0.0
var _spr: AnimatedSprite2D
var _flash := 0.0
var _golpe := 0.0

func setup(especie: String, nv: int) -> void:
	var frac := pv / pv_max if pv_max > 0.0 else 1.0
	id = especie
	nivel = nv
	rol = Data.rol(id)
	if _spr == null:
		_spr = AnimatedSprite2D.new()
		_spr.centered = false
		add_child(_spr)
	_spr.sprite_frames = Data.frames_variante(id, "", perdido)
	_spr.offset = Data.offset(id)
	_spr.play("down")
	calcular_pv(frac if not caido else 0.0)
	refrescar_skills()

func calcular_pv(frac := 1.0) -> void:
	var S := Config.seccion("supervivencia")
	pv_max = stat(0) * (float(S["pv_base"]) + nivel * float(S["pv_por_nivel"]))
	pv = pv_max * clamp(frac, 0.0, 1.0)

func refrescar_skills() -> void:
	var frac := pv / pv_max if pv_max > 0.0 else 1.0
	if not caido:
		calcular_pv(frac)
	var n := Config.i("equipo", "skills_activas")
	var pool := aprendibles()
	var elegidas := []
	if not Opciones.g("auto_skills") and not fijadas.is_empty():
		for nombre in fijadas:
			for s in pool:
				if s["nombre"] == nombre:
					elegidas.append(s)
					break
	if elegidas.is_empty():
		pool.sort_custom(func(a, b): return int(a["poder"]) > int(b["poder"]))
		elegidas = pool.slice(0, n)
		fijadas.clear()
		for s in elegidas:
			fijadas.append(s["nombre"])
	skills = elegidas
	if skills.is_empty():
		# respaldo si aún no aprende ninguna skill de daño
		skills = [{"nombre": "Placaje", "tipo": 0, "poder": 40, "categoria": 1, "aoe": 0, "coste": 1}]
	while cds.size() < skills.size():
		cds.append(0.0)
	apoyo = Data.skills_apoyo(id, nivel)
	estado_skills = Data.skills_estado(id, nivel)

## Skills de daño que sabe usar ahora: las de su nivel (con las heredadas) + las de Memopiedra
func aprendibles() -> Array:
	var r: Array = Data.skills_activas(id, nivel, 99)
	var nombres := {}
	for s in r:
		nombres[s["nombre"]] = true
	for s in extra_skills:
		if not nombres.has(s["nombre"]) and int(s["poder"]) > 0:
			r.append(s)
			nombres[s["nombre"]] = true
	return r

func stat(i: int) -> float:
	return float(Data.animon[id]["stats"][i]) * (1.0 + bonus_stat[i])

func lleva(clase: String) -> bool:
	return equipado != "" and Data.objetos[equipado]["equipa"]["clase"] == clase

## Multiplicador de daño del objeto equipado (Cartas por tipo, Manual sin tipo, Guante/Filoraíz físico, Raíztola especial)
func mult_equipo(s: Dictionary) -> float:
	if equipado == "":
		return 1.0
	var E := Config.seccion("equipables")
	var e: Dictionary = Data.objetos[equipado]["equipa"]
	var fisico := int(s.get("categoria", 0)) == 0
	match e["clase"]:
		"carta_tipo":
			return 1.0 + float(E["carta_tipo"]) if int(s.get("tipo", 0)) == int(e["tipo"]) else 1.0
		"manual":
			return 1.0 + float(E["manual"]) if int(s.get("tipo", 0)) == 0 else 1.0
		"guante":
			return 1.0 + float(E["guante"]) if fisico else 1.0
		"filoraiz":
			return 1.0 + float(E["filoraiz"]) if fisico else 1.0
		"raiztola":
			return 1.0 + float(E["raiztola"]) if not fisico else 1.0
	return 1.0

func tiene_tipo(t: int) -> bool:
	for x in Data.animon[id]["tipos"]:
		if int(x) == t and t > 0:
			return true
	return false

func activo() -> bool:
	return not caido

func frac_pv() -> float:
	return pv / pv_max if pv_max > 0.0 else 0.0

## Devuelve el daño que no absorbió el escudo (para reflejar)
func recibir_dano(d: float) -> float:
	if caido or invuln > 0.0:
		return 0.0
	var reflejado := 0.0
	if escudo > 0.0:
		var absorbe: float = min(escudo, d * (escudo_mitig / 100.0 if escudo_mitig > 0.0 else 1.0))
		escudo -= absorbe
		reflejado = absorbe * escudo_reflejo
		d -= absorbe
	pv -= d
	invuln = Config.f("supervivencia", "invuln_seg")
	_golpe = 0.1
	if pv <= 0.0:
		caer()
	return reflejado

## Usada por el sistema de estados (recoil, drenar) y daño por turno
func velocidad() -> float:
	var I := Config.seccion("ia")
	return (float(I["vel_base"]) + stat(5) * float(I["vel_por_agi"])) * estados.mult(Estados.AGI) * (Config.f("quirks", "wayout") if quirk == "WayOut" else 1.0)

func curar(v: float) -> void:
	if caido or quirk == "BindingVow":
		return
	pv = min(pv_max, pv + v)

func poner_escudo(cant: float, mitig: float, reflejo: float, dur: float) -> void:
	escudo = max(escudo, cant)
	escudo_max = escudo
	escudo_mitig = mitig
	escudo_reflejo = reflejo
	escudo_t = dur

func caer() -> void:
	pv = 0.0
	caido = true
	escudo = 0.0
	provocando = 0.0
	estados.limpiar()
	objetivo = null
	t_reanimar = Config.f("supervivencia", "reanimar_seg")
	_spr.stop()
	_spr.frame = 0
	cayo.emit(self)
	queue_redraw()

func puede_reanimarse() -> bool:
	var mx := Config.i("supervivencia", "max_reanimaciones")
	return mx < 0 or reanimaciones < mx

func reanimar(frac: float) -> void:
	caido = false
	if quirk == "LastLeg":
		q_usado = false
	reanimaciones += 1
	calcular_pv(frac)
	invuln = Config.f("supervivencia", "proteccion_reanimar_seg")
	_spr.play("down")
	destello()
	reanimado.emit(self)

func mover_hacia(obj: Vector2, delta: float, vel_max := 420.0) -> void:
	if caido:
		return
	var d := obj - global_position
	var dist := d.length()
	if dist > 2.0:
		var vel: float = clamp(dist * 4.0, 0.0, vel_max)
		var paso := d.normalized() * vel * delta
		if paso.length() > dist:
			paso = d
		global_position = mapa.mover(global_position, global_position + paso) if mapa != null and Config.g("mapa", "colision_animon", false) else global_position + paso
		_anim(d)

func _anim(d: Vector2) -> void:
	var an := "down"
	if abs(d.x) > abs(d.y):
		an = "left" if d.x < 0 else "right"
	else:
		an = "up" if d.y < 0 else "down"
	if _spr.animation != an:
		_spr.play(an)

func destello() -> void:
	_flash = 0.6

func _process(delta: float) -> void:
	if not caido and not estados.lista.is_empty():
		var dot: float = estados.actualizar(delta)
		if dot > 0.0:
			pv = max(1.0, pv - dot)
	if invuln > 0.0:
		invuln -= delta
	if escudo_t > 0.0:
		escudo_t -= delta
		if escudo_t <= 0.0:
			escudo = 0.0
	if provocando > 0.0:
		provocando -= delta
	if caido:
		# sin animación de derrota en las hojas de overworld: sprite quieto en gris (ver CHANGELOG 0.4)
		_spr.modulate = Color(0.45, 0.45, 0.5, 0.75)
	elif _flash > 0.0:
		_flash -= delta
		_spr.modulate = Color(1, 1, 1).lerp(Color(3, 3, 3), _flash / 0.6)
	elif _golpe > 0.0:
		_golpe -= delta
		_spr.modulate = Color(2.5, 0.6, 0.6)
	else:
		_spr.modulate = Color(1, 1, 1, 0.55 if invuln > 0.6 else 1.0)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(0, -2), 0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 11, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if provocando > 0.0:
		draw_arc(Vector2(0, -2), Config.f("roles", "provocar_skill_radio") * 0.25, 0, TAU, 32, Color(1, 0.35, 0.3, 0.6), 2)
	if escudo > 0.0:
		draw_circle(Vector2(0, -16), 20, Color(0.5, 0.8, 1, 0.18))
		draw_arc(Vector2(0, -16), 20, 0, TAU, 32, Color(0.6, 0.9, 1, 0.7), 2)
	if caido:
		var k: float = 1.0 - t_reanimar / max(Config.f("supervivencia", "reanimar_seg"), 0.01)
		draw_arc(Vector2(0, -14), 14, -PI / 2, -PI / 2 + TAU * k, 32, Color(0.5, 1, 0.6, 0.9), 3)
		draw_arc(Vector2(0, -14), 14, 0, TAU, 32, Color(1, 1, 1, 0.2), 1)
	elif Config.g("supervivencia", "barra_vida_mundo", true) and pv < pv_max:
		var w := 26.0
		draw_rect(Rect2(-w / 2, 4, w, 3), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-w / 2, 4, w * frac_pv(), 3), Data.ROL_COLOR[rol].lerp(Color(0.3, 1, 0.4), 0.5))
