extends Node

const Quirks := preload("res://scripts/animon/quirks.gd")
## CombatManager / DamageSystem: fórmulas de daño y enfriamiento, críticos, efectos originales de las
## skills (estados), sinergias de tipo, golpes y muertes.

signal enemigo_derrotado(info: Dictionary)

const Estados := preload("res://scripts/combat/estados.gd")

var clima = null
var spawner
var fx
var companions
var objetos

func setup(p_spawner, p_fx) -> void:
	spawner = p_spawner
	fx = p_fx

func dano_skill(m, s: Dictionary, mods: Dictionary) -> float:
	var S := Config.seccion("skills")
	# categoría original: 0 físico (ATQ), 1 especial (ATQ.E)
	var fisico := int(s["categoria"]) == 0
	var atk: float = m.stat(1) if fisico else m.stat(3)
	atk *= m.estados.mult(Estados.ATQ if fisico else Estados.ATQ_E)
	var stab: float = float(S["stab"]) if m.tiene_tipo(int(s["tipo"])) else 1.0
	var sin := 1.0
	if companions:
		sin = companions.sinergia(int(s["tipo"]))
	return float(s["poder"]) * (float(S["dano_base"]) + m.nivel * float(S["dano_por_nivel"])) * (atk / float(S["atk_referencia"])) * stab * sin * float(mods["dano"]) * m.estados.producto("potencia") * m.afecto_mult * m.mult_equipo(s) * (objetos.mult_pirita(int(s["tipo"])) * objetos.mult_entrenamiento(int(s["categoria"])) if objetos != null else 1.0) * (clima.mult_tipo(int(s["tipo"])) if clima != null else 1.0)

func cooldown_skill(m, s: Dictionary, mods: Dictionary) -> float:
	var S := Config.seccion("skills")
	var base: float = float(S["cd_base"]) - m.stat(5) / float(S["cd_por_velocidad"])
	base *= 1.0 + float(S["cd_por_coste"]) * (float(s.get("coste", 1)) - 1.0)
	base /= m.estados.mult(Estados.AGI) * m.estados.producto("prisa")
	return clamp(base, float(S["cd_min"]), float(S["cd_max"])) * float(mods["cd"]) * (clima.mult_cd(s) if clima != null else 1.0)

## Daño de un enemigo a un Animon: tipo del ataque original vs debilidades del Animon y su DEF
func dano_a_companion(e, m) -> void:
	var S := Config.seccion("supervivencia")
	var mt: float = Data.mult_tipo(e.tipo_ataque, m.id)
	var defensa: float = float(S["def_referencia"]) / (float(S["def_referencia"]) + m.stat(2) * m.estados.mult(Estados.DEF) * float(S["def_peso"]))
	var d: float = e.dano_contacto * e.dano_mult * e.estados.mult(Estados.ATQ) * mt * defensa * m.estados.producto("vulnerable")
	if m.rol == "tanque":
		d *= Config.f("roles", "tanque_reduccion")
	if m.lleva("chaqueta"):
		d *= 1.0 - Config.f("equipables", "chaqueta")
	if companions:
		d = Quirks.al_recibir(m, e, d, companions.equipo)
	var reflejado: float = m.recibir_dano(d)
	if Opciones.g("numeros_dano"):
		fx.texto(m.global_position + Vector2(randf_range(-5, 5), -30), str(int(d)), Color(1, 0.4, 0.4) if mt <= 1.0 else Color(1, 0.2, 0.9), 0.5)
	if reflejado > 0.0 and e.activo:
		fx.icono(m.global_position + Vector2(0, -34), "refleja", Color(0.6, 0.9, 1), 0.5, 0.16)
		golpear(e, reflejado, e.tipo_ataque, (e.global_position - m.global_position).normalized())

## Daño ya calculado a un Animon (proyectiles y explosiones de enemigos): tipo vs debilidades y su DEF
func dano_directo_companion(m, base: float, tipo: int) -> void:
	var S := Config.seccion("supervivencia")
	var mt: float = Data.mult_tipo(tipo, m.id)
	var defensa: float = float(S["def_referencia"]) / (float(S["def_referencia"]) + m.stat(2) * m.estados.mult(Estados.DEF) * float(S["def_peso"]))
	var d: float = base * mt * defensa * m.estados.producto("vulnerable")
	if m.rol == "tanque":
		d *= Config.f("roles", "tanque_reduccion")
	m.recibir_dano(d)
	if Opciones.g("numeros_dano"):
		fx.texto(m.global_position + Vector2(randf_range(-5, 5), -30), str(int(d)), Color(1, 0.4, 0.4), 0.5)

## Golpe a un enemigo. s/autor: skill y Animon que la usó (para críticos y efectos originales)
func golpear(e, d: float, tipo: int, dir: Vector2, s := {}, autor = null) -> void:
	if not e.activo or e.pv <= 0.0:
		return
	var var_dano := Config.f("skills", "variacion_dano")
	var mt: float = Data.mult_tipo(tipo, e.id)
	if s.get("_horrens", false):
		mt = max(mt, 1.0)
	var total := d * mt * randf_range(1.0 - var_dano, 1.0 + var_dano)
	# defensa del enemigo modificada por estados (DEF físico / DEF.E especial)
	if not s.is_empty():
		total /= e.estados.mult(Estados.DEF if int(s.get("categoria", 0)) == 0 else Estados.DEF_E)
	total *= e.estados.producto("vulnerable")
	var critico := false
	if autor != null and not s.is_empty():
		var C := Config.seccion("criticos")
		var ce := Data.efecto(s, "ChangeCritChanceEffect")
		var prob: float = float(C["prob"]) * float(ce.get("Multiplier", 1.0)) * Quirks.mult_crit_prob(autor) * (clima.mult_criticos() if clima != null else 1.0)
		if int(ce.get("CritAlways", 0)) == 1 or s.get("_crit", false) or randf() < prob:
			critico = true
			total *= float(C["dano"]) * autor.estados.mult(Estados.CRIT) * Quirks.mult_crit_dano(autor)
		if "quirk" in autor:
			total *= Quirks.mult_presa(autor, e)
	var muere: bool = e.herir(total, dir)
	if clima != null and autor != null and not s.is_empty() and not s.get("_clima", false):
		_efecto_clima(e, total, tipo, autor)
	# indicadores originales de eficacia
	if mt > 1.0 and randf() < 0.35:
		fx.anillo(e.global_position + Vector2(0, -12 * e.scale.y), Data.TIPO_COLOR[tipo])
	elif mt <= 0.25 and randf() < 0.35:
		fx.icono(e.global_position + Vector2(0, -30), "sin_efecto", Color.WHITE, 0.6, 0.18)
	if Opciones.g("numeros_dano"):
		var col := Color.WHITE
		if critico:
			col = Color(1, 0.95, 0.3)
		elif mt > 1.0:
			col = Color(1, 0.75, 0.2)
		elif mt < 1.0:
			col = Color(0.6, 0.6, 0.65)
		fx.texto(e.global_position + Vector2(randf_range(-6, 6), -24 * e.scale.y), ("¡%d!" if critico else "%d") % int(total), col)
	if autor != null and not s.is_empty():
		aplicar_efectos(s, autor, e, total)
		_equipo_al_golpear(autor, e, total, s)
		if "quirk" in autor and autor.quirk != "":
			Quirks.al_golpear(autor, e, total, s, self, spawner)
			if muere and autor.quirk == "Hoarder" and objetos != null and randf() < Quirks.q("hoarder"):
				var id: String = objetos._sortear(["consumible"])
				if id != "":
					objetos.obtener(id)
					fx.texto(e.global_position + Vector2(0, -30), Data.objetos[id]["nombre"], Color(1, 0.9, 0.55), 0.8)
	if muere:
		_morir(e)

## Garra salvaje (bajar DEF y DEF.E) y Silucadena (encadenar a un objetivo adyacente sin efectos)
func _equipo_al_golpear(autor, e, total: float, s: Dictionary) -> void:
	if not autor.has_method("lleva") or autor.equipado == "":
		return
	var E := Config.seccion("equipables")
	if autor.lleva("garra") and e.activo and randf() < float(E["garra_prob"]):
		e.estados.agregar("stat", -1.0, _turnos({}, float(Config.f("estados", "stat_turnos_defecto"))), false, Estados.DEF | Estados.DEF_E)
		fx.icono(e.global_position + Vector2(0, -40), "stat_baja", Color.WHITE, 0.6, 0.28, "DEF")
	if autor.lleva("silucadena") and not s.get("_cadena", false):
		for o in spawner.consultar(e.global_position, float(E["silucadena_radio"])):
			if o != e and o.activo:
				fx.onda(o.global_position, Color(0.8, 0.8, 1, 0.5), 18.0)
				golpear(o, total * float(E["silucadena_factor"]), int(s.get("tipo", 0)), Vector2.ZERO, {"_cadena": true, "categoria": s.get("categoria", 0)})
				break

## Daño directo (por ejemplo, daño por turno ya calculado)
func golpear_directo(e, d: float) -> void:
	if not e.activo or e.pv <= 0.0:
		return
	if e.herir(d, Vector2.ZERO):
		_morir(e)

func _morir(e) -> void:
	var info := {"id": e.id, "nivel": e.nivel, "clase": e.clase, "pos": e.global_position, "enemigo": e}
	enemigo_derrotado.emit(info)
	spawner.liberar(e)

# ---------------------------------------------------------------- efectos originales
func _turnos(e: Dictionary, defecto: float) -> float:
	var t := float(e.get("Duration", 0))
	if t <= 0.0:
		t = defecto
	return t * Config.f("estados", "seg_por_turno")

## Aplica los efectos de una skill. obj puede ser un enemigo o un aliado; TargetsUser=1 → al usuario.
func aplicar_efectos(s: Dictionary, autor, obj, dano_hecho := 0.0) -> void:
	var E := Config.seccion("estados")
	for ef in s.get("efectos", []):
		var dest = autor if int(ef.get("TargetsUser", 0)) == 1 else obj
		if dest == null or not ("estados" in dest):
			continue
		var es_enemigo: bool = dest.has_method("es_jefe")
		match ef.get("clase", ""):
			"ChangeStat":
				var n := float(ef.get("Amount", 0))
				if n == 0.0:
					continue
				if dest.has_method("lleva") and dest.lleva("brazalete"):
					n *= 2.0
				n = Quirks.filtrar_stat(dest, autor, n, int(ef.get("Stat", 0)))
				if n == 0.0:
					continue
				dest.estados.agregar("stat", n, _turnos(ef, float(E["stat_turnos_defecto"])), n > 0.0, int(ef.get("Stat", 0)))
				if Opciones.g("numeros_dano"):
					fx.icono(dest.global_position + Vector2(0, -40), "stat_sube" if n > 0.0 else "stat_baja", Color.WHITE, 0.8, 0.32, Estados.texto_bits(int(ef.get("Stat", 0))))
			"ApplyEoT":
				if int(ef.get("EffectType", 0)) == 1:
					var por_turno: float = max(dano_hecho, 1.0) * float(E["dot_factor"])
					dest.estados.agregar("dot", por_turno, _turnos(ef, 3), false)
					_aviso_estado(dest, "Daño por turno", false)
				elif not es_enemigo:
					# adaptación survivor: recuperar PH (puntos de habilidad) = recargar skills más rápido
					dest.estados.agregar("prisa", float(E["prisa_mult"]), _turnos(ef, 3), true)
					_aviso_estado(dest, "PH▲", true)
			"ChangeIncomingDamageEffect":
				var mlt := float(ef.get("Multiplier", 1.0))
				dest.estados.agregar("vulnerable", mlt, _turnos(ef, float(E["vulnerable_turnos_defecto"])), mlt < 1.0)
				_aviso_estado(dest, "Vulnerable" if mlt > 1.0 else "Protegido", mlt < 1.0)
			"ChangeOutgoingDamageEffect":
				var mo := float(ef.get("Multiplier", 1.0))
				dest.estados.agregar("potencia", mo, _turnos(ef, 2), mo > 1.0)
				_aviso_estado(dest, "Potencia▲" if mo > 1.0 else "Potencia▼", mo > 1.0)
			"ChangeHealing":
				dest.estados.agregar("curacion", float(ef.get("Increase", 1.0)), _turnos(ef, 3), true)
				_aviso_estado(dest, "Curación▲", true)
			"ChangeSPEffect":
				if not es_enemigo and float(ef.get("Amount", 0)) > 0.0:
					dest.estados.agregar("prisa", float(E["prisa_mult"]), _turnos(ef, 2), true)
			"DispelEffect":
				var quitar_buffs := int(ef.get("BuffType", 1)) == 1
				if dest.estados.disipar(quitar_buffs, int(ef.get("Amount", 1)) if int(ef.get("Amount", 1)) > 0 else 99) > 0:
					_aviso_estado(dest, "Disipado", not es_enemigo)
			"DrainEffect":
				if dano_hecho > 0.0 and autor.has_method("curar"):
					autor.curar(dano_hecho * float(ef.get("DrainAmount", 0.0)))
			"RecoilEffect":
				if dano_hecho > 0.0 and "pv" in autor and not Quirks.sin_retroceso(autor):
					var r: float = min(dano_hecho * float(ef.get("Recoil", 0.0)) / 100.0, autor.pv_max * float(ef.get("RecoilCap", 100.0)) / 100.0)
					autor.pv = max(1.0, autor.pv - r)

func _aviso_estado(dest, t: String, positivo: bool) -> void:
	if Opciones.g("numeros_dano"):
		fx.texto(dest.global_position + Vector2(0, -40), t, Color(0.5, 0.85, 1) if positivo else Color(1, 0.5, 0.9), 0.7)

## Efectos de clima originales: con ceniza el Fuego puede explotar; con tormenta de arena los Animon de Aura dañan a todos alrededor
func _efecto_clima(e, total: float, tipo: int, autor) -> void:
	var c: Dictionary = clima.cfg(clima.actual)
	var radio := 0.0
	var f := 0.0
	if tipo == 9 and c.has("explosion_fuego") and randf() < 0.35:
		f = float(c["explosion_fuego"]) * 4.0
		radio = float(c.get("explosion_radio", 60))
		fx.onda(e.global_position, Color(1, 0.5, 0.2, 0.7), radio)
	elif c.has("aura_salpica") and "id" in autor and autor.has_method("tiene_tipo") and autor.tiene_tipo(3):
		f = float(c["aura_salpica"])
		radio = float(c.get("aura_radio", 90))
	if f <= 0.0:
		return
	for o in spawner.consultar(e.global_position, radio):
		if o != e and o.activo:
			golpear(o, total * f, tipo, Vector2.ZERO, {"_clima": true, "categoria": 1})
