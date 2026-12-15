extends RefCounted

const Estados := preload("res://scripts/combat/estados.gd")
## Rasgos (quirks) originales de LumenTale: cada especie tiene sus rasgos posibles (FormData.PossibleQuirks)
## y cada Animon recibe uno al unirse. Nombre y descripción originales en data/quirks.json;
## efecto survivor configurable en balance.json > quirks.

static var _datos := {}

static func datos() -> Dictionary:
	if _datos.is_empty():
		_datos = JSON.parse_string(FileAccess.get_file_as_string("res://data/quirks.json"))
	return _datos

static func q(k: String) -> float:
	return float(Config.seccion("quirks")[k])

static func activos() -> bool:
	return bool(Config.seccion("quirks")["activos"])

static func info(quirk: String) -> Dictionary:
	return datos()["info"].get(quirk, {})

static func nombre(quirk: String) -> String:
	return info(quirk).get("nombre", quirk)

## Rasgo al azar de los posibles de su especie (los ocultos salen con poca probabilidad)
static func asignar(id: String) -> String:
	var lista: Array = datos()["por_especie"].get(id, [])
	var normales := []
	var ocultos := []
	for par in lista:
		if not info(par[0]).is_empty():
			(ocultos if int(par[1]) == 1 else normales).append(par[0])
	if not ocultos.is_empty() and (normales.is_empty() or randf() < q("prob_oculto")):
		return ocultos[randi() % ocultos.size()]
	return normales[randi() % normales.size()] if not normales.is_empty() else ""

static func tiene(m, quirk: String) -> bool:
	return m != null and "quirk" in m and m.quirk == quirk and activos()

static func equipo_tiene(equipo: Array, quirk: String) -> bool:
	for m in equipo:
		if not m.caido and tiene(m, quirk):
			return true
	return false

# ---------------------------------------------------------------- daño
static func mult_dano(m, s: Dictionary, equipo: Array) -> float:
	if not activos():
		return 1.0
	var r := 1.0
	var tipo := int(s.get("tipo", 0))
	match m.quirk:
		"Headlong": r *= q("headlong")
		"FierceHeart":
			if m.frac_pv() < q("fierce_pv") or _negativos(m) > 0:
				r *= q("fierce")
		"Typical":
			if m.tiene_tipo(tipo):
				r *= q("typical")
		"MartialSoul":
			if tipo == 0 or tipo == 1:
				r *= q("martial")
		"Bolsterer": r *= q("bolsterer")
		"Clumsy": r *= q("clumsy")
		"Hypermight": r *= q("hyper")
		"Echoblow": r *= q("echo_mult")
		"ClearTarget": r *= q("clear")
		"Draw":
			if m.frac_pv() < q("draw_pv"):
				r *= q("draw")
		"MagmaHeart": r *= 1.0 + q("magma_max") * min(1.0, m.q_t / q("magma_seg"))
		"Snowman":
			if not m.q_usado:
				r *= q("snowman")
		"Anode":
			if equipo_tiene(equipo, "Catode"):
				r *= q("anodo")
		"Catode":
			if equipo_tiene(equipo, "Anode"):
				r *= q("anodo")
	if m.q_bono > 0.0:
		r *= 1.0 + m.q_bono
		m.q_bono = 0.0
	if equipo_tiene(equipo, "Handyman"):
		r *= q("handyman_team")
	return r

## Bolsterer: las skills pierden su tipo
static func tipo_ataque(m, tipo: int) -> int:
	return 0 if tiene(m, "Bolsterer") else tipo

static func falla(m) -> bool:
	return tiene(m, "Headlong") and randf() < q("headlong_fallo")

static func mult_crit_prob(m) -> float:
	return q("lucky_crit") if tiene(m, "LuckyStar") else 1.0

static func mult_crit_dano(m) -> float:
	return q("heavy") if tiene(m, "HeavyHitter") else 1.0

static func mult_cd(m, s: Dictionary) -> float:
	if not activos():
		return 1.0
	var r := 1.0
	match m.quirk:
		"SmallTimer":
			if int(s.get("coste", 1)) <= 2:
				r *= q("small_cd")
		"SuperCharge": r *= q("supercharge")
		"Handyman": r *= q("handyman_cd")
	if m.q_stun_t > 0.0:
		r *= q("stunbody")
	return r

# ---------------------------------------------------------------- eventos
static func al_atacar(m, combat, spawner, dano: float) -> void:
	if not activos() or m.quirk == "":
		return
	match m.quirk:
		"CoatChange":
			if randf() < q("coat"):
				m.estados.disipar(false, 99)
		"Clumsy":
			m.pv = max(1.0, m.pv - m.pv_max * q("clumsy_pv"))
		"Jumpscare":
			var peor = null
			for e in spawner.consultar(m.global_position, q("jumpscare_radio")):
				if e.activo and (peor == null or e.pv < peor.pv):
					peor = e
			if peor != null:
				combat.golpear(peor, dano * q("jumpscare"), int(m.skills[0]["tipo"]), Vector2.ZERO, {"_quirk": true})

## Tras golpear a un enemigo con una skill
static func al_golpear(autor, e, total: float, s: Dictionary, combat, spawner) -> void:
	if not activos() or s.get("_quirk", false) or s.get("_cadena", false):
		return
	match autor.quirk:
		"Echoblow":
			for o in spawner.consultar(e.global_position, q("echo_radio")):
				if o != e and o.activo:
					combat.golpear(o, total, int(s.get("tipo", 0)), Vector2.ZERO, {"_quirk": true, "categoria": s.get("categoria", 0)})
		"Hound":
			autor.q_presa = e
		"Contagion", "ElectricArc", "BreakPoint", "Corruption":
			if autor.q_debil_t <= 0.0 and e.activo:
				autor.q_debil_t = q("debilidad_cada")
				e.estados.agregar("vulnerable", q("debilidad_mult"), q("debilidad_seg"), false)

static func mult_presa(autor, e) -> float:
	return q("hound") if tiene(autor, "Hound") and autor.q_presa == e else 1.0

## Daño que recibe un Animon de un enemigo (devuelve el daño final)
static func al_recibir(m, e, d: float, equipo: Array) -> float:
	if not activos():
		return d
	if equipo_tiene(equipo, "ShieldSpirit"):
		d *= q("shield_team")
	match m.quirk:
		"ClearTarget": d *= q("clear")
		"LastLeg":
			if not m.q_usado and d >= m.pv and m.pv > 1.0:
				m.q_usado = true
				d = m.pv - 1.0
		"Recharge":
			if int(e.tipo_ataque) == 2:
				m.estados.agregar("stat", 1.0, 6.0, true, Estados.ATQ | Estados.DEF)
		"Tension":
			e.aturdido = max(e.aturdido, q("tension_seg"))
		"SoreLoser":
			if d > m.pv_max * q("soreloser_umbral"):
				m.estados.agregar("stat", 6.0, 6.0, true, Estados.ATQ)
				m.estados.agregar("stat", -2.0, 6.0, false, Estados.DEF | Estados.DEF_E)
		"Snowman":
			if int(e.tipo_ataque) == 9:
				m.q_usado = true
		"StunBody":
			m.q_stun_t = q("stunbody_seg")
	return d

## Filtro de cambios de características aplicados a un Animon del equipo. Devuelve el valor (0 = bloqueado).
static func filtrar_stat(dest, autor, n: float, bits: int) -> float:
	if not activos() or not "quirk" in dest:
		return n
	if n < 0.0:
		if dest.quirk == "Unfazeable" and autor != dest:
			return 0.0
		if dest.quirk == "PerfectWeapon" and (bits & (Estados.ATQ | Estados.ATQ_E)) != 0:
			return 0.0
		if dest.quirk == "Whimsical":
			dest.estados.agregar("stat", 1.0, 6.0, true, Estados.AGI)
	if dest.quirk == "TitForTat":
		dest.q_bono = max(dest.q_bono, q("titfortat") - 1.0)
	return n

static func sin_retroceso(m) -> bool:
	return tiene(m, "Bonehead")

static func puede_curarse(m) -> bool:
	return not tiene(m, "BindingVow")

static func mult_cura(equipo: Array) -> float:
	return q("shield_cura") if equipo_tiene(equipo, "ShieldSpirit") else 1.0

static func mult_vel(m) -> float:
	return q("wayout") if tiene(m, "WayOut") else 1.0

static func _negativos(m) -> int:
	var n := 0
	for e in m.estados.lista:
		if not e["positivo"]:
			n += 1
	return n
