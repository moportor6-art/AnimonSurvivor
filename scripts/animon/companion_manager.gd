extends Node
## CompanionManager: equipo de Animon, formación por roles, ataques automáticos, skills de apoyo
## originales (curar, escudos, provocar), caída/reanimación, niveles y evolución.

signal equipo_cambiado
signal evoluciono(viejo: String, nuevo: String)
signal aprendio(companion, skill: Dictionary)
signal cayo(companion)
signal reanimado(companion)
signal emergencia(activa: bool)
signal uso_apoyo(companion, skill: Dictionary, objetivo)

const Companion := preload("res://scripts/animon/companion.gd")

## Huecos de formación en coordenadas locales (x = hacia donde camina Trey)
const HUECOS := {
	"frente": [Vector2(38, -18), Vector2(38, 18)],
	"lados": [Vector2(4, -44), Vector2(4, 44)],
	"atras": [Vector2(-36, -20), Vector2(-36, 20)],
}
const ORDEN_ROL := {
	"tanque": ["frente", "lados", "atras"],
	"sanador": ["atras", "lados", "frente"],
	"atacante": ["lados", "frente", "atras"],
	"especialista": ["lados", "atras", "frente"],
}

var equipo: Array = []
var mundo: Node2D
var tamer
var combat
var projectiles
var spawner
var upgrades
var run
var en_emergencia := false
var _angulo := 0.0

func setup(p_mundo: Node2D, p_tamer, p_combat, p_projectiles, p_spawner, p_upgrades, p_run) -> void:
	mundo = p_mundo
	tamer = p_tamer
	combat = p_combat
	projectiles = p_projectiles
	spawner = p_spawner
	upgrades = p_upgrades
	run = p_run

func maximo() -> int:
	return Config.i("equipo", "max")

func lleno() -> bool:
	return equipo.size() >= maximo()

func activos() -> Array:
	return equipo.filter(func(m): return not m.caido)

func agregar(id: String, nv: int):
	var m = Companion.new()
	m.position = tamer.global_position + Vector2(randf_range(-20, 20), 20)
	mundo.add_child(m)
	m.setup(id, nv)
	for k in m.cds.size():
		m.cds[k] = randf() * 0.6 + 0.4 * k
	m.cayo.connect(_al_caer)
	m.reanimado.connect(_al_reanimar)
	equipo.append(m)
	m.destello()
	_revisar_emergencia()
	equipo_cambiado.emit()
	return m

func reemplazar(m, id: String, nv: int) -> void:
	m.caido = false
	m.pv = 0.0
	m.pv_max = 0.0
	m.setup(id, nv)
	m.calcular_pv(1.0)
	m.reanimaciones = 0
	m.destello()
	_revisar_emergencia()
	equipo_cambiado.emit()

func linea_en_equipo(id: String) -> bool:
	var l := Data.linea(id)
	for m in equipo:
		if Data.linea(m.id) == l:
			return true
	return false

func nivel_promedio() -> int:
	if equipo.is_empty():
		return 1
	var s := 0
	for m in equipo:
		s += m.nivel
	return int(s / equipo.size())

## Nivel máximo actual de un Animon: crece con el tiempo de partida (+ entrenamientos)
func nivel_max(m) -> int:
	var E := Config.seccion("equipo")
	return int(float(E["nivel_max_base"]) + run.minuto() * float(E["nivel_max_por_min"])) + m.bonus_cap

func entrenar(m, n: int) -> void:
	m.bonus_cap += n
	subir(m, n)

func subir(m, n: int) -> void:
	n = clamp(nivel_max(m) - m.nivel, 0, n)
	if n <= 0:
		return
	var antes := []
	for s in m.skills:
		antes.append(s["nombre"])
	for k in m.apoyo:
		for s in m.apoyo[k]:
			antes.append(s["nombre"])
	m.nivel += n
	for e in Data.animon[m.id]["evoluciona"]:
		if m.nivel >= int(e["nivel"]):
			var viejo: String = m.id
			m.setup(e["a"], m.nivel)
			m.destello()
			evoluciono.emit(viejo, m.id)
			break
	m.refrescar_skills()
	for s in m.skills:
		if not antes.has(s["nombre"]):
			aprendio.emit(m, s)
	for k in m.apoyo:
		for s in m.apoyo[k]:
			if not antes.has(s["nombre"]):
				aprendio.emit(m, s)
	equipo_cambiado.emit()

func subir_todos(n: int) -> void:
	for m in equipo:
		subir(m, n)

# ---------------------------------------------------------------- bucle
func actualizar(delta: float) -> void:
	_formacion(delta)
	var rango := Config.f("equipo", "rango_ataque")
	for m in equipo:
		if m.caido:
			_reanimacion(m, delta)
			continue
		for k in m.skills.size():
			m.cds[k] -= delta
			if m.cds[k] > 0.0:
				continue
			var obj = spawner.cercano(m.global_position, rango)
			if obj == null:
				m.cds[k] = 0.15
				continue
			var s: Dictionary = m.skills[k]
			projectiles.disparar(m, s, obj, combat.dano_skill(m, s, upgrades.mods))
			m.cds[k] = combat.cooldown_skill(m, s, upgrades.mods)
		m.cd_apoyo -= delta
		if m.cd_apoyo <= 0.0:
			_apoyo(m)

func _formacion(delta: float) -> void:
	var d: Vector2 = tamer.dir_input
	if d.length() > 0.2:
		_angulo = lerp_angle(_angulo, d.angle(), clamp(delta * 4.0, 0.0, 1.0))
	var libres := {}
	for g in HUECOS:
		libres[g] = HUECOS[g].duplicate()
	var asignados := {}
	# los roles con hueco preferido eligen primero
	for pasada in 3:
		for m in equipo:
			if m.caido or asignados.has(m):
				continue
			var grupo: String = ORDEN_ROL[m.rol][pasada]
			if not libres[grupo].is_empty():
				asignados[m] = libres[grupo].pop_front()
	for m in asignados:
		m.mover_hacia(tamer.global_position + asignados[m].rotated(_angulo), delta)

func _reanimacion(m, delta: float) -> void:
	if not m.puede_reanimarse():
		return
	var S := Config.seccion("supervivencia")
	var vel := 1.0
	if tamer.global_position.distance_to(m.global_position) <= float(S["radio_reanimar"]):
		vel = float(S["reanimar_cerca_mult"])
	m.t_reanimar -= delta * vel
	if m.t_reanimar <= 0.0:
		m.reanimar(float(S["vida_reanimar"]))

## Skills de apoyo originales: curar al aliado más herido, curarse, escudos y provocar
func _apoyo(m) -> void:
	var R := Config.seccion("roles")
	var usada := false
	var usada_s := {}
	# 1) curar aliados (incluye a Trey)
	if not m.apoyo["cura_aliados"].is_empty():
		var obj = _mas_herido(float(R["cura_umbral"]))
		if obj != null:
			var s: Dictionary = m.apoyo["cura_aliados"].back()
			if int(s["objetivo"]) == 3:
				for a in activos() + [tamer]:
					_curar(m, s, a)
			else:
				_curar(m, s, obj)
			uso_apoyo.emit(m, s, obj)
			usada = true
			usada_s = s
	# 2) curarse a sí mismo
	if not usada and not m.apoyo["cura_propia"].is_empty() and m.frac_pv() < float(R["cura_propia_umbral"]):
		var s: Dictionary = m.apoyo["cura_propia"].back()
		_curar(m, s, m)
		uso_apoyo.emit(m, s, m)
		usada = true
		usada_s = s
	# 3) escudo a un aliado o propio
	if not usada and not m.apoyo["escudo_aliado"].is_empty():
		var obj = _mas_herido(float(R["escudo_umbral"]), false)
		if obj != null and obj.escudo <= 0.0:
			var s: Dictionary = m.apoyo["escudo_aliado"].back()
			_escudo(m, s, obj)
			uso_apoyo.emit(m, s, obj)
			usada = true
			usada_s = s
	if not usada and not m.apoyo["escudo_propio"].is_empty() and m.frac_pv() < float(R["escudo_umbral"]) and m.escudo <= 0.0:
		var s: Dictionary = m.apoyo["escudo_propio"].back()
		_escudo(m, s, m)
		uso_apoyo.emit(m, s, m)
		usada = true
		usada_s = s
	# 4) provocar: atrae a los enemigos cercanos
	if not usada and not m.apoyo["provocar"].is_empty() and spawner.cercano(m.global_position, float(R["provocar_skill_radio"])) != null:
		var s: Dictionary = m.apoyo["provocar"].back()
		var e := Data.efecto(s, "TauntEffect")
		m.provocando = max(1.0, float(e.get("Duration", 1))) * float(R["provocar_skill_seg_por_turno"])
		uso_apoyo.emit(m, s, m)
		usada = true
		usada_s = s
	# enfriamiento: base + CD original de la skill usada
	if usada:
		m.cd_apoyo = float(R["apoyo_cd_base"]) * (1.0 + float(usada_s.get("cd", 0)) * float(R["apoyo_cd_por_cd"]))
	else:
		m.cd_apoyo = 1.0

## Aliado (Animon activo o Trey) con menor % de vida por debajo del umbral
func _mas_herido(umbral: float, incluir_tamer := true):
	var mejor = null
	var mf := umbral
	for a in activos():
		if a.frac_pv() < mf:
			mf = a.frac_pv()
			mejor = a
	if incluir_tamer and tamer.pv / tamer.pv_max < mf:
		mejor = tamer
	return mejor

## Cantidad curada según el efecto ChangeHP original (adaptación survivor: % de vida máxima)
func _curar(m, s: Dictionary, obj) -> void:
	var total := 0.0
	for e in s.get("efectos", []):
		if e.get("clase", "") != "ChangeHP" or float(e.get("Amount", 0)) <= 0.0:
			continue
		var amount := float(e["Amount"])
		if int(e.get("FixedAmount", 0)) == 0:
			total += obj.pv_max * amount / 100.0
		elif int(e.get("ScaleWithUserHP", 0)) == 1:
			total += m.pv_max * amount / 100.0
		else:
			total += amount * (1.0 + m.nivel * Config.f("roles", "cura_fija_por_nivel"))
		break
	obj.curar(total)
	combat.fx.texto(obj.global_position + Vector2(0, -44), "+%d" % int(total), Color(0.45, 1, 0.55), 0.8)

## Escudo según ShieldEffect original (fuerza % de vida, mitigación % y reflejo)
func _escudo(m, s: Dictionary, obj) -> void:
	var e := Data.efecto(s, "ShieldEffect")
	var base: float = m.pv_max if int(e.get("UseUserHPPercentage", 1)) == 1 else obj.pv_max
	var cant := base * float(e.get("ShieldStrenght", 30.0)) / 100.0
	if obj == tamer:
		return
	obj.poner_escudo(cant, float(e.get("Mitigation", 100.0)), float(e.get("Reflection", 0.0)), Config.f("roles", "escudo_dur_seg"))

## Provocadores activos para que los enemigos cambien de objetivo: [[companion, radio], ...]
func provocadores() -> Array:
	var R := Config.seccion("roles")
	var res := []
	for m in equipo:
		if m.caido:
			continue
		if m.provocando > 0.0:
			res.append([m, float(R["provocar_skill_radio"])])
		elif m.rol == "tanque":
			res.append([m, float(R["provocar_pasivo_radio"])])
	return res

func _al_caer(m) -> void:
	cayo.emit(m)
	_revisar_emergencia()
	equipo_cambiado.emit()

func _al_reanimar(m) -> void:
	reanimado.emit(m)
	_revisar_emergencia()
	equipo_cambiado.emit()

func _revisar_emergencia() -> void:
	var todos := not equipo.is_empty() and activos().is_empty()
	if todos != en_emergencia:
		en_emergencia = todos
		emergencia.emit(todos)
