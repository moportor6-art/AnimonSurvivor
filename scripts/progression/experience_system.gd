extends Node
## ExperienceSystem: XP, nivel del entrenador y cola de subidas pendientes.

signal subio_nivel(nivel: int)

var xp := 0.0
var nivel := 1
var xp_sig := 5.0
var pendientes := 0

func _ready() -> void:
	xp_sig = _requerido(1)

func _requerido(n: int) -> float:
	var X := Config.seccion("xp")
	if n <= 1:
		return float(X["base"])
	return float(X["base"]) + n * float(X["por_nivel"]) + pow(n, float(X["exponente"]))

func ganar(v: float) -> void:
	xp += v
	while xp >= xp_sig:
		xp -= xp_sig
		nivel += 1
		xp_sig = _requerido(nivel)
		pendientes += 1
		subio_nivel.emit(nivel)
