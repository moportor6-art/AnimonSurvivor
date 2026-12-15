extends Node
## ExperienceSystem: XP, nivel del entrenador y cola de subidas pendientes.

signal subio_nivel(nivel: int)

var xp := 0.0
var nivel := 1
var xp_sig := 5.0
var pendientes := 0
var _mult := 1.0
var mult_base := 1.0
var _mult_t := 0.0

func _ready() -> void:
	xp_sig = _requerido(1)

func _requerido(n: int) -> float:
	var X := Config.seccion("xp")
	if n <= 1:
		return float(X["base"])
	return float(X["base"]) + n * float(X["por_nivel"]) + pow(n, float(X["exponente"]))

## Bonus temporal de Lumen (adaptación de MoneyGainBuff de las recetas)
func mult_temporal(m: float, seg: float) -> void:
	_mult = max(_mult, m)
	_mult_t = max(_mult_t, seg)

func _process(delta: float) -> void:
	if _mult_t > 0.0:
		_mult_t -= delta
		if _mult_t <= 0.0:
			_mult = 1.0

func ganar(v: float) -> void:
	xp += v * _mult * mult_base
	while xp >= xp_sig:
		xp -= xp_sig
		nivel += 1
		xp_sig = _requerido(nivel)
		pendientes += 1
		subio_nivel.emit(nivel)
