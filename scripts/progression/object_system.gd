extends Node

const Meta := preload("res://scripts/meta/meta.gd")
const Contratos := preload("res://scripts/meta/contratos.gd")
## ObjectSystem: objetos originales de LumenTale (data/objetos.json, extraídos de ItemData).
## - Consumibles: Pociones (cura), Revitabayas (revivir), Disolventes (quitar estados negativos),
##   Repelentes (alejar enemigos) y frutas (mejora permanente de una estadística).
## - Comida (recetas originales): buff de equipo con sus efectos originales (ChangeStat, escudo, PV, PH, XP...).
## - Equipables (objetos de portador): un objeto por Animon, efectos según su descripción original
##   (valores numéricos = adaptación survivor, en balance.json > equipables).
## - Cofres: cajas originales (Oggetti_General_Box*) que aparecen por tiempo y por élites/jefes.
## Uso automático con prioridades (configurable) o manual desde la pieza "objetos" del HUD.

signal cambio
signal usado(id: String, objetivo)
signal cofre_abierto(recompensas: Array, clase: String)
signal memopiedra

const GRUPOS := ["cura", "revivir", "disolvente", "repelente", "comida"]
const GRUPO_NOMBRE := {"cura": "Curar", "revivir": "Revivir", "disolvente": "Disolver", "repelente": "Repeler", "comida": "Comida"}
## bits StatToChange de las frutas → índice de estadística (PV, ATQ, DEF, ATQ.E, DEF.E, AGI)
const BIT_STAT := {1: 0, 2: 1, 4: 2, 8: 3, 16: 4, 32: 5}
const STAT_NOMBRE := ["PV", "ATQ", "DEF", "ATQ.E", "DEF.E", "AGI"]

var mapa = null
var inv := {}            # id -> cantidad (consumibles y comida)
var equipables: Array = []  # ids sin portador todavía
var cds := {}
var _cd_global := 0.0
var repel_t := 0.0
var velocidad_t := 0.0
var _vel_mult := 1.0
var _cofre_t := 0.0
var _instascudo_t := 0.0
var _auto_t := 0.0
var usos := 0
## botín vendible (gemas, materiales, ingredientes): id -> cantidad
var botin := {}
## Piritas: tipo -> cantidad ; entrenamiento: categoría de skill -> cantidad
var piritas := {}
var entrenamiento := {}

var tamer
var companions
var spawner
var loot
var fx
var run
var xp_sys

var bloqueado_desafio := false  # 0.16: desafío «Sin objetos»
func setup(p_tamer, p_companions, p_spawner, p_loot, p_fx, p_run, p_xp) -> void:
	tamer = p_tamer
	companions = p_companions
	spawner = p_spawner
	loot = p_loot
	fx = p_fx
	run = p_run
	xp_sys = p_xp
	for g in GRUPOS:
		cds[g] = 0.0
	_cofre_t = cfg("cofre_cada_seg")
	var ini: Dictionary = Config.seccion("objetos").get("inicial", {})
	for k in ini:
		if Data.objetos.has(k):
			inv[k] = int(ini[k])
	companions.equipo_cambiado.connect(_repartir_equipables)

func cfg(k: String) -> float:
	return float(Config.seccion("objetos")[k])

func eq(k: String) -> float:
	return float(Config.seccion("equipables")[k])

func auto() -> bool:
	return Opciones.g("objetos_auto")

# ---------------------------------------------------------------- clasificación
static func efecto(o: Dictionary, clase: String) -> Dictionary:
	for e in o["efectos"]:
		if e["clase"] == clase:
			return e
	return {}

static func grupo(id: String) -> String:
	var o: Dictionary = Data.objetos[id]
	match o["categoria"]:
		"comida":
			return "comida"
		"equipable":
			return "equipable"
		"pirita", "entrenamiento", "material", "ingrediente", "bilia", "memo", "clave":
			return o["categoria"]
	for e in o["efectos"]:
		match e["clase"]:
			"ChangeHP": return "cura"
			"ReviveAnimon": return "revivir"
			"DispelItemEffect": return "disolvente"
			"RepelItemEffect": return "repelente"
			"IncreaseAnimonStatRoll": return "fruta"
	return ""

## Potencia relativa (para elegir el objeto justo y ordenar)
func potencia(id: String) -> float:
	var o: Dictionary = Data.objetos[id]
	var e := efecto(o, "ChangeHP")
	if not e.is_empty():
		return float(e["Amount"]) / (100.0 if int(e.get("UsesPercentage", 0)) == 1 else cfg("pv_referencia_fija"))
	e = efecto(o, "ReviveAnimon")
	if not e.is_empty():
		return float(e["Amount"]) / 100.0
	e = efecto(o, "DispelItemEffect")
	if not e.is_empty():
		return float(e["Amount"])
	e = efecto(o, "RepelItemEffect")
	if not e.is_empty():
		return float(e["Duration"])
	return float(o.get("precio", 1))

func ids_grupo(g: String) -> Array:
	var r := []
	for id in inv:
		if inv[id] > 0 and grupo(id) == g:
			r.append(id)
	r.sort_custom(func(a, b): return potencia(a) < potencia(b))
	return r

func cantidad_grupo(g: String) -> int:
	var n := 0
	for id in ids_grupo(g):
		n += inv[id]
	return n

## Piritas: +% a las skills de su tipo (la común, a las skills sin tipo)
func mult_pirita(tipo: int) -> float:
	return 1.0 + cfg("pirita_bono") * int(piritas.get(tipo, 0))

## Objetos de entrenamiento: +% por categoría (0 físico: Compi balancín, 1 especial: Magiamuleto, 2 estado: Pelaje grueso)
func mult_entrenamiento(categoria: int) -> float:
	return 1.0 + cfg("entrenamiento_bono") * int(entrenamiento.get(categoria, 0))

## Dinero al vender el botín al terminar la partida
func valor_botin() -> int:
	var v := 0.0
	for id in botin:
		v += float(Data.objetos[id]["precio"]) * botin[id]
	return int(round(v * cfg("venta_factor") * Meta.bono("venta")))

## Objeto que se mostraría/usaría en un grupo (el más fuerte disponible)
func principal(g: String) -> String:
	var l := ids_grupo(g)
	return l[-1] if not l.is_empty() else ""

# ---------------------------------------------------------------- obtener
func obtener(id: String, n := 1) -> void:
	if bloqueado_desafio:
		return
	if not Data.objetos.has(id):
		return
	var g := grupo(id)
	if g == "fruta":
		for i in n:
			_usar_fruta(id)
		return
	if g == "equipable":
		equipables.append(id)
		_repartir_equipables()
		cambio.emit()
		return
	match g:
		"pirita":
			var t := int(Data.objetos[id]["tipo"])
			piritas[t] = int(piritas.get(t, 0)) + n
			cambio.emit()
			return
		"entrenamiento":
			var k := int(Data.objetos[id]["categoria_skill"])
			entrenamiento[k] = int(entrenamiento.get(k, 0)) + n
			cambio.emit()
			return
		"material", "ingrediente":
			botin[id] = int(botin.get(id, 0)) + n
			cambio.emit()
			return
		"memo":
			for i in n:
				memopiedra.emit()
			return
		"bilia":
			inv[id] = int(inv.get(id, 0)) + n
			cambio.emit()
			return
	inv[id] = min(int(inv.get(id, 0)) + n, int(cfg("max_por_objeto")))
	cambio.emit()

## Equipa los objetos libres en el Animon que mejor los aprovecha
func _repartir_equipables() -> void:
	var quedan := []
	for id in equipables:
		var m = _mejor_portador(id)
		if m == null:
			quedan.append(id)
		else:
			equipar(m, id)
	equipables = quedan

func _mejor_portador(id: String):
	var e: Dictionary = Data.objetos[id]["equipa"]
	var mejor = null
	var mp := -INF
	for m in companions.equipo:
		if m.equipado != "":
			continue
		var p := 0.0
		match e["clase"]:
			"carta_tipo", "manual":
				for s in m.skills:
					if int(s["tipo"]) == int(e["tipo"]):
						p += 10.0
			"tirita":
				p = 10.0 if m.rol == "sanador" else 0.0
			"instascudo", "chaqueta", "curatodo":
				p = 10.0 if m.rol == "tanque" else m.stat(0) / 20.0
			"guante", "filoraiz", "garra":
				p = m.stat(1) / 10.0
			"raiztola", "silucadena":
				p = m.stat(3) / 10.0
			"brazalete":
				p = 10.0 if m.rol == "especialista" else 0.0
			_:
				p = m.nivel
		if p > mp:
			mp = p
			mejor = m
	return mejor

func equipar(m, id: String) -> void:
	if m.equipado != "":
		equipables.append(m.equipado)
	m.equipado = id
	if m.lleva("instascudo"):
		_instascudo(m)
	cambio.emit()

func _usar_fruta(id: String) -> void:
	var e := efecto(Data.objetos[id], "IncreaseAnimonStatRoll")
	var bits := int(e.get("StatToChange", 0))
	var activos: Array = companions.activos()
	if activos.is_empty():
		activos = companions.equipo
	if activos.is_empty():
		return
	# la fruta va al Animon que más destaca en esa estadística
	var idx := -1
	for b in BIT_STAT:
		if bits & b:
			idx = BIT_STAT[b]
			break
	var m = activos[0]
	if idx >= 0:
		for a in activos:
			if float(Data.animon[a.id]["stats"][idx]) > float(Data.animon[m.id]["stats"][idx]):
				m = a
	_aplicar_roll(m, bits, float(e.get("Amount", 1)))
	fx.texto(m.global_position + Vector2(0, -56), Data.objetos[id]["nombre"], Color(1, 0.85, 0.4), 1.0)
	usado.emit(id, m)

func _aplicar_roll(m, bits: int, amount: float) -> void:
	var frac: float = m.frac_pv()
	var txt := []
	for b in BIT_STAT:
		if bits & b:
			m.bonus_stat[BIT_STAT[b]] += cfg("fruta_bonus_por_punto") * amount
			txt.append(STAT_NOMBRE[BIT_STAT[b]])
	if not m.caido:
		m.calcular_pv(frac)

# ---------------------------------------------------------------- uso
func puede(g: String) -> bool:
	return cantidad_grupo(g) > 0 and cds[g] <= 0.0 and _cd_global <= 0.0 and not run.terminada

## Usa el mejor objeto del grupo para la situación. manual=true: lo pide el jugador.
func usar(g: String, manual := false) -> bool:
	if not puede(g):
		return false
	var ok := false
	match g:
		"cura": ok = _usar_cura(manual)
		"revivir": ok = _usar_revivir()
		"disolvente": ok = _usar_disolvente(manual)
		"repelente": ok = _usar_repelente()
		"comida": ok = _usar_comida()
	if ok:
		cds[g] = cfg("cd_" + g)
		_cd_global = cfg("cd_global")
		usos += 1
		cambio.emit()
	return ok

func _consumir(id: String) -> void:
	inv[id] -= 1
	if inv[id] <= 0:
		inv.erase(id)

func _cura_de(id: String, obj) -> float:
	var e := efecto(Data.objetos[id], "ChangeHP")
	var a := float(e["Amount"])
	if int(e.get("UsesPercentage", 0)) == 1:
		return obj.pv_max * a / 100.0
	return obj.pv_max * min(1.0, a / cfg("pv_referencia_fija"))

func _usar_cura(manual: bool) -> bool:
	var obj = companions._mas_herido(1.0 if manual else cfg("cura_umbral"), true)
	if obj == null:
		return false
	var falta: float = obj.pv_max - obj.pv
	# el objeto más pequeño que cubre lo que falta; si ninguno, el más fuerte
	var elegido := ""
	for id in ids_grupo("cura"):
		elegido = id
		if _cura_de(id, obj) >= falta:
			break
	var v := _cura_de(elegido, obj)
	obj.curar(v)
	_consumir(elegido)
	fx.texto(obj.global_position + Vector2(0, -60), "%s +%d" % [Data.objetos[elegido]["nombre"], int(v)], Color(0.45, 1, 0.55), 0.9)
	usado.emit(elegido, obj)
	return true

func _usar_revivir() -> bool:
	var obj = null
	for m in companions.equipo:
		if m.caido and (obj == null or m.t_reanimar > obj.t_reanimar):
			obj = m
	if obj == null:
		return false
	var l := ids_grupo("revivir")
	# en emergencia (todos caídos) se usa la más fuerte
	var id: String = l[-1] if companions.en_emergencia else l[0]
	var e := efecto(Data.objetos[id], "ReviveAnimon")
	obj.reanimaciones -= 1  # revivir con objeto no gasta reanimaciones automáticas
	obj.reanimar(float(e["Amount"]) / 100.0)
	_consumir(id)
	fx.texto(obj.global_position + Vector2(0, -60), Data.objetos[id]["nombre"], Color(1, 0.9, 0.5), 1.0)
	usado.emit(id, obj)
	return true

func _negativos(m) -> int:
	var n := 0
	for e in m.estados.lista:
		if not e["positivo"]:
			n += 1
	return n

func _usar_disolvente(manual: bool) -> bool:
	var obj = null
	var mx := 0
	for m in companions.activos():
		var n := _negativos(m)
		if n > mx:
			mx = n
			obj = m
	if obj == null or (not manual and mx < 1):
		return false
	var l := ids_grupo("disolvente")
	var id: String = l[-1] if mx > 1 else l[0]
	var amount := int(efecto(Data.objetos[id], "DispelItemEffect")["Amount"])
	# EX (Amount 999) limpia a todo el equipo
	var lista: Array = companions.activos() if amount > 1 else [obj]
	for m in lista:
		m.estados.disipar(false, amount)
	_consumir(id)
	fx.texto(obj.global_position + Vector2(0, -60), Data.objetos[id]["nombre"], Color(0.7, 0.9, 1), 0.9)
	usado.emit(id, obj)
	return true

func _usar_repelente() -> bool:
	var l := ids_grupo("repelente")
	var id: String = l[0] if repel_t <= 0.0 else l[-1]
	var dur := float(efecto(Data.objetos[id], "RepelItemEffect")["Duration"]) * cfg("repelente_seg_por_seg_original")
	repel_t = max(repel_t, dur)
	_consumir(id)
	fx.onda(tamer.global_position, Color(0.6, 0.9, 1, 0.6), cfg("repelente_radio"))
	fx.texto(tamer.global_position + Vector2(0, -70), Data.objetos[id]["nombre"], Color(0.6, 0.9, 1), 1.0)
	usado.emit(id, tamer)
	return true

## Receta original: sus efectos se aplican a todo el equipo
func _usar_comida() -> bool:
	var l := ids_grupo("comida")
	# la receta más valiosa
	l.sort_custom(func(a, b): return int(Data.objetos[a]["precio"]) < int(Data.objetos[b]["precio"]))
	var id: String = l[-1]
	aplicar_comida(id)
	_consumir(id)
	usado.emit(id, tamer)
	return true

func aplicar_comida(id: String) -> void:
	var dur := cfg("comida_seg")
	var equipo: Array = companions.activos()
	for e in Data.objetos[id]["efectos"]:
		match e["clase"]:
			"ChangeStat":
				var n := float(e.get("Amount", 0))
				for m in equipo:
					m.estados.agregar("stat", n * (2.0 if m.lleva("brazalete") else 1.0), dur, n > 0.0, int(e.get("Stat", 0)))
			"ChangeHP":
				for m in equipo + [tamer]:
					var v: float = m.pv_max * float(e["Amount"]) / 100.0 if int(e.get("UsesPercentage", 0)) == 1 else m.pv_max * min(1.0, float(e["Amount"]) / cfg("pv_referencia_fija"))
					m.curar(v)
			"BattleShieldItemEffect":
				for m in equipo:
					var c: float = m.pv_max * float(e["ShieldStrenght"]) / 100.0 if int(e.get("Percentage", 1)) == 1 else float(e["ShieldStrenght"])
					m.poner_escudo(c, float(e.get("Mitigation", 100.0)), 0.0, float(e.get("Duration", 10)) * Config.f("estados", "seg_por_turno"))
			"ChangeSP":
				for m in equipo:
					m.estados.agregar("prisa", Config.f("estados", "prisa_mult"), dur, true)
			"OverworldSpeedBuffItemEffect":
				_vel_buff(float(e.get("SpeedMultiplier", 1.0)), float(e.get("Duration", 60)) * cfg("velocidad_seg_por_seg_original"))
			"GiveExpAmountItemEffect":
				xp_sys.ganar(float(e.get("ExpAmount", 0)) * cfg("exp_por_exp_original"))
			"MoneyGainBuffItemEffect":
				# sin dinero hasta 0.8: adaptación = más Lumen (experiencia) durante un tiempo
				xp_sys.mult_temporal(float(e.get("Multiplier", 1.0)), float(e.get("Duration", 60)) * cfg("lumen_seg_por_seg_original"))
			"IncreaseAnimonStatRoll":
				for m in equipo:
					_aplicar_roll(m, int(e.get("StatToChange", 0)), float(e.get("Amount", 1)))
	fx.texto(tamer.global_position + Vector2(0, -74), Data.objetos[id]["nombre"], Color(1, 0.8, 0.45), 1.1)

func _vel_buff(mult: float, seg: float) -> void:
	if velocidad_t <= 0.0:
		_vel_mult = mult
		tamer.velocidad *= mult
	velocidad_t = max(velocidad_t, seg)

# ---------------------------------------------------------------- bucle
func actualizar(delta: float) -> void:
	for g in cds:
		cds[g] = max(0.0, cds[g] - delta)
	_cd_global = max(0.0, _cd_global - delta)
	if velocidad_t > 0.0:
		velocidad_t -= delta
		if velocidad_t <= 0.0:
			tamer.velocidad /= _vel_mult
			_vel_mult = 1.0
	if repel_t > 0.0:
		repel_t -= delta
		_repeler(delta)
	_equipables(delta)
	_cofres(delta)
	_auto_t -= delta
	if auto() and _auto_t <= 0.0:
		_auto_t = 0.2
		_decidir_auto()

## Uso inteligente por urgencia (0.11.1). Cada 0,2 s se calcula lo urgente que es cada problema y se usa
## el objeto justo: revivir > curar a Trey > curar Animon > disolvente > repelente > comida.
## La urgencia de curar sube con los PV perdidos y con los enemigos cerca; el umbral baja cuantas más curas
## lleves (con la bolsa llena se cura antes) y Trey pesa más porque su caída termina la partida.
## Una emergencia (Trey o un Animon casi caídos) salta la recarga del grupo. Todo en balance.json > objetos_ia.
func _decidir_auto() -> void:
	if _cd_global > 0.0:
		return
	var IA := Config.seccion("objetos_ia")
	var S := Config.seccion("objetos")
	var cerca: int = spawner.consultar(tamer.global_position, float(IA["radio_amenaza"])).size()
	var amenaza: float = min(1.0, cerca / float(IA["enemigos_amenaza"]))
	# 1) revivir: si el Animon tarda en levantarse o ya no puede, o hay muchos caídos
	var caidos := 0
	for m in companions.equipo:
		if m.caido:
			caidos += 1
	for m in companions.equipo:
		if m.caido and (m.t_reanimar > float(S["revivir_si_faltan_seg"]) or not m.puede_reanimarse() or caidos >= 2):
			if usar("revivir"):
				return
	# 2) curas por urgencia
	var stock := cantidad_grupo("cura")
	if stock > 0:
		var mejor = null
		var mejor_u := 0.0
		for a in companions.activos() + [tamer]:
			var frac: float = (a.pv / a.pv_max) if a == tamer else a.frac_pv()
			var u: float = (1.0 - frac) * (1.0 + amenaza * float(IA["peso_amenaza"])) * (float(IA["peso_trey"]) if a == tamer else 1.0)
			if u > mejor_u:
				mejor_u = u
				mejor = a
		var umbral: float = float(IA["umbral_cura"]) - float(IA["umbral_por_cura"]) * min(stock, 6)
		var frac_m: float = 1.0
		if mejor != null:
			frac_m = (mejor.pv / mejor.pv_max) if mejor == tamer else mejor.frac_pv()
		var emergencia: bool = mejor != null and frac_m < (float(IA["emergencia_trey"]) if mejor == tamer else float(IA["emergencia_animon"]))
		if mejor != null and (mejor_u >= umbral or emergencia):
			if emergencia:
				cds["cura"] = 0.0
			if _curar_objetivo(mejor):
				cds["cura"] = cfg("cd_cura")
				_cd_global = cfg("cd_global")
				usos += 1
				cambio.emit()
				return
	if usar("disolvente"):
		return
	if repel_t <= 0.0 and (tamer.pv / tamer.pv_max < float(IA["repelente_pv"]) or cerca >= int(S["repelente_min_enemigos"]) * 2) and cerca >= int(S["repelente_min_enemigos"]):
		if usar("repelente"):
			return
	if (_hay_amenaza() or amenaza >= 1.0) and usar("comida"):
		return

## Cura a un objetivo concreto con el objeto más pequeño que cubre lo que le falta
func _curar_objetivo(obj) -> bool:
	if cantidad_grupo("cura") <= 0 or cds["cura"] > 0.0:
		return false
	var falta: float = obj.pv_max - obj.pv
	var elegido := ""
	for id in ids_grupo("cura"):
		elegido = id
		if _cura_de(id, obj) >= falta:
			break
	var v := _cura_de(elegido, obj)
	obj.curar(v)
	_consumir(elegido)
	fx.texto(obj.global_position + Vector2(0, -60), "%s +%d" % [Data.objetos[elegido]["nombre"], int(v)], Color(0.45, 1, 0.55), 0.9)
	usado.emit(elegido, obj)
	return true

func _hay_amenaza() -> bool:
	if companions.en_emergencia:
		return true
	for e in spawner.consultar(tamer.global_position, 520.0):
		if e.clase != "normal":
			return true
	return false

func _repeler(delta: float) -> void:
	var r := cfg("repelente_radio")
	for e in spawner.consultar(tamer.global_position, r):
		if e.clase == "jefe":
			continue
		var d: Vector2 = e.global_position - tamer.global_position
		if d.length() < r:
			e.global_position += d.normalized() * cfg("repelente_empuje") * delta

func _equipables(delta: float) -> void:
	_instascudo_t -= delta
	if _instascudo_t <= 0.0:
		_instascudo_t = eq("instascudo_cada_seg")
		for m in companions.activos():
			if m.lleva("instascudo"):
				_instascudo(m)

func _instascudo(m) -> void:
	if m.caido:
		return
	m.poner_escudo(m.pv_max * eq("instascudo_pct") / 100.0, 100.0, 0.0, Config.f("roles", "escudo_dur_seg"))

# ---------------------------------------------------------------- cofres
func _cofres(delta: float) -> void:
	_cofre_t -= delta
	if _cofre_t <= 0.0:
		_cofre_t = cfg("cofre_cada_seg") / (Meta.bono("botin") * Contratos.temporal("botin"))
		var rango: Array = Config.seccion("objetos")["cofre_distancia"]
		var pos: Vector2 = tamer.global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(float(rango[0]), float(rango[1]))
		if mapa != null and mapa.activo:
			pos = mapa.punto_en_anillo(tamer.global_position, float(rango[0]), float(rango[1]))
		soltar_cofre(pos, "normal")

func soltar_cofre(pos: Vector2, clase: String) -> void:
	loot.soltar("cofre", pos, 0, clase)

func al_derrotar(info: Dictionary) -> void:
	var pos: Vector2 = info["pos"]
	# botín original de cada especie (ItemDropInfos: Piritas y objetos de entrenamiento)
	var B := Config.seccion("botin_especie")
	var tabla: Array = Data.animon[info["id"]].get("botin", [])
	if not tabla.is_empty() and randf() < float(B.get(info["clase"], 0.0)) * Meta.bono("botin") * Contratos.temporal("botin"):
		for i in (int(B["cant_jefe"]) if info["clase"] == "jefe" else 1):
			var dr: Dictionary = tabla[randi() % tabla.size()]
			if Data.objetos.has(dr["objeto"]):
				loot.soltar("objeto", pos + Vector2(randf_range(-26, 26), randf_range(-10, 16)), 0, dr["objeto"])
	match info["clase"]:
		"jefe":
			soltar_cofre(pos + Vector2(0, 30), "jefe")
		"elite":
			if randf() < cfg("prob_memo_elite"):
				loot.soltar("objeto", pos + Vector2(-20, 0), 0, "memo_pietra")
			if randf() < cfg("cofre_prob_elite") * Meta.bono("botin") * Contratos.temporal("botin"):
				soltar_cofre(pos + Vector2(0, 20), "elite")
		_:
			if randf() < cfg("prob_material_comun") * Meta.bono("botin") * Contratos.temporal("botin"):
				var mid := _sortear(["material", "ingrediente"])
				if mid != "":
					loot.soltar("objeto", pos + Vector2(8, 0), 0, mid)
			if randf() < cfg("prob_objeto_comun") * Meta.bono("botin") * Contratos.temporal("botin"):
				var id := _sortear(["consumible"])
				if id != "":
					loot.soltar("objeto", pos + Vector2(-8, 0), 0, id)

## Elige un objeto al azar entre categorías, con pesos (balance.json > objetos > peso_*)
func _sortear(cats: Array) -> String:
	var total := 0.0
	for c in cats:
		total += cfg("peso_" + c)
	var r := randf() * total
	var cat: String = cats[-1]
	for c in cats:
		r -= cfg("peso_" + c)
		if r <= 0.0:
			cat = c
			break
	var lista: Array = Data.objetos_cat.get(cat, [])
	if cat == "bilia":
		var B := Config.seccion("bilias")
		lista = lista.filter(func(x): return B.has(x) and x != "bilia")
	if lista.is_empty():
		return ""
	# los objetos baratos salen más (precio original como rareza)
	var pesos := []
	var suma := 0.0
	for id in lista:
		var w: float = 1.0 / max(1.0, sqrt(float(Data.objetos[id]["precio"])))
		pesos.append(w)
		suma += w
	var x := randf() * suma
	for i in lista.size():
		x -= pesos[i]
		if x <= 0.0:
			return lista[i]
	return lista[-1]

func abrir_cofre(clase: String) -> Array:
	var n := int(cfg("cofre_recompensas_jefe")) if clase == "jefe" else int(cfg("cofre_recompensas")) + (1 if clase == "elite" else 0)
	var res := []
	for i in n:
		var cats := ["consumible", "comida", "equipable", "pirita", "entrenamiento", "material", "memo", "bilia"]
		# el cofre del jefe garantiza un equipable
		if clase == "jefe" and i == 0:
			cats = ["equipable"]
		var id := _sortear(cats)
		if id == "":
			continue
		var antes := {}
		for m in companions.equipo:
			antes[m] = m.equipado
		obtener(id)
		var portador = null
		for m in companions.equipo:
			if antes.get(m, "") != m.equipado:
				portador = m
		res.append({"id": id, "portador": portador})
	cofre_abierto.emit(res, clase)
	return res
