extends Node
## LootSystem: botín al derrotar enemigos (gemas, curas, Bilias), imán y recogida.

signal recogido(tipo: String, valor: float, especie: String, nivel: int)

const Pickup := preload("res://scripts/progression/pickup.gd")
const Pool := preload("res://scripts/core/pool.gd")

var activos: Array = []
var tamer
var upgrades
var capture
var _pool
var bloqueado := false

func setup(mundo: Node2D, p_tamer, p_upgrades, p_capture) -> void:
	tamer = p_tamer
	upgrades = p_upgrades
	capture = p_capture
	_pool = Pool.new(func(): return Pickup.new(), mundo)

func soltar(tipo: String, pos: Vector2, valor: float, especie := "", nv := 1) -> void:
	if tipo == "xp" and activos.size() > Config.i("xp", "max_gemas"):
		var p0 = _gema_cercana(pos)
		if p0 != null:
			p0.sumar_xp(valor)
			return
	var p = _pool.obtener()
	p.global_position = pos
	p.setup(tipo, valor, especie, nv)
	activos.append(p)

func _gema_cercana(pos: Vector2):
	var mejor = null
	var md := INF
	for q in activos:
		if q.tipo == "xp":
			var d: float = q.global_position.distance_squared_to(pos)
			if d < md:
				md = d
				mejor = q
	return mejor

func contar(tipo: String) -> int:
	var n := 0
	for p in activos:
		if p.tipo == tipo:
			n += 1
	return n

## Reparto de botín según la clase del enemigo derrotado
## Un ladrón se lleva una gema del suelo
func robar(p) -> void:
	activos.erase(p)
	_pool.liberar(p)

func al_derrotar(info: Dictionary) -> void:
	var X := Config.seccion("xp")
	var pos: Vector2 = info["pos"]
	var nv: int = info["nivel"]
	var gema := float(X["gema_base"]) + nv * float(X["gema_por_nivel"])
	var e = info.get("enemigo")
	if e != null:
		# Animon perdido: siempre deja su Bilia perdida
		if e.perdido:
			soltar("bilia", pos + Vector2(0, -10), 1.0, info["id"], nv)
			for i in int(Config.f("perdidos", "xp_mult")):
				soltar("xp", pos + Vector2(randf_range(-20, 20), randf_range(-20, 20)), gema * 2.0)
		if e.evanescente:
			for i in int(Config.f("evanescentes", "xp_mult")):
				soltar("xp", pos + Vector2(randf_range(-24, 24), randf_range(-24, 24)), gema * 2.0)
		if e.robado > 0:
			soltar("xp", pos + Vector2(6, 6), e.robado * Config.f("comportamientos", "ladron_bonus"))
		if e.perdido or e.evanescente:
			return
	match info["clase"]:
		"jefe":
			soltar("bilia", pos + Vector2(-20, 0), 0, info["id"], nv)
			soltar("cura", pos + Vector2(20, 0), Config.f("curacion", "cura_jefe"))
			for i in Config.i("jefe", "gemas"):
				soltar("xp", pos + Vector2(randf_range(-40, 40), randf_range(-40, 40)), gema * 6.0)
		"elite":
			for i in Config.i("elite", "gemas"):
				soltar("xp", pos + Vector2(randf_range(-24, 24), randf_range(-24, 24)), gema * 3.0)
			if randf() < Config.f("elite", "prob_cura"):
				soltar("cura", pos + Vector2(14, 0), Config.f("curacion", "cura_elite"))
			if randf() < Config.f("elite", "prob_bilia") and capture.puede_soltar(info["id"], contar("bilia")):
				soltar("bilia", pos + Vector2(0, -6), 0, info["id"], nv)
				capture.registrar_bilia()
		_:
			soltar("xp", pos, gema)
			if randf() < Config.f("curacion", "prob_comun"):
				soltar("cura", pos + Vector2(8, 0), Config.f("curacion", "cura_comun"))
			var aturdido: bool = info.has("enemigo") and info["enemigo"].aturdido > 0.0
			var pasivo: bool = info.has("enemigo") and info["enemigo"].comportamiento == "pasivo"
			if capture.puede_soltar(info["id"], contar("bilia")) and randf() < capture.probabilidad(info["id"]) * (Config.f("holoken", "captura_aturdido_mult") if aturdido else 1.0) * (Config.f("comportamientos", "pasivo_captura_mult") if pasivo else 1.0):
				soltar("bilia", pos + Vector2(0, -6), 0, info["id"], nv)
				capture.registrar_bilia()

func actualizar(delta: float) -> void:
	if bloqueado:
		return
	var X := Config.seccion("xp")
	var pj: Vector2 = tamer.global_position + Vector2(0, -16)
	var iman: float = upgrades.mods["iman"]
	var quedan := []
	for i in activos.size():
		var p = activos[i]
		if bloqueado:
			quedan.append(p)
			continue
		var d: float = p.global_position.distance_to(pj)
		var r := iman * (float(X["iman_bilia_mult"]) if p.tipo == "bilia" else 1.0)
		if p.tipo == "cofre":
			r = float(X["radio_recoger"]) * 1.6
		if d < r or p.atraido:
			p.atraido = true
			p.global_position = p.global_position.move_toward(pj, float(X["vel_atraccion"]) * delta)
		if d < float(X["radio_recoger"]) * (1.6 if p.tipo == "cofre" else 1.0):
			_pool.liberar(p)
			recogido.emit(p.tipo, p.valor, p.especie, p.nivel)
		else:
			quedan.append(p)
	activos = quedan
