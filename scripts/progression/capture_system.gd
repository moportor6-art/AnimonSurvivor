extends Node

const Meta := preload("res://scripts/meta/meta.gd")
## CaptureSystem: probabilidad de Bilia (con compasión) y resolución de la captura.

signal capturado(id: String, nivel: int)
signal necesita_eleccion(id: String, nivel: int)
signal xp_compensacion(valor: float)
signal decision(id: String, reemplazado: String)

const Contratos := preload("res://scripts/meta/contratos.gd")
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
	var p := float(Data.animon[id]["captura"]) / 255.0 * float(C["factor"]) * Meta.bono("captura") * Contratos.pasiva("captura") * Contratos.temporal("captura")
	if not companions.lleno():
		p *= 1.0 + (run.tiempo - _ultima_bilia) / float(C["compasion_seg"])
	return p

func registrar_bilia() -> void:
	_ultima_bilia = run.tiempo

## Al recoger una Bilia
var perdido_pendiente := false

func procesar(id: String, nv: int, perdido := false) -> void:
	nv = max(nv, companions.nivel_promedio() - Config.i("captura", "nivel_minimo_vs_promedio"))
	perdido_pendiente = perdido
	if perdido:
		Meta.sumar("perdidos")
	if companions.linea_en_equipo(id) and not perdido:
		xp_compensacion.emit(Config.f("captura", "xp_si_repetido") + nv)
		return
	run.capturas += 1
	if not companions.lleno():
		companions.perdido_siguiente = perdido_pendiente
		companions.agregar(id, nv)
		capturado.emit(id, nv)
	elif Opciones.g("cambio_inteligente"):
		cambio_inteligente(id, nv)
	else:
		necesita_eleccion.emit(id, nv)

## Cambio inteligente: compara al capturado con cada Animon del equipo en el contexto del resto
## (estadísticas, nivel, rol que falta, tipos nuevos y sinergias) y reemplaza al que menos aporta.
## Si el equipo ya es mejor, lo libera (+XP). Pesos en balance.json > cambio_inteligente.
func cambio_inteligente(id: String, nv: int) -> void:
	var m = mejor_reemplazo(id, nv)
	if m == null:
		liberar(nv)
		decision.emit(id, "")
	else:
		var viejo: String = m.id
		reemplazar(m, id, nv)
		decision.emit(id, viejo)

func mejor_reemplazo(id: String, nv: int):
	var C := Config.seccion("cambio_inteligente")
	var mejor = null
	var md := float(C["umbral"])
	for m in companions.equipo:
		if bool(C["proteger_inicial"]) and Data.animon[m.id]["linea"] == Data.animon[Data.starter]["linea"]:
			continue
		var resto: Array = companions.equipo.filter(func(x): return x != m)
		var delta := puntaje(id, nv, resto) - puntaje(m.id, m.nivel, resto)
		if delta > md:
			md = delta
			mejor = m
	return mejor

func puntaje(id: String, nv: int, resto: Array) -> float:
	var C := Config.seccion("cambio_inteligente")
	var p := float(Data.poder_total(id)) / float(C["stats_referencia"]) * float(C["peso_stats"]) * (1.0 + nv * float(C["nivel_peso"]))
	var rol := Data.rol(id)
	var mismos := 0
	var tipos := {}
	for o in resto:
		if Data.rol(o.id) == rol:
			mismos += 1
		for t in Data.animon[o.id]["tipos"]:
			tipos[int(t)] = int(tipos.get(int(t), 0)) + 1
	p += float(C["rol_faltante"]) if mismos == 0 else float(C["rol_repetido"]) * (mismos - 1)
	for t in Data.animon[id]["tipos"]:
		if int(t) <= 0:
			continue
		if not tipos.has(int(t)):
			p += float(C["tipo_nuevo"])
		else:
			p += float(C["sinergia"])
	return p

func reemplazar(m, id: String, nv: int) -> void:
	companions.perdido_siguiente = perdido_pendiente
	companions.reemplazar(m, id, nv)
	capturado.emit(id, nv)

func liberar(nivel_entrenador: int) -> void:
	xp_compensacion.emit(Config.f("captura", "xp_al_liberar") + nivel_entrenador)
