extends Node

const Meta := preload("res://scripts/meta/meta.gd")
## EnemySpawner: crea/recicla enemigos (pooling), los mueve, separa y gestiona el contacto con Trey.

const Enemy := preload("res://scripts/enemies/enemy.gd")
const Pool := preload("res://scripts/core/pool.gd")
const Grid := preload("res://scripts/core/spatial_grid.gd")

var activos: Array = []
var total_creados := 0
var grid
var mundo: Node2D
var tamer
var companions
var combat
var _pool

func setup(p_mundo: Node2D, p_tamer) -> void:
	mundo = p_mundo
	tamer = p_tamer

func conectar(p_companions, p_combat) -> void:
	companions = p_companions
	combat = p_combat
	grid = Grid.new(Config.f("enemigos", "celda_grid"))
	_pool = Pool.new(func(): return Enemy.new(), mundo)

func crear(id: String, nv: int, pos: Vector2, clase := "normal"):
	Meta.ver(id)
	var e = _pool.obtener()
	total_creados += 1
	e.global_position = pos
	e.setup(id, nv, clase)
	activos.append(e)
	return e

func liberar(e) -> void:
	if not e.activo:
		return
	e.activo = false
	activos.erase(e)
	_pool.liberar(e)

func cantidad() -> int:
	return activos.size()

func actualizar(delta: float, reubicar: Callable) -> void:
	grid.limpiar()
	var pj: Vector2 = tamer.global_position
	var despawn := Config.f("enemigos", "distancia_despawn")
	var contacto := Config.f("supervivencia", "radio_contacto")
	var provoc: Array = companions.provocadores() if companions else []
	var vivos: Array = companions.activos() if companions else []
	for e in activos:
		if not e.activo:
			continue
		# objetivo: Trey, salvo que un tanque/provocador lo atraiga
		var obj := pj
		for p in provoc:
			if e.global_position.distance_to(p[0].global_position) <= p[1]:
				obj = p[0].global_position
				break
		e.paso(obj, delta)
		if not e.estados.lista.is_empty():
			var dot: float = e.estados.actualizar(delta)
			if dot > 0.0:
				combat.golpear_directo(e, dot)
				if not e.activo:
					continue
		grid.insertar(e, e.global_position)
		var d: float = e.global_position.distance_to(pj)
		if d < e.radio + 10.0 and e.aturdido <= 0.0 and tamer.sigilo <= 0.0:
			tamer.recibir_dano(e.dano_contacto)
		elif d > despawn and not e.es_jefe():
			e.global_position = reubicar.call()
		for m in vivos:
			if e.aturdido <= 0.0 and not m.caido and m.invuln <= 0.0 and e.global_position.distance_to(m.global_position) < e.radio + contacto:
				combat.dano_a_companion(e, m)
	_separar()

func _separar() -> void:
	var celdas: Dictionary = grid.celdas()
	for cel in celdas:
		var l: Array = celdas[cel]
		if l.size() < 2:
			continue
		for i in range(l.size()):
			var a = l[i]
			for j in range(i + 1, min(l.size(), i + 6)):
				var b = l[j]
				var dv: Vector2 = a.global_position - b.global_position
				var dist := dv.length()
				var minimo: float = (a.radio + b.radio) * 0.8
				if dist < minimo and dist > 0.01:
					var emp := dv / dist * (minimo - dist) * 0.5
					a.global_position += emp
					b.global_position -= emp

## TargetingSystem: enemigo más cercano dentro del rango (usa el grid)
func cercano(pos: Vector2, rango: float):
	var mejor = null
	var md := rango * rango
	for e in grid.consultar(pos, rango):
		var d: float = pos.distance_squared_to(e.global_position)
		if d < md and e.activo:
			md = d
			mejor = e
	return mejor

func consultar(pos: Vector2, r: float) -> Array:
	return grid.consultar(pos, r)
