extends Node
## EnemySpawner: crea/recicla enemigos (pooling), los mueve, separa y gestiona el contacto con Trey.

const Enemy := preload("res://scripts/enemies/enemy.gd")
const Pool := preload("res://scripts/core/pool.gd")
const Grid := preload("res://scripts/core/spatial_grid.gd")

var activos: Array = []
var total_creados := 0
var grid
var mundo: Node2D
var tamer
var _pool

func setup(p_mundo: Node2D, p_tamer) -> void:
	mundo = p_mundo
	tamer = p_tamer
	grid = Grid.new(Config.f("enemigos", "celda_grid"))
	_pool = Pool.new(func(): return Enemy.new(), mundo)

func crear(id: String, nv: int, pos: Vector2, clase := "normal"):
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
	for e in activos:
		e.paso(pj, delta)
		grid.insertar(e, e.global_position)
		var d: float = e.global_position.distance_to(pj)
		if d < e.radio + 10.0:
			tamer.recibir_dano(e.dano_contacto)
		elif d > despawn and not e.es_jefe():
			e.global_position = reubicar.call()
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
