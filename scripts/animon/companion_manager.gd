extends Node
## CompanionManager: equipo de Animon, formación, ataques automáticos, niveles y evolución.

signal equipo_cambiado
signal evoluciono(viejo: String, nuevo: String)
signal aprendio(companion, skill: Dictionary)

const Companion := preload("res://scripts/animon/companion.gd")

var equipo: Array = []
var mundo: Node2D
var tamer
var combat
var projectiles
var spawner
var upgrades
var run

func setup(p_mundo: Node2D, p_tamer, p_combat, p_projectiles, p_spawner, p_upgrades, p_run) -> void:
	run = p_run
	mundo = p_mundo
	tamer = p_tamer
	combat = p_combat
	projectiles = p_projectiles
	spawner = p_spawner
	upgrades = p_upgrades

func maximo() -> int:
	return Config.i("equipo", "max")

func lleno() -> bool:
	return equipo.size() >= maximo()

func agregar(id: String, nv: int):
	var m = Companion.new()
	m.position = tamer.global_position + Vector2(randf_range(-20, 20), 20)
	mundo.add_child(m)
	m.setup(id, nv)
	for k in m.cds.size():
		m.cds[k] = randf() * 0.6 + 0.4 * k
	equipo.append(m)
	m.destello()
	equipo_cambiado.emit()
	return m

func reemplazar(m, id: String, nv: int) -> void:
	m.setup(id, nv)
	m.destello()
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
	equipo_cambiado.emit()

func subir_todos(n: int) -> void:
	for m in equipo:
		subir(m, n)

func actualizar(delta: float) -> void:
	var dist := Config.f("equipo", "distancia_formacion")
	var rango := Config.f("equipo", "rango_ataque")
	for i in equipo.size():
		var m = equipo[i]
		m.mover_hacia(tamer.punto_trail(dist * (i + 1)), delta)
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
