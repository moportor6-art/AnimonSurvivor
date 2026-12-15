extends Node
## ProjectileSystem: dispara, mueve (pool) y resuelve colisiones de proyectiles contra enemigos.

const Projectile := preload("res://scripts/combat/projectile.gd")
const Pool := preload("res://scripts/core/pool.gd")

var skillfx = null
var activos: Array = []
var combat
var spawner
var fx
var upgrades
var _pool

func setup(mundo: Node2D, p_combat, p_spawner, p_fx, p_upgrades) -> void:
	combat = p_combat
	spawner = p_spawner
	fx = p_fx
	upgrades = p_upgrades
	_pool = Pool.new(func(): return Projectile.new(), mundo)

func disparar(origen, s: Dictionary, obj, dano: float) -> void:
	var S := Config.seccion("skills")
	var mods: Dictionary = upgrades.mods
	var base_dir: Vector2 = (obj.global_position + Vector2(0, -10) - origen.global_position).normalized()
	var n := 1 + int(mods["multi"])
	var area := 0.0
	if int(s.get("aoe", 0)) > 0:
		area = float(S["area_radio"]) * float(mods["area"])
	for i in n:
		var ang: float = (i - (n - 1) / 2.0) * float(S["dispersion_multi"])
		var p = _pool.obtener()
		p.reiniciar()
		p.global_position = origen.global_position + Vector2(0, -12)
		p.vel = base_dir.rotated(ang) * float(S["vel_proyectil"]) * float(mods["vel_proy"])
		p.tipo = int(s["tipo"])
		p.color = Data.TIPO_COLOR[p.tipo]
		p.dano = dano
		p.perfora = 0 if area > 0.0 else int(mods["perfora"])
		p.area = area
		p.radio = float(S["radio_proyectil"]) if area == 0.0 else float(S["radio_proyectil_area"])
		p.vida = float(S["vida_proyectil"])
		p.skill = s
		p.autor = origen
		activos.append(p)

func actualizar() -> void:
	var vivos := []
	for p in activos:
		if p.vida <= 0.0:
			_pool.liberar(p)
			continue
		var muerto := false
		for e in spawner.consultar(p.global_position + Vector2(0, 10), p.radio):
			if not e.activo or p.golpeados.has(e):
				continue
			if skillfx != null and p.golpeados.is_empty():
				skillfx.jugar(p.skill, e.global_position + Vector2(0, -14), p.autor)
			if p.area > 0.0:
				_explosion(p)
				muerto = true
				break
			combat.golpear(e, p.dano, p.tipo, p.vel.normalized(), p.skill, _autor_valido(p))
			p.golpeados[e] = true
			if p.perfora <= 0:
				muerto = true
				break
			p.perfora -= 1
		if muerto:
			_pool.liberar(p)
		else:
			vivos.append(p)
	activos = vivos

func _explosion(p) -> void:
	fx.onda(p.global_position, p.color, p.area)
	var factor := Config.f("skills", "area_factor_dano")
	for e in spawner.consultar(p.global_position + Vector2(0, 10), p.area):
		if e.activo:
			combat.golpear(e, p.dano * factor, p.tipo, (e.global_position - p.global_position).normalized(), p.skill, _autor_valido(p))

func _autor_valido(p):
	return p.autor if is_instance_valid(p.autor) and not p.autor.caido else null

## Golpe cuerpo a cuerpo (skills de contacto originales): sin proyectil
func contacto(m, s: Dictionary, obj, dano: float) -> void:
	if skillfx != null:
		skillfx.jugar(s, obj.global_position + Vector2(0, -14), m)
	var dir: Vector2 = (obj.global_position - m.global_position).normalized()
	var col: Color = Data.TIPO_COLOR[int(s["tipo"])]
	if int(s.get("aoe", 0)) > 0:
		var r: float = Config.f("skills", "area_radio") * float(upgrades.mods["area"])
		fx.onda(obj.global_position, col, r)
		for e in spawner.consultar(obj.global_position + Vector2(0, 10), r):
			if e.activo:
				combat.golpear(e, dano * Config.f("skills", "area_factor_dano"), int(s["tipo"]), dir, s, m)
	else:
		fx.onda(obj.global_position + Vector2(0, -10), col, 18.0)
		combat.golpear(obj, dano, int(s["tipo"]), dir, s, m)
