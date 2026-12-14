extends Node2D
## AnimonBase: un Animon del equipo (estado, animación y movimiento).
## El daño y los enfriamientos los calcula CombatManager.

var id := ""
var nivel := 1
var bonus_cap := 0
var cds: Array = [0.0, 0.0]
var skills: Array = []
var _spr: AnimatedSprite2D
var _flash := 0.0

func setup(especie: String, nv: int) -> void:
	id = especie
	nivel = nv
	if _spr == null:
		_spr = AnimatedSprite2D.new()
		_spr.centered = false
		add_child(_spr)
	_spr.sprite_frames = Data.frames(id)
	_spr.offset = Data.offset(id)
	_spr.play("down")
	refrescar_skills()

func refrescar_skills() -> void:
	skills = Data.skills_activas(id, nivel, Config.i("equipo", "skills_activas"))
	if skills.is_empty():
		# respaldo si aún no aprende ninguna skill de daño
		skills = [{"nombre": "Placaje", "tipo": 0, "poder": 40, "categoria": 1, "aoe": 0, "coste": 1}]
	while cds.size() < skills.size():
		cds.append(0.0)

func stat(i: int) -> float:
	return float(Data.animon[id]["stats"][i])

func tiene_tipo(t: int) -> bool:
	for x in Data.animon[id]["tipos"]:
		if int(x) == t and t > 0:
			return true
	return false

func mover_hacia(obj: Vector2, delta: float) -> void:
	var d := obj - global_position
	var dist := d.length()
	if dist > 2.0:
		var vel: float = clamp(dist * 4.0, 0.0, 420.0)
		var paso := d.normalized() * vel * delta
		if paso.length() > dist:
			paso = d
		global_position += paso
		_anim(d)

func _anim(d: Vector2) -> void:
	var an := "down"
	if abs(d.x) > abs(d.y):
		an = "left" if d.x < 0 else "right"
	else:
		an = "up" if d.y < 0 else "down"
	if _spr.animation != an:
		_spr.play(an)

func destello() -> void:
	_flash = 0.6

func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		_spr.modulate = Color(1, 1, 1).lerp(Color(3, 3, 3), _flash / 0.6)
	else:
		_spr.modulate = Color(1, 1, 1)
