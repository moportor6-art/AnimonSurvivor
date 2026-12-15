extends Node

const Quirks := preload("res://scripts/animon/quirks.gd")
const Meta := preload("res://scripts/meta/meta.gd")
## CompanionManager: equipo de Animon, formación por roles, ataques automáticos, skills de apoyo
## originales (curar, escudos, provocar), caída/reanimación, niveles y evolución.

signal equipo_cambiado
signal aviso_evolucion(texto: String)
signal evoluciono(viejo: String, nuevo: String)
signal skill_nueva(m, s)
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
var objetos
var perdido_siguiente := false
var clima
var mapa
var skillfx = null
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
	m.mapa = mapa
	m.position = tamer.global_position + Vector2(randf_range(-20, 20), 20)
	mundo.add_child(m)
	m.perdido = perdido_siguiente
	perdido_siguiente = false
	m.atributo = _atributo_al_azar()
	m.setup(id, nv)
	m.afecto_mult = 1.0 + Meta.nivel_afecto(id) * Config.f("afecto", "dano_por_nivel")
	m.quirk = Quirks.asignar(id)
	for k in m.cds.size():
		m.cds[k] = randf() * 0.6 + 0.4 * k
	m.cayo.connect(_al_caer)
	m.reanimado.connect(_al_reanimar)
	equipo.append(m)
	m.destello()
	_revisar_emergencia()
	recalcular_sinergias()
	equipo_cambiado.emit()
	return m

func reemplazar(m, id: String, nv: int) -> void:
	m.caido = false
	m.pv = 0.0
	m.pv_max = 0.0
	m.perdido = perdido_siguiente
	perdido_siguiente = false
	m.atributo = _atributo_al_azar()
	m.setup(id, nv)
	m.calcular_pv(1.0)
	m.reanimaciones = 0
	m.quirk = Quirks.asignar(id)
	m.q_bono = 0.0
	m.q_usado = false
	m.estados.limpiar()
	m.destello()
	_revisar_emergencia()
	recalcular_sinergias()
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

## Fija una skill en una ranura (modo manual / Memopiedra). ranura = -1: no aprenderla
func fijar_skill(m, s: Dictionary, ranura: int) -> void:
	if ranura < 0:
		if not m.rechazadas.has(s["nombre"]):
			m.rechazadas.append(s["nombre"])
		return
	m.rechazadas.erase(s["nombre"])
	m.fijadas.erase(s["nombre"])
	while m.fijadas.size() <= ranura:
		m.fijadas.append("")
	m.fijadas[ranura] = s["nombre"]
	m.fijadas = m.fijadas.filter(func(x): return x != "")
	m.refrescar_skills()
	aprendio.emit(m, s)

## Memopiedra: enseña al Animon una skill que no aprende por nivel (lista "memo" original)
func aprender_memo(m) -> Dictionary:
	var conocidas := {}
	for s in m.aprendibles():
		conocidas[s["nombre"]] = true
	var opciones := []
	for s in Data.animon[m.id].get("memo", []):
		if int(s["poder"]) > 0 and not conocidas.has(s["nombre"]):
			opciones.append(s)
	if opciones.is_empty():
		return {}
	var s: Dictionary = opciones[randi() % opciones.size()]
	m.extra_skills.append(s)
	return s

func entrenar(m, n: int) -> void:
	m.bonus_cap += n
	subir(m, n)

func subir(m, n: int) -> void:
	n = clamp(nivel_max(m) - m.nivel, 0, n)
	if n <= 0:
		return
	var antes := []
	var pool_antes := []
	for s in m.aprendibles():
		pool_antes.append(s["nombre"])
	for s in m.skills:
		antes.append(s["nombre"])
	for k in m.apoyo:
		for s in m.apoyo[k]:
			antes.append(s["nombre"])
	m.nivel += n
	intentar_evolucion(m)
	m.refrescar_skills()
	if Opciones.g("auto_skills"):
		for s in m.skills:
			if not antes.has(s["nombre"]):
				aprendio.emit(m, s)
	else:
		# modo manual: cada skill nueva pide elegir qué skill reemplazar
		for s in m.aprendibles():
			if not pool_antes.has(s["nombre"]) and not m.fijadas.has(s["nombre"]) and not m.rechazadas.has(s["nombre"]):
				if m.fijadas.size() < Config.i("equipo", "skills_activas"):
					m.fijadas.append(s["nombre"])
					m.refrescar_skills()
					aprendio.emit(m, s)
				else:
					skill_nueva.emit(m, s)
	for k in m.apoyo:
		for s in m.apoyo[k]:
			if not antes.has(s["nombre"]):
				aprendio.emit(m, s)
	equipo_cambiado.emit()

## Evolución por nivel con las condiciones originales (clima, capturas, región)
func intentar_evolucion(m) -> bool:
	for e in Data.animon[m.id]["evoluciona"]:
		if m.nivel >= int(e["nivel"]) and not evo_ok(e):
			_avisar_condicion(m, e)
		if m.nivel >= int(e["nivel"]) and evo_ok(e):
			var viejo: String = m.id
			m.setup(e["a"], m.nivel)
			m.destello()
			recalcular_sinergias()
			evoluciono.emit(viejo, m.id)
			return true
	return false

## Evolución esperando su condición: avisar una vez y pedir al clima que la favorezca
var _avisados := {}
func _avisar_condicion(m, e: Dictionary) -> void:
	var c: Dictionary = e.get("condicion", {})
	if c.has("clima") and clima != null:
		for x in c["clima"]:
			if not clima.preferir.has(x):
				clima.preferir.append(x)
	if not _avisados.has(m.id):
		_avisados[m.id] = true
		aviso_evolucion.emit("%s está listo para evolucionar %s" % [Data.animon[m.id]["nombre"], c.get("texto", "")])

func evo_ok(e: Dictionary) -> bool:
	var c: Dictionary = e.get("condicion", {})
	if c.has("clima") and clima != null and not c["clima"].has(clima.actual):
		return false
	if c.has("capturas") and Meta.contador("capturas") < int(c["capturas"]):
		return false
	if c.has("region") and mapa != null and mapa.activo and mapa.def.get("region", "") != c["region"]:
		return false
	return true

## Al cambiar el clima o la zona, revisar evoluciones pendientes
func revisar_evoluciones() -> void:
	for m in equipo:
		if not m.caido and intentar_evolucion(m):
			m.refrescar_skills()
	equipo_cambiado.emit()

func subir_todos(n: int) -> void:
	for m in equipo:
		subir(m, n)

# ---------------------------------------------------------------- bucle
var escolta = null
var _sinergias := {}

func actualizar(delta: float) -> void:
	if mapa != null and mapa.activo:
		for m in equipo:
			if m.global_position.distance_to(tamer.global_position) > Config.f("mapa", "teletransporte_dist"):
				m.global_position = mapa.cercano_transitable(tamer.global_position + Vector2(randf_range(-30, 30), 24))
	_elegir_escolta()
	var en_formacion := []
	for m in equipo:
		if m.caido:
			_reanimacion(m, delta)
			continue
		m.q_t += delta
		m.q_debil_t -= delta
		m.q_stun_t -= delta
		m.t_decidir -= delta
		if m.t_decidir <= 0.0:
			m.t_decidir = Config.f("ia", "decidir_cada_seg")
			_decidir(m)
		if m.modo == "formacion":
			en_formacion.append(m)
		else:
			_mover_tactico(m, delta)
		_atacar(m, delta)
		m.cd_apoyo -= delta
		if m.cd_apoyo <= 0.0:
			_apoyo(m)
	_formacion(en_formacion, delta)
	_separar()

## IA TÁCTICA POR ROL: decide modo y objetivo de cada Animon
func _decidir(m) -> void:
	var I := Config.seccion("ia")
	var pt: Vector2 = tamer.global_position
	var lejos: bool = m.global_position.distance_to(pt) > float(I["correa"])
	if lejos or m.frac_pv() < float(I["retirada_umbral"]):
		m.modo = "formacion"
		m.objetivo = null
		return
	var caza := float(I["radio_caza"])
	match m.rol:
		"sanador":
			var herido = _mas_herido(Config.f("roles", "cura_umbral"), false)
			if herido != null and herido != m and herido.global_position.distance_to(pt) < float(I["correa"]):
				m.modo = "auxilio"
				m.objetivo = herido
			else:
				m.modo = "formacion"
				m.objetivo = null
		"tanque":
			if m == escolta:
				m.modo = "escolta"
				m.objetivo = spawner.cercano(pt, caza)
			else:
				var duro = _mas_duro(pt, caza)
				m.objetivo = duro if duro != null else spawner.cercano(pt, caza * 0.7)
				m.modo = "combate" if m.objetivo != null else "formacion"
		"especialista":
			var duro = _mas_duro(pt, caza)
			m.objetivo = duro if duro != null else _grupo(pt, caza)
			m.modo = "combate" if m.objetivo != null else "formacion"
		_:
			m.objetivo = spawner.cercano(pt, caza)
			m.modo = "combate" if m.objetivo != null else "formacion"

func _mover_tactico(m, delta: float) -> void:
	var I := Config.seccion("ia")
	var pt: Vector2 = tamer.global_position
	var obj = m.objetivo
	var destino := pt
	match m.modo:
		"escolta":
			var dir := Vector2.RIGHT.rotated(_angulo)
			if obj != null and is_instance_valid(obj) and obj.activo:
				dir = (obj.global_position - pt).normalized()
			destino = pt + dir * float(I["escolta_dist"])
		"auxilio":
			if obj == null or not is_instance_valid(obj) or obj.caido:
				m.modo = "formacion"
				return
			destino = obj.global_position + (pt - obj.global_position).normalized() * 22.0
		_:
			if obj == null or not is_instance_valid(obj) or not obj.activo:
				m.modo = "formacion"
				m.objetivo = null
				return
			var ideal: float = obj.radio + 6.0 if _prefiere_contacto(m) else float(I["distancia_ideal"])
			var desde: Vector2 = (m.global_position - obj.global_position)
			if desde.length() < 1.0:
				desde = Vector2.RIGHT
			destino = obj.global_position + desde.normalized() * ideal
	# correa: nunca más lejos de Trey que lo configurado
	var correa := float(I["correa"])
	if destino.distance_to(pt) > correa:
		destino = pt + (destino - pt).normalized() * correa
	m.mover_hacia(destino, delta, m.velocidad())

func _prefiere_contacto(m) -> bool:
	return not m.skills.is_empty() and int(m.skills[0].get("contacto", 0)) == 1

## Ataque automático con las 2 skills de daño: contacto cuerpo a cuerpo, el resto a distancia
func _atacar(m, delta: float) -> void:
	var rango := Config.f("equipo", "rango_ataque")
	var alc := Config.f("ia", "alcance_contacto")
	for k in m.skills.size():
		m.cds[k] -= delta
		if m.cds[k] > 0.0:
			continue
		var s: Dictionary = m.skills[k]
		var obj = null
		if int(s.get("contacto", 0)) == 1:
			obj = spawner.cercano(m.global_position, alc + 24.0)
			if obj != null and m.global_position.distance_to(obj.global_position) > alc + obj.radio:
				obj = null
		else:
			obj = m.objetivo if (m.objetivo != null and is_instance_valid(m.objetivo) and m.objetivo.has_method("es_jefe") and m.objetivo.activo and m.global_position.distance_to(m.objetivo.global_position) <= rango) else spawner.cercano(m.global_position, rango)
		if obj == null:
			m.cds[k] = 0.15
			continue
		var dano: float = combat.dano_skill(m, s, upgrades.mods) * Quirks.mult_dano(m, s, equipo) * mult_equilibrio()
		var ra := rasgo_atributo(m, s, dano)
		s = ra[0]
		dano = ra[1]
		if Quirks.falla(m) or (clima != null and clima.fallo()):
			fx_fallo(m)
		elif int(s.get("contacto", 0)) == 1:
			if skillfx != null:
				skillfx.lanzar(s, m.global_position + Vector2(0, -14), m)
			projectiles.contacto(m, s, obj, dano)
			Audio.skill(str(s.get("id", "")))
		else:
			if skillfx != null:
				skillfx.lanzar(s, m.global_position + Vector2(0, -14), m)
			projectiles.disparar(m, s, obj, dano)
			Audio.skill(str(s.get("id", "")))
		Quirks.al_atacar(m, combat, spawner, dano)
		m.cds[k] = combat.cooldown_skill(m, s, upgrades.mods) * Quirks.mult_cd(m, s)
		# Reloj de arena arcano: el coste de acción puede volver a cero
		if m.lleva("reloj") and randf() < Config.f("equipables", "reloj_prob"):
			m.cds[k] = 0.2
		# Curatodo: recupera PV tras cada acción
		if m.lleva("curatodo"):
			m.curar(m.pv_max * Config.f("equipables", "curatodo_pct"))

func _atributo_al_azar() -> String:
	var l: Array = Config.seccion("atributos")["lista"]
	return l[randi() % l.size()]

## Equipo equilibrado (tutorial original de atributos): +% de daño por cada atributo distinto
func mult_equilibrio() -> float:
	var a := {}
	for m in equipo:
		if m.atributo != "":
			a[m.atributo] = true
	return 1.0 + Config.f("atributos", "equilibrio_por_atributo") * max(0, a.size() - 1)

## Rasgos de atributo (originales): Felicis cura a los aliados, Mestus usa PV para más daño, Furor más daño,
## Horrens ignora resistencias, Sereum asegura el crítico. Se activan con probabilidad al atacar.
func rasgo_atributo(m, s: Dictionary, dano: float) -> Array:
	var At := Config.seccion("atributos")
	if m.atributo == "" or randf() >= float(At["prob_rasgo"]):
		return [s, dano]
	var s2 := s.duplicate()
	match m.atributo:
		"felicis":
			for o in activos():
				o.curar(o.pv_max * float(At["felicis_cura"]))
		"mestus":
			if m.pv > m.pv_max * float(At["mestus_pv"]) * 2.0:
				m.pv -= m.pv_max * float(At["mestus_pv"])
				dano *= float(At["mestus_mult"])
		"furor":
			dano *= float(At["furor_mult"])
		"horrens":
			s2["_horrens"] = true
		"sereum":
			s2["_crit"] = true
	Meta.sumar("rasgo_" + m.atributo)
	if Opciones.g("numeros_dano"):
		combat.fx.texto(m.global_position + Vector2(0, -44), "Rasgo " + m.atributo.capitalize(), Color(1, 0.85, 0.5), 0.6)
	return [s2, dano]

func fx_fallo(m) -> void:
	if Opciones.g("numeros_dano"):
		combat.fx.texto(m.global_position + Vector2(0, -40), "Falló", Color(0.75, 0.75, 0.8), 0.5)

func _elegir_escolta() -> void:
	if escolta != null and is_instance_valid(escolta) and not escolta.caido and escolta.rol == "tanque":
		return
	escolta = null
	var mejor := 0.0
	for m in equipo:
		if not m.caido and m.rol == "tanque" and m.pv_max > mejor:
			mejor = m.pv_max
			escolta = m

## Élite o jefe más cercano a Trey dentro del radio
func _mas_duro(pt: Vector2, radio: float):
	var mejor = null
	var md := radio
	for e in spawner.consultar(pt, radio):
		if e.activo and e.clase != "normal":
			var d: float = e.global_position.distance_to(pt)
			if d < md:
				md = d
				mejor = e
	return mejor

## Enemigo con más vecinos (centro de un grupo) cerca de Trey
func _grupo(pt: Vector2, radio: float):
	var cand: Array = spawner.consultar(pt, radio)
	if cand.is_empty():
		return null
	cand.shuffle()
	var mejor = null
	var mv := -1
	var r := Config.f("ia", "buscar_grupo_radio")
	for i in min(12, cand.size()):
		var e = cand[i]
		var n: int = spawner.consultar(e.global_position, r).size()
		if n > mv:
			mv = n
			mejor = e
	return mejor

func _formacion(lista: Array, delta: float) -> void:
	var d: Vector2 = tamer.dir_input
	if d.length() > 0.2:
		_angulo = lerp_angle(_angulo, d.angle(), clamp(delta * 4.0, 0.0, 1.0))
	var libres := {}
	for g in HUECOS:
		libres[g] = HUECOS[g].duplicate()
	var asignados := {}
	for pasada in 3:
		for m in lista:
			if asignados.has(m):
				continue
			var grupo: String = ORDEN_ROL[m.rol][pasada]
			if not libres[grupo].is_empty():
				asignados[m] = libres[grupo].pop_front()
	for m in asignados:
		m.mover_hacia(tamer.global_position + asignados[m].rotated(_angulo), delta, max(m.velocidad() * 1.6, 260.0))

## Separación entre Animon para que no se encimen
func _separar() -> void:
	var sep := Config.f("ia", "separacion")
	var act := activos()
	for i in act.size():
		for j in range(i + 1, act.size()):
			var a = act[i]
			var b = act[j]
			var dv: Vector2 = a.global_position - b.global_position
			var dist := dv.length()
			if dist < sep and dist > 0.01:
				var emp := dv / dist * (sep - dist) * 0.5
				a.global_position += emp
				b.global_position -= emp

# ---------------------------------------------------------------- sinergias de tipo
## Adaptación survivor (no es del original): 2+ Animon activos que comparten tipo dan bonus de daño a ese tipo
func recalcular_sinergias() -> void:
	var S := Config.seccion("sinergias")
	var cuenta := {}
	for m in activos():
		var vistos := {}
		for t in Data.animon[m.id]["tipos"]:
			var ti := int(t)
			if ti > 0 and not vistos.has(ti):
				vistos[ti] = true
				cuenta[ti] = cuenta.get(ti, 0) + 1
	_sinergias.clear()
	for t in cuenta:
		if cuenta[t] >= int(S["minimo"]):
			_sinergias[t] = min(float(S["max_bonus"]), (cuenta[t] - 1) * float(S["por_miembro"]))

func sinergia(tipo: int) -> float:
	return 1.0 + float(_sinergias.get(tipo, 0.0))

func sinergias_texto() -> String:
	if _sinergias.is_empty():
		return "Sin sinergias (junta 2 o más Animon del mismo tipo)"
	var p := []
	for t in _sinergias:
		p.append("%s +%d%%" % [Data.tipo_nombre(t), int(_sinergias[t] * 100.0)])
	return "Sinergias: " + ", ".join(p)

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
	# 5) debilitar enemigos con skills de estado originales
	if not usada and not m.estado_skills["debilita"].is_empty():
		var obj = m.objetivo if (m.objetivo != null and is_instance_valid(m.objetivo) and m.objetivo.has_method("es_jefe") and m.objetivo.activo) else spawner.cercano(m.global_position, Config.f("equipo", "rango_ataque"))
		if obj != null:
			var s: Dictionary = m.estado_skills["debilita"][randi() % m.estado_skills["debilita"].size()]
			_usar_estado(m, s, [obj])
			usada = true
			usada_s = s
	# 6) mejorar aliados con skills de estado originales cuando hay combate cerca
	if not usada and not m.estado_skills["mejora"].is_empty() and spawner.cercano(tamer.global_position, Config.f("ia", "radio_caza")) != null:
		var s: Dictionary = m.estado_skills["mejora"][randi() % m.estado_skills["mejora"].size()]
		var objs := [m]
		match int(s["objetivo"]):
			1:
				var act := activos()
				objs = [act[randi() % act.size()]]
			3:
				objs = activos()
		_usar_estado(m, s, objs)
		usada = true
		usada_s = s
	# enfriamiento: base + CD original de la skill usada
	if usada:
		m.cd_apoyo = float(R["apoyo_cd_base"]) * (1.0 + float(usada_s.get("cd", 0)) * float(R["apoyo_cd_por_cd"]))
	else:
		m.cd_apoyo = 1.0

## Usa una skill de estado: aplica sus efectos originales a cada objetivo (y en área si la skill es AoE)
func _usar_estado(m, s: Dictionary, objs: Array) -> void:
	var lista := objs.duplicate()
	if int(s.get("aoe", 0)) > 0 and not objs.is_empty() and objs[0].has_method("es_jefe"):
		lista = spawner.consultar(objs[0].global_position, Config.f("estados", "radio_area_apoyo"))
	for o in lista:
		combat.aplicar_efectos(s, m, o)
	if not objs.is_empty():
		combat.fx.onda(objs[0].global_position + Vector2(0, -10), Data.TIPO_COLOR[int(s["tipo"])], 28.0)
	uso_apoyo.emit(m, s, objs[0] if not objs.is_empty() else m)

func _sin_curas(s: Dictionary) -> Dictionary:
	var c := s.duplicate()
	c["efectos"] = s.get("efectos", []).filter(func(e): return e.get("clase", "") != "ChangeHP")
	return c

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
	total *= m.estados.producto("curacion") * Quirks.mult_cura(equipo) * (objetos.mult_entrenamiento(2) if objetos != null else 1.0)
	if m.lleva("tirita"):
		total *= 1.0 + Config.f("equipables", "tirita")
	obj.curar(total)
	if m.quirk == "Healarge":
		m.q_bono = min(Quirks.q("healarge_max"), m.q_bono + total / max(m.pv_max, 1.0) * Quirks.q("healarge"))
	if obj != tamer:
		combat.aplicar_efectos(_sin_curas(s), m, obj)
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
	recalcular_sinergias()
	cayo.emit(m)
	_revisar_emergencia()
	equipo_cambiado.emit()

func _al_reanimar(m) -> void:
	recalcular_sinergias()
	reanimado.emit(m)
	_revisar_emergencia()
	equipo_cambiado.emit()

func _revisar_emergencia() -> void:
	var todos := not equipo.is_empty() and activos().is_empty()
	if todos != en_emergencia:
		en_emergencia = todos
		emergencia.emit(todos)
