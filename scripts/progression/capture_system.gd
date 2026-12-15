extends Node

const Meta := preload("res://scripts/meta/meta.gd")
## CaptureSystem: probabilidad de Bilia (con compasión) y resolución de la captura.

signal capturado(id: String, nivel: int)
signal necesita_eleccion(id: String, nivel: int)
signal xp_compensacion(valor: float)

var run
var companions
var _ultima_bilia := 0.0

func setup(p_run, p_companions) -> void:
	run = p_run
	companions = p_companions

func puede_soltar(id: String, bilias_en_suelo: int) -> bool:
	return not companions.linea_en_equipo(id) and bilias_en_suelo < Config.i("captura", "max_bilias_suelo")

func probabilidad(id: String) -> float:
	var C := Config.seccion("captura")
	var p := float(Data.animon[id]["captura"]) / 255.0 * float(C["factor"]) * Meta.bono("captura")
	if not companions.lleno():
		p *= 1.0 + (run.tiempo - _ultima_bilia) / float(C["compasion_seg"])
	return p

func registrar_bilia() -> void:
	_ultima_bilia = run.tiempo

## Al recoger una Bilia
func procesar(id: String, nv: int) -> void:
	nv = max(nv, companions.nivel_promedio() - Config.i("captura", "nivel_minimo_vs_promedio"))
	if companions.linea_en_equipo(id):
		xp_compensacion.emit(Config.f("captura", "xp_si_repetido") + nv)
		return
	run.capturas += 1
	if not companions.lleno():
		companions.agregar(id, nv)
		capturado.emit(id, nv)
	else:
		necesita_eleccion.emit(id, nv)

func reemplazar(m, id: String, nv: int) -> void:
	companions.reemplazar(m, id, nv)
	capturado.emit(id, nv)

func liberar(nivel_entrenador: int) -> void:
	xp_compensacion.emit(Config.f("captura", "xp_al_liberar") + nivel_entrenador)
