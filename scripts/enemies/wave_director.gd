extends Node
## WaveDirector: decide cuántos enemigos, de qué especie y nivel, hordas, élites y jefes según el tiempo.

signal aviso(texto: String)
signal jefe_aparecio(enemigo, final: bool)

var mapa = null
var clima = null
var run
var spawner
var tamer
var camara: Camera2D
var _pool_especies: Array = []
var _jefes_hechos := 0
var _horda_t := 0.0
var _elite_t := 0.0
var jefe_final = null
var sin_jefes := false  # 0.15: combates de la historia (el jefe lo pone la historia)
var jefe_actual = null
var _spawn_acc := 0.0
var _manada_t := 0.0
var _evanescente_t := 0.0
var segador = null

func setup(p_run, p_spawner, p_tamer, p_camara: Camera2D) -> void:
	run = p_run
	spawner = p_spawner
	tamer = p_tamer
	camara = p_camara
	for a in Data.lista:
		_pool_especies.append(a["id"])
	_pool_especies.sort_custom(func(x, y): return Data.poder_total(x) < Data.poder_total(y))
	_horda_t = Config.f("partida", "horda_primera_seg")
	_manada_t = Config.f("comportamientos", "manada_desde_seg")
	_evanescente_t = Config.f("evanescentes", "desde_seg")
	_elite_t = 0.0

func punto_aparicion() -> Vector2:
	var vp := camara.get_viewport_rect().size / camara.zoom
	var r := vp.length() * 0.5 + 40.0
	if mapa != null and mapa.activo:
		return mapa.punto_en_anillo(tamer.global_position, r, r + 160.0)
	return tamer.global_position + Vector2.RIGHT.rotated(randf() * TAU) * r

func nivel_enemigo() -> int:
	var extra: int = int(mapa.def.get("nivel_extra", 0)) if mapa != null else 0
	extra += Config.i("progreso_mapa", "nivel_extra_por_estrella") * estrellas_extra()
	return 1 + extra + int(run.minuto() * Config.f("enemigos", "nivel_por_min")) + randi() % 2

func especies_disponibles() -> int:
	var n := Config.i("enemigos", "especies_inicio") + int(run.minuto() * Config.f("enemigos", "especies_por_min"))
	return clamp(n, 1, _pool_especies.size())

## Especies propias del mapa (SpawnMaps originales) con prioridad, mezcladas con el resto del pool
func especies_mapa() -> Array:
	if mapa == null or not mapa.activo:
		return []
	var l: Array = mapa.def.get("especies", []).filter(func(x): return Data.animon.has(x))
	if clima != null and clima.noche:
		l = l.filter(func(x): return not Data.animon[x].get("solo_dia", false))
	return l

func especie_aleatoria() -> String:
	var propias := especies_mapa()
	if not propias.is_empty() and randf() < Config.f("mapa", "especies_propias"):
		# las primeras del pool (más débiles) al principio; el resto se abre con el tiempo
		propias.sort_custom(func(x, y): return Data.poder_total(x) < Data.poder_total(y))
		var n: int = clamp(2 + int(run.minuto() / 2.0), 1, propias.size())
		return propias[randi() % n]
	return _pool_especies[randi() % especies_disponibles()]

## Especie débil para invocaciones (la mitad más baja de las disponibles)
func especie_debil() -> String:
	return _pool_especies[randi() % max(1, especies_disponibles() / 2)]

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
	_manadas(delta)
	_evanescentes(delta)
	_segador()

## Manadas: grupos de la misma especie que llegan juntos y se mueven en bloque
func _manadas(delta: float) -> void:
	_manada_t -= delta
	if _manada_t > 0.0:
		return
	var C := Config.seccion("comportamientos")
	_manada_t = float(C["manada_cada_seg"])
	var id := especie_aleatoria()
	var rango: Array = C["manada_cantidad"]
	var n := randi_range(int(rango[0]), int(rango[1]))
	var base := punto_aparicion()
	for i in n:
		spawner.crear(id, nivel_enemigo(), base + Vector2(randf_range(-30, 30), randf_range(-30, 30)), "normal", {"comportamiento": "manada"})
	aviso.emit("¡Una manada de %s!" % Data.animon[id]["nombre"])

## Animon evanescentes (originales): aparecen un rato, parpadean entre visibles e intangibles y se van
func _evanescentes(delta: float) -> void:
	_evanescente_t -= delta
	if _evanescente_t > 0.0:
		return
	var V := Config.seccion("evanescentes")
	_evanescente_t = float(V["cada_seg"]) / (Config.f("ciclo", "noche_evanescentes") if clima != null and clima.noche else 1.0)
	for i in int(V["cantidad"]):
		var id := especie_aleatoria()
		var e = spawner.crear(id, nivel_enemigo() + 2, punto_aparicion(), "normal", {"evanescente": true, "arquetipo": ""})
		e.set_meta("vida_max", float(V["vida_seg"]))
		aviso.emit("Un %s evanescente apareció..." % Data.animon[id]["nombre"])

## Segador: si el jefe final sigue vivo pasado el tiempo del mapa, llega un enemigo imparable
func _segador() -> void:
	if segador != null or run.tiempo < run.duracion + Config.f("segador", "tras_seg"):
		return
	var S := Config.seccion("segador")
	var id: String = S["especie"] if Data.animon.has(S["especie"]) else _pool_especies[-1]
	segador = spawner.crear(id, 99, punto_aparicion(), "normal", {"segador": true, "arquetipo": ""})
	aviso.emit("¡El Segador ha llegado! Derrota al jefe final o huye")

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
		if mapa != null and mapa.activo:
			pos = mapa.cercano_transitable(pos)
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
	if sin_jefes:
		return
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
		var J := Config.seccion("jefe")
		j.pv_max *= float(J.get("final_pv_mult", 1.0))
		j.pv = j.pv_max
		j.fase_min = float(J.get("fase_min_seg_final", 0.0)) / float(max(1, j.fases))
	jefe_actual = j
	aviso.emit("¡Jefe%s: %s salvaje!" % [" final" if final else "", Data.animon[id]["nombre"]])
	jefe_aparecio.emit(j, final)

func es_jefe_final(e) -> bool:
	return e == jefe_final

## Guardado (0.11): jefes ya superados. Si el último jefe seguía vivo, vuelve a aparecer al cargar.
func jefes_para_guardar() -> int:
	var vivo: bool = jefe_actual != null and is_instance_valid(jefe_actual) and jefe_actual.activo and jefe_actual.clase == "jefe"
	return _jefes_hechos - (1 if vivo else 0)

func restaurar_jefes(n: int) -> void:
	_jefes_hechos = max(0, n)

## Estrellas por encima de la dificultad base del mapa (0.14)
func estrellas_extra() -> int:
	if mapa == null or mapa.def.is_empty() or Data.estrellas <= 0:
		return 0
	return max(0, Data.estrellas - int(mapa.def.get("dificultad", 1)))
