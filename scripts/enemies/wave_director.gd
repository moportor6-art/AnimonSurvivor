extends Node
## WaveDirector: decide cuántos enemigos, de qué especie y nivel, hordas, élites y jefes según el tiempo.

signal aviso(texto: String)
signal jefe_aparecio(enemigo, final: bool)

var run
var spawner
var tamer
var camara: Camera2D
var _pool_especies: Array = []
var _jefes_hechos := 0
var _horda_t := 0.0
var _elite_t := 0.0
var jefe_final = null
var jefe_actual = null
var _spawn_acc := 0.0

func setup(p_run, p_spawner, p_tamer, p_camara: Camera2D) -> void:
	run = p_run
	spawner = p_spawner
	tamer = p_tamer
	camara = p_camara
	for a in Data.lista:
		_pool_especies.append(a["id"])
	_pool_especies.sort_custom(func(x, y): return Data.poder_total(x) < Data.poder_total(y))
	_horda_t = Config.f("partida", "horda_primera_seg")
	_elite_t = 0.0

func punto_aparicion() -> Vector2:
	var vp := camara.get_viewport_rect().size / camara.zoom
	var r := vp.length() * 0.5 + 40.0
	return tamer.global_position + Vector2.RIGHT.rotated(randf() * TAU) * r

func nivel_enemigo() -> int:
	return 1 + int(run.minuto() * Config.f("enemigos", "nivel_por_min")) + randi() % 2

func especies_disponibles() -> int:
	var n := Config.i("enemigos", "especies_inicio") + int(run.minuto() * Config.f("enemigos", "especies_por_min"))
	return clamp(n, 1, _pool_especies.size())

func especie_aleatoria() -> String:
	return _pool_especies[randi() % especies_disponibles()]

func objetivo() -> int:
	var E := Config.seccion("enemigos")
	return int(min(float(E["objetivo_base"]) + run.minuto() * float(E["objetivo_por_min"]), float(E["max_activos"])))

func actualizar(delta: float) -> void:
	# frecuencia de aparición limitada por segundo (escala con el tiempo)
	var E := Config.seccion("enemigos")
	_spawn_acc = min(_spawn_acc + delta * (float(E["spawn_por_seg_base"]) + run.minuto() * float(E["spawn_por_seg_por_min"])), 30.0)
	var obj := objetivo()
	while spawner.cantidad() < obj and _spawn_acc >= 1.0:
		spawner.crear(especie_aleatoria(), nivel_enemigo(), punto_aparicion())
		_spawn_acc -= 1.0
	_hordas(delta)
	_elites(delta)
	_jefes()

func _hordas(delta: float) -> void:
	_horda_t -= delta
	if _horda_t > 0.0:
		return
	_horda_t = Config.f("partida", "horda_cada_seg")
	var id := especie_aleatoria()
	aviso.emit("¡Horda de %s!" % Data.animon[id]["nombre"])
	var cant := Config.i("partida", "horda_cantidad") + int(run.minuto() * Config.f("partida", "horda_cantidad_por_min"))
	var ang := randf() * TAU
	for i in cant:
		var pos: Vector2 = tamer.global_position + Vector2.RIGHT.rotated(ang + randf_range(-0.5, 0.5)) * randf_range(380, 460)
		spawner.crear(id, nivel_enemigo(), pos)

func _elites(delta: float) -> void:
	if run.tiempo < Config.f("partida", "elites_desde_seg"):
		return
	_elite_t -= delta
	if _elite_t > 0.0:
		return
	var P := Config.seccion("partida")
	var minutos_elite: float = (run.tiempo - float(P["elites_desde_seg"])) / 60.0
	_elite_t = max(float(P["elite_cada_seg_min"]), float(P["elite_cada_seg"]) - minutos_elite * float(P["elite_reduccion_por_min"]))
	var id := especie_aleatoria()
	spawner.crear(id, nivel_enemigo() + Config.i("elite", "niveles_extra"), punto_aparicion(), "elite")
	aviso.emit("¡Un %s élite apareció!" % Data.animon[id]["nombre"])

func _jefes() -> void:
	var tiempos: Array = Config.g("partida", "jefes_seg", [])
	if _jefes_hechos >= tiempos.size() or run.tiempo < float(tiempos[_jefes_hechos]):
		return
	_jefes_hechos += 1
	var k := Config.i("jefe", "candidatos_fuertes")
	var fuertes := _pool_especies.slice(max(0, _pool_especies.size() - k), _pool_especies.size())
	var id: String = fuertes[randi() % fuertes.size()]
	var j = spawner.crear(id, nivel_enemigo() + Config.i("jefe", "niveles_extra"), punto_aparicion(), "jefe")
	var final := _jefes_hechos == tiempos.size()
	if final:
		jefe_final = j
	jefe_actual = j
	aviso.emit("¡Jefe%s: %s salvaje!" % [" final" if final else "", Data.animon[id]["nombre"]])
	jefe_aparecio.emit(j, final)

func es_jefe_final(e) -> bool:
	return e == jefe_final
