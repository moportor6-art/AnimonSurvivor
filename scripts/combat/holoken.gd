extends Node2D
## Holoken de Trey: la herramienta "yo-yo" de los Lumen (descripción original del objeto Holoken).
## Trey lo lanza solo al enemigo más cercano; va y vuelve, golpea a varios enemigos, los empuja y los aturde
## (en el original, el "modo Animon" aturde y un Animon aturdido es más fácil de capturar).
## Pega mucho menos que los Animon: es apoyo. Todo en balance.json > holoken.
##
## Poderes del Holoken (originales): "Trey puede imbuir el Holoken con el poder de cualquier Animon de <tipo>
## de tu equipo". Se activan según los tipos de tu equipo y se alternan en cada lanzamiento.
## Efecto survivor de cada poder, adaptado de su tutorial original:
##  Fuego: bombas frutales → explota y quema. Roca: rompe obstáculos → más daño y aturde más.
##  Agua: burbujas → empuje fuerte. Hielo / Chakra / Demonio: si vuelve SIN golpear nada → ralentiza a los
##  cercanos / Trey corre más / Trey pasa desapercibido (los tres tal cual el original).
##  Hierba: hace crecer plantas → cura un poco a Trey. Chispa: activa dispositivos → descarga en cadena.
##  Aura: ventiladores → atrae Lumen y objetos. Virus: pirateo → baja DEF. Digital: refleja láseres → rebota.
##  Anómalo: teletransporte → manda lejos al enemigo. Ancestral: cierres en orden → golpes seguidos al mismo
##  enemigo hacen más daño.

signal poder_usado(tipo: int)

const Meta := preload("res://scripts/meta/meta.gd")
const Estados := preload("res://scripts/combat/estados.gd")

const NOMBRE_PODER := {1: "Chakra", 2: "Chispa", 3: "Aura", 4: "Anómalo", 5: "Roca", 6: "Virus", 7: "Hielo",
	8: "Ancestral", 9: "Fuego", 10: "Demonio", 11: "Agua", 12: "Digital", 13: "Planta"}

var tamer
var spawner
var combat
var companions
var upgrades
var fx
var loot

var _cd := 0.6
var _estado := ""  # "" | ida | vuelta
var _pos := Vector2.ZERO
var _dir := Vector2.RIGHT
var _recorrido := 0.0
var _golpeados: Array = []
var _rebotes := 0
var _poder := 0
var _rot := 0
## poder fijado a mano (habilidad "Control del Holoken"); 0 = alternar
var poder_fijo := 0
var poderes_usados := {}  # tipo -> veces (para logros)
var golpes := 0
var rematados := 0
var _spr: Sprite2D
var _cordon: Line2D
var _borde: Line2D        # contorno oscuro del hilo (se ve sobre césped claro)
var _estela: Line2D       # estela del trompo al girar
var _aura: Sprite2D       # resplandor del color del poder
var _fantasmas: Array = []  # imágenes residuales del giro
var _hist: Array = []

func setup(p_tamer, p_spawner, p_combat, p_companions, p_upgrades, p_fx, p_loot) -> void:
	tamer = p_tamer
	spawner = p_spawner
	combat = p_combat
	companions = p_companions
	upgrades = p_upgrades
	fx = p_fx
	loot = p_loot
	z_index = 20
	_borde = Line2D.new()
	_borde.width = 6.0
	_borde.default_color = Color(0.05, 0.08, 0.14, 0.85)
	_borde.round_precision = 4
	add_child(_borde)
	_cordon = Line2D.new()
	_cordon.width = 3.2
	_cordon.default_color = Color(0.85, 0.98, 1.0, 1.0)
	add_child(_cordon)
	_estela = Line2D.new()
	_estela.width = 14.0
	_estela.width_curve = _curva_estela()
	_estela.default_color = Color(1, 1, 1, 0.55)
	add_child(_estela)
	_aura = Sprite2D.new()
	_aura.texture = _tex_aura()
	_aura.material = CanvasItemMaterial.new()
	_aura.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_child(_aura)
	_aura.visible = false
	_spr = Sprite2D.new()
	_spr.texture = Data.tex("res://assets/trey/holoken.png")
	_spr.scale = Vector2.ONE * 0.42
	add_child(_spr)
	for i in 3:
		var f := Sprite2D.new()
		f.texture = _spr.texture
		f.scale = _spr.scale
		f.visible = false
		add_child(f)
		_fantasmas.append(f)
	_spr.visible = false
	_cordon.visible = false
	_borde.visible = false
	_estela.visible = false
	move_child(_spr, get_child_count() - 1)

func _curva_estela() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 0.0))
	c.add_point(Vector2(1, 1.0))
	return c

func _tex_aura() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(1, 1, 1, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t

func cfg(k: String) -> float:
	return float(Config.seccion("holoken")[k])

func pcfg(tipo: int, k: String) -> float:
	return float(Config.seccion("holoken")["poderes"][str(tipo)][k])

func activo() -> bool:
	return bool(Config.seccion("holoken")["activo"])

## Tipos del equipo que imbuyen el Holoken (como en el original)
func poderes_disponibles() -> Array:
	var r := []
	var P: Dictionary = Config.seccion("holoken")["poderes"]
	var tienda: bool = bool(Config.seccion("holoken").get("poderes_por_tienda", false))
	for m in companions.equipo:
		for t in Data.animon[m.id]["tipos"]:
			if int(t) > 0 and P.has(str(t)) and not r.has(int(t)) and (not tienda or Meta.nivel("poder_%d" % int(t)) > 0):
				r.append(int(t))
	r.sort()
	return r

func poder_actual() -> int:
	return _poder

func alcance() -> float:
	return cfg("alcance") * (upgrades.mods["holoken_alcance"] + Meta.bono("holoken_alcance") - 1.0)

func dano() -> float:
	var nv: float = 1.0
	for m in companions.equipo:
		nv = max(nv, float(m.nivel))
	return (cfg("dano_base") + nv * cfg("dano_por_nivel")) * upgrades.mods["holoken_dano"] * Meta.bono("holoken")

func actualizar(delta: float) -> void:
	if not activo():
		return
	match _estado:
		"":
			_cd -= delta
			if _cd <= 0.0 and puede_lanzar():
				_lanzar()
		"ida":
			var paso := cfg("velocidad") * delta
			_pos += _dir * paso
			_recorrido += paso
			_comprobar_golpes()
			if _recorrido >= alcance() or _golpeados.size() >= _max_golpes():
				_volver_o_rebotar()
		"vuelta":
			var obj: Vector2 = tamer.global_position + Vector2(0, -22)
			_pos = _pos.move_toward(obj, cfg("velocidad") * cfg("vuelta_mult") * delta)
			_comprobar_golpes()
			if _pos.distance_to(obj) < 10.0:
				_al_volver()
	_dibujar()

## En el original no se puede usar el Holoken sobre la Holotabla (salvo la mejora "Equilibrio Lumen")
func puede_lanzar() -> bool:
	return not tamer.en_tabla or Meta.nivel("trey_tabla_holoken") > 0

func _max_golpes() -> int:
	return int(cfg("max_golpes")) + int(upgrades.mods["holoken_multi"]) + Meta.extra("holoken_golpes")

func _lanzar() -> void:
	var r := alcance()
	var obj = spawner.cercano(tamer.global_position, r * 0.95)
	if obj == null:
		_cd = 0.25
		return
	var disp := poderes_disponibles()
	_poder = 0
	if poder_fijo > 0 and disp.has(poder_fijo):
		_poder = poder_fijo
	elif not disp.is_empty():
		_poder = disp[_rot % disp.size()]
		_rot += 1
	_pos = tamer.global_position + Vector2(0, -22)
	_dir = (obj.global_position - _pos).normalized()
	_recorrido = 0.0
	_golpeados.clear()
	_rebotes = 0
	_estado = "ida"
	tamer.animar_lanzamiento(_dir)
	Audio.sfx("holoken_lanzar", -6.0, randf_range(0.95, 1.05), 150)
	if _poder > 0:
		poderes_usados[_poder] = int(poderes_usados.get(_poder, 0)) + 1
		poder_usado.emit(_poder)

func _volver_o_rebotar() -> void:
	# Digital: refleja hacia otro enemigo cercano
	if _poder == 12 and _rebotes < int(pcfg(12, "rebotes")) and not _golpeados.is_empty():
		for e in spawner.consultar(_pos, pcfg(12, "radio")):
			if e.activo and not _golpeados.has(e):
				_rebotes += 1
				_dir = (e.global_position - _pos).normalized()
				_recorrido = alcance() * 0.5
				fx.onda(_pos, Color(0.5, 1, 0.9, 0.6), 16.0)
				return
	_estado = "vuelta"

func _comprobar_golpes() -> void:
	if _golpeados.size() >= _max_golpes():
		return
	for e in spawner.consultar(_pos, cfg("radio_golpe")):
		if not e.activo or _golpeados.has(e):
			continue
		_golpeados.append(e)
		_golpear(e)
		if _golpeados.size() >= _max_golpes():
			break

func _golpear(e) -> void:
	Audio.sfx("holoken_golpe", -8.0, randf_range(0.95, 1.08), 90)
	var d := dano()
	var empuje := cfg("empuje")
	var aturdir := cfg("aturdir_seg") * Meta.bono("holoken_aturdir")
	var tipo := _poder if _poder > 0 else int(cfg("tipo_sin_poder"))
	match _poder:
		5:
			d *= pcfg(5, "dano_mult")
			aturdir *= pcfg(5, "aturdir_mult")
		11:
			empuje *= pcfg(11, "empuje_mult")
		8:
			e.holoken_combo = min(e.holoken_combo + 1, int(pcfg(8, "combo_max")))
			d *= 1.0 + pcfg(8, "combo") * (e.holoken_combo - 1)
	var dir: Vector2 = (e.global_position - tamer.global_position).normalized()
	if e.clase == "jefe":
		aturdir *= 0.25
	e.aturdido = max(e.aturdido, aturdir)
	e.empuje += dir * empuje * (0.3 if e.clase != "normal" else 1.0)
	golpes += 1
	var vivo_antes: bool = e.activo
	combat.golpear(e, d, tipo, dir, {"categoria": 0, "holoken": true})
	if vivo_antes and not e.activo:
		rematados += 1
	_efecto_poder(e, d, dir)

func _efecto_poder(e, d: float, dir: Vector2) -> void:
	match _poder:
		9:  # Fuego: explosión y quemadura
			fx.onda(e.global_position, Color(1, 0.5, 0.2, 0.7), pcfg(9, "radio_explosion"))
			for o in spawner.consultar(e.global_position, pcfg(9, "radio_explosion")):
				if o.activo:
					if o != e:
						combat.golpear(o, d * pcfg(9, "explosion_mult"), 9, (o.global_position - e.global_position).normalized(), {"categoria": 1, "holoken": true})
					if o.activo:
						o.estados.agregar("dot", d * pcfg(9, "quemar_mult"), pcfg(9, "quemar_seg"), false)
		13:  # Planta
			tamer.curar(tamer.pv_max * pcfg(13, "cura_pct"))
		2:  # Chispa: descarga en cadena
			var n := 0
			for o in spawner.consultar(e.global_position, pcfg(2, "radio")):
				if n >= int(pcfg(2, "cadena")):
					break
				if o != e and o.activo and not _golpeados.has(o):
					n += 1
					o.aturdido = max(o.aturdido, cfg("aturdir_seg") * 0.5)
					fx.onda(o.global_position, Color(1, 0.95, 0.3, 0.6), 14.0)
					combat.golpear(o, d * pcfg(2, "cadena_mult"), 2, Vector2.ZERO, {"categoria": 1, "holoken": true})
		3:  # Aura: atrae Lumen y objetos cercanos
			for p in loot.activos:
				if p.tipo != "cofre" and p.global_position.distance_to(_pos) < pcfg(3, "iman_radio"):
					p.atraido = true
		6:  # Virus: baja la DEF
			if e.activo:
				e.estados.agregar("stat", pcfg(6, "def_etapas"), pcfg(6, "seg"), false, Estados.DEF | Estados.DEF_E)
		4:  # Anómalo: lo manda lejos
			if e.activo and e.clase == "normal":
				e.global_position += dir * pcfg(4, "lanzar_lejos")
				fx.onda(e.global_position, Color(0.8, 0.5, 1, 0.6), 16.0)

## Hielo, Chakra y Demonio: bonificación si vuelve sin haber golpeado nada (como en el original)
func _al_volver() -> void:
	_estado = ""
	_cd = cfg("cd") * upgrades.mods["holoken_cd"]
	if not _golpeados.is_empty():
		return
	match _poder:
		7:
			fx.onda(tamer.global_position, Color(0.6, 0.9, 1, 0.6), pcfg(7, "radio"))
			for o in spawner.consultar(tamer.global_position, pcfg(7, "radio")):
				o.estados.agregar("stat", pcfg(7, "agi_etapas"), pcfg(7, "lento_seg"), false, Estados.AGI)
		1:
			if tamer.get_meta("chakra_t", 0.0) <= 0.0:
				tamer.velocidad *= pcfg(1, "vel_mult")
				get_tree().create_timer(pcfg(1, "seg"), false).timeout.connect(_fin_chakra)
				tamer.set_meta("chakra_t", 1.0)
				fx.onda(tamer.global_position, Color(1, 0.6, 0.5, 0.6), 40.0)
		10:
			tamer.sigilo = max(tamer.sigilo, pcfg(10, "sigilo_seg"))

func _fin_chakra() -> void:
	tamer.velocidad /= pcfg(1, "vel_mult")
	tamer.set_meta("chakra_t", 0.0)

func _dibujar() -> void:
	var vis := _estado != ""
	_spr.visible = vis
	_cordon.visible = vis
	_borde.visible = vis
	_estela.visible = vis
	_aura.visible = vis
	for f in _fantasmas:
		f.visible = vis
	if not vis:
		_hist.clear()
		return
	var col: Color = Data.TIPO_COLOR[_poder] if _poder > 0 else Color(0.75, 0.95, 1.0)
	_spr.global_position = _pos
	_spr.rotation += 0.35
	_spr.modulate = col.lightened(0.35) if _poder > 0 else Color.WHITE
	# imágenes residuales: el giro se ve aunque vaya rápido
	for i in _fantasmas.size():
		var f: Sprite2D = _fantasmas[i]
		f.global_position = _pos
		f.rotation = _spr.rotation - 0.7 * (i + 1)
		f.modulate = Color(col.r, col.g, col.b, 0.38 - 0.1 * i)
	_aura.global_position = _pos
	_aura.scale = Vector2.ONE * 0.9
	_aura.modulate = Color(col.r, col.g, col.b, 0.8)
	# estela: últimas posiciones
	_hist.append(_pos)
	if _hist.size() > 9:
		_hist.pop_front()
	_estela.clear_points()
	for h in _hist:
		_estela.add_point(h - global_position)
	_estela.default_color = Color(col.r, col.g, col.b, 0.6)
	# hilo: contorno oscuro + núcleo claro, ligero combado
	var a: Vector2 = tamer.global_position + Vector2(0, -22) - global_position
	var b: Vector2 = _pos - global_position
	_cordon.clear_points()
	_borde.clear_points()
	var n := 6
	var perp := (b - a).orthogonal().normalized() * minf(a.distance_to(b) * 0.04, 6.0) * sin(Time.get_ticks_msec() * 0.03)
	for k in n + 1:
		var t := float(k) / n
		var q := a.lerp(b, t) + perp * sin(t * PI)
		_cordon.add_point(q)
		_borde.add_point(q)
	_cordon.default_color = col.lerp(Color.WHITE, 0.6)
