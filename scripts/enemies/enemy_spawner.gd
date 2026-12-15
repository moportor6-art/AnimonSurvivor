extends Node

const Contratos := preload("res://scripts/meta/contratos.gd")

const Meta := preload("res://scripts/meta/meta.gd")
## EnemySpawner: crea/recicla enemigos (pooling), los mueve, separa y gestiona el contacto con Trey.

const Enemy := preload("res://scripts/enemies/enemy.gd")
const Pool := preload("res://scripts/core/pool.gd")
const Grid := preload("res://scripts/core/spatial_grid.gd")

var mapa = null
var clima = null
var activos: Array = []
var total_creados := 0
var grid
var mundo: Node2D
var tamer
var companions
var combat
var _pool
var habilidades
var run

func setup(p_mundo: Node2D, p_tamer) -> void:
	mundo = p_mundo
	tamer = p_tamer

func conectar(p_companions, p_combat) -> void:
	companions = p_companions
	combat = p_combat
	grid = Grid.new(Config.f("enemigos", "celda_grid"))
	_pool = Pool.new(func(): return Enemy.new(), mundo)

func crear(id: String, nv: int, pos: Vector2, clase := "normal", op := {}):
	Meta.ver(id)
	var e = _pool.obtener()
	total_creados += 1
	e.mapa = mapa
	e.global_position = mapa.cercano_transitable(pos) if mapa != null else pos
	e.setup(id, nv, clase, _opciones(id, clase, op))
	if mapa != null and (float(mapa.def.get("pv_mult", 1.0)) != 1.0 or Data.estrellas > 0):
		var extra_e: int = max(0, Data.estrellas - int(mapa.def.get("dificultad", 1))) if Data.estrellas > 0 else 0
		e.pv_max *= float(mapa.def.get("pv_mult", 1.0)) * (1.0 + Config.f("progreso_mapa", "pv_por_estrella") * extra_e)
		e.pv = e.pv_max
	if clase != "normal" and not e.segador:
		_reforzar(e, clase)
	activos.append(e)
	return e

## 0.18.1: élites y jefes aguantan según el equipo (nivel medio) y las estrellas del mapa, con defensa.
## Un equipo flojo (nivel medio <= nivel_equipo_libre) no los nota.
## balance.json > elite / jefe: pv_por_nivel_equipo, nivel_equipo_libre, pv_por_estrella, defensa, defensa_por_estrella, defensa_max
func _reforzar(e, clase: String) -> void:
	var C := Config.seccion(clase)
	var est: int = max(0, Data.estrellas - int(mapa.def.get("dificultad", 1))) if mapa != null and Data.estrellas > 0 else 0
	var nv_eq: float = companions.nivel_promedio() if companions != null else 1.0
	e.pv_max *= 1.0 + float(C.get("pv_por_nivel_equipo", 0.0)) * maxf(0.0, nv_eq - float(C.get("nivel_equipo_libre", 0.0))) + float(C.get("pv_por_estrella", 0.0)) * est
	e.pv = e.pv_max
	if clase == "jefe":
		e.fase_min = float(C.get("fase_min_seg", 0.0)) / float(max(1, e.fases))
	e.defensa = clampf(float(C.get("defensa", 0.0)) + float(C.get("defensa_por_estrella", 0.0)) * est, 0.0, float(C.get("defensa_max", 0.6)))

## Arquetipo, comportamiento, forma, atributo y variante perdida según datos y tiempo de partida
func _opciones(id: String, clase: String, op: Dictionary) -> Dictionary:
	var r := op.duplicate()
	var At: Dictionary = Config.seccion("atributos")
	if not r.has("atributo"):
		var l: Array = At["lista"]
		r["atributo"] = l[randi() % l.size()]
	if not r.has("forma") and not Data.animon[id].get("formas", []).is_empty() and randf() < Config.f("formas_alternativas", "prob"):
		var fs: Array = Data.animon[id]["formas"]
		r["forma"] = fs[randi() % fs.size()]["id"]
	if clase == "jefe":
		var jo: Dictionary = Config.seccion("jefes_originales").get(id, {})
		r["fases"] = int(jo.get("fases", Config.i("jefe_fases", "defecto")))
		r["rasgo_jefe"] = jo.get("rasgo", "")
		return r
	if clase != "normal" or r.has("arquetipo") or r.get("segador", false) or r.get("evanescente", false):
		return r
	var minuto: float = run.minuto() if run else 0.0
	var I := Config.seccion("arquetipos_ia")
	if minuto >= float(I["desde_min"]) and randf() < min(float(I["prob_max"]), minuto * float(I["prob_por_min"])):
		var cands := arquetipos_posibles(id)
		if not cands.is_empty():
			r["arquetipo"] = cands[randi() % cands.size()]
	var C := Config.seccion("comportamientos")
	var x := randf()
	if x < float(C["prob_ladron"]):
		r["comportamiento"] = "ladron"
	elif x < float(C["prob_ladron"]) + float(C["prob_pasivo"]):
		r["comportamiento"] = "pasivo"
	elif x < float(C["prob_ladron"]) + float(C["prob_pasivo"]) + float(C["prob_huye"]):
		r["comportamiento"] = "huye"
	if Data.tiene_perdido(id) and randf() < Config.f("perdidos", "prob") * Contratos.temporal("perdidos") * (Config.f("ciclo", "noche_perdidos") if clima != null and clima.noche else 1.0):
		r["perdido"] = true
	return r

## Arquetipos que encajan con la especie según sus datos originales (stats y skills)
func arquetipos_posibles(id: String) -> Array:
	var AR := Config.seccion("arquetipos")
	var st: Array = Data.animon[id]["stats"]
	var tipos: Array = Data.animon[id]["tipos"]
	var r := []
	if float(st[5]) >= float(AR["rapido"]["agi_min"]):
		r.append("rapido")
	if float(st[2]) >= float(AR["resistente"]["def_min"]) or float(st[0]) >= 90.0:
		r.append("resistente")
	if not Data.skills_apoyo(id, 99)["cura_aliados"].is_empty():
		r.append("curandero")
	for s in Data.skills_activas(id, 99, 6):
		if int(s.get("contacto", 0)) == 0 and int(s["categoria"]) == 1:
			r.append("distancia")
			break
	for t in tipos:
		if AR["explosivo"]["tipos"].has(int(t)) and not r.has("explosivo"):
			r.append("explosivo")
		if AR["invocador"]["tipos"].has(int(t)) and not r.has("invocador"):
			r.append("invocador")
	var res := []
	for a in r:
		if randf() < float(AR[a]["prob"]) * 5.0:
			res.append(a)
	return res

func liberar(e) -> void:
	if not e.activo:
		return
	e.activo = false
	activos.erase(e)
	_pool.liberar(e)

func cantidad() -> int:
	return activos.size()

## Señuelos (Moka de Ales): [nodo, radio]; los enemigos dentro van a por él e ignoran a Trey
var senuelos: Array = []

func actualizar(delta: float, reubicar: Callable) -> void:
	grid.limpiar()
	var pj: Vector2 = tamer.global_position
	var despawn := Config.f("enemigos", "distancia_despawn")
	var contacto := Config.f("supervivencia", "radio_contacto")
	var provoc: Array = companions.provocadores() if companions else []
	var vivos: Array = companions.activos() if companions else []
	for e in activos.duplicate():
		if not e.activo:
			continue
		# objetivo: Trey, salvo que un tanque/provocador lo atraiga
		var obj := pj
		var distraido := false
		for sn in senuelos:
			if is_instance_valid(sn[0]) and e.global_position.distance_to(sn[0].global_position) <= sn[1] and not e.es_jefe():
				obj = sn[0].global_position + Vector2(sin(e.vida_t * 2.0 + e.get_instance_id()), cos(e.vida_t * 2.0 + e.get_instance_id())) * 22.0
				distraido = true
				break
		for p in provoc:
			if distraido:
				break
			if e.global_position.distance_to(p[0].global_position) <= p[1]:
				obj = p[0].global_position
				break
		e.paso(obj, delta)
		if e.evanescente and e.vida_t > float(e.get_meta("vida_max", 25.0)):
			liberar(e)
			continue
		if habilidades:
			habilidades.actualizar_enemigo(e, delta)
			if not e.activo:
				continue
		if not e.estados.lista.is_empty():
			var dot: float = e.estados.actualizar(delta)
			if dot > 0.0:
				combat.golpear_directo(e, dot)
				if not e.activo:
					continue
		grid.insertar(e, e.global_position)
		var d: float = e.global_position.distance_to(pj)
		var inofensivo: bool = (e.comportamiento == "pasivo" and not e.enojado) or e.intangible()
		if d < e.radio + 10.0 and e.aturdido <= 0.0 and tamer.sigilo <= 0.0 and not inofensivo and not distraido:
			tamer.recibir_dano(e.dano_contacto * e.dano_mult)
		elif d > despawn and not e.es_jefe() and not e.segador:
			if (e.comportamiento == "ladron" and e.robado > 0) or e.evanescente:
				liberar(e)
				continue
			e.global_position = reubicar.call()
		for m in vivos:
			if e.aturdido <= 0.0 and not inofensivo and not m.caido and m.invuln <= 0.0 and e.global_position.distance_to(m.global_position) < e.radio + contacto:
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
