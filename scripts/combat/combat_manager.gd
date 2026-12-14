extends Node
## CombatManager / DamageSystem: fórmulas de daño y enfriamiento, aplicación de golpes y muertes.

signal enemigo_derrotado(info: Dictionary)

var spawner
var fx

func setup(p_spawner, p_fx) -> void:
	spawner = p_spawner
	fx = p_fx

func dano_skill(m, s: Dictionary, mods: Dictionary) -> float:
	var S := Config.seccion("skills")
	var atk: float = m.stat(1) if int(s["categoria"]) != 2 else m.stat(3)
	var stab: float = float(S["stab"]) if m.tiene_tipo(int(s["tipo"])) else 1.0
	return float(s["poder"]) * (float(S["dano_base"]) + m.nivel * float(S["dano_por_nivel"])) * (atk / float(S["atk_referencia"])) * stab * float(mods["dano"])

func cooldown_skill(m, s: Dictionary, mods: Dictionary) -> float:
	var S := Config.seccion("skills")
	var base: float = float(S["cd_base"]) - m.stat(5) / float(S["cd_por_velocidad"])
	base *= 1.0 + float(S["cd_por_coste"]) * (float(s.get("coste", 1)) - 1.0)
	return clamp(base, float(S["cd_min"]), float(S["cd_max"])) * float(mods["cd"])

## Daño de un enemigo a un Animon: tipo del ataque original vs debilidades del Animon y su DEF
func dano_a_companion(e, m) -> void:
	var S := Config.seccion("supervivencia")
	var mt: float = Data.mult_tipo(e.tipo_ataque, m.id)
	var defensa: float = float(S["def_referencia"]) / (float(S["def_referencia"]) + m.stat(2) * float(S["def_peso"]))
	var d: float = e.dano_contacto * mt * defensa
	if m.rol == "tanque":
		d *= Config.f("roles", "tanque_reduccion")
	var reflejado: float = m.recibir_dano(d)
	if Opciones.g("numeros_dano"):
		fx.texto(m.global_position + Vector2(randf_range(-5, 5), -30), str(int(d)), Color(1, 0.4, 0.4) if mt <= 1.0 else Color(1, 0.2, 0.9), 0.5)
	if reflejado > 0.0 and e.activo:
		golpear(e, reflejado, e.tipo_ataque, (e.global_position - m.global_position).normalized())

func golpear(e, d: float, tipo: int, dir: Vector2) -> void:
	if not e.activo or e.pv <= 0.0:
		return
	var var_dano := Config.f("skills", "variacion_dano")
	var mt: float = Data.mult_tipo(tipo, e.id)
	var total := d * mt * randf_range(1.0 - var_dano, 1.0 + var_dano)
	var muere: bool = e.herir(total, dir)
	var col := Color.WHITE
	if mt > 1.0:
		col = Color(1, 0.75, 0.2)
	elif mt < 1.0:
		col = Color(0.6, 0.6, 0.65)
	if Opciones.g("numeros_dano"):
		fx.texto(e.global_position + Vector2(randf_range(-6, 6), -24 * e.scale.y), str(int(total)), col)
	if muere:
		var info := {"id": e.id, "nivel": e.nivel, "clase": e.clase, "pos": e.global_position, "enemigo": e}
		enemigo_derrotado.emit(info)
		spawner.liberar(e)
