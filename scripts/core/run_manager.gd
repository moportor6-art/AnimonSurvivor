extends Node
## Estado de la partida: tiempo, estadísticas y fin (victoria/derrota).

signal termino(victoria: bool)

var tiempo := 0.0
var duracion := 1800.0
var derrotados := 0
var capturas := 0
var terminada := false
var victoria := false

func _ready() -> void:
	duracion = Config.f("partida", "duracion_seg")

func avanzar(delta: float) -> void:
	if not terminada:
		tiempo += delta

func minuto() -> float:
	return tiempo / 60.0

func terminar(gano: bool) -> void:
	if terminada:
		return
	terminada = true
	victoria = gano
	termino.emit(gano)

func texto_tiempo() -> String:
	var t := int(tiempo)
	return "%02d:%02d" % [t / 60, t % 60]
