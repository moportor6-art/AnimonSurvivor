extends Node
## 0.16: sigue las misiones del mapa y el desafío elegido durante la partida.

const Contratos := preload("res://scripts/meta/contratos.gd")
const Meta := preload("res://scripts/meta/meta.gd")

signal mision_cumplida(m: Dictionary, personajes: Array)
signal desafio_superado(d: Dictionary, dinero: int)
signal personajes_nuevos(lista: Array)

var game
var mapa_id := ""
var kills := {}
var jefes := 0
var evoluciones := 0
var perdidos := 0  # 1.0: misión «Animon perdido»
var _perdidos_base := 0
var lista: Array = []
var _t := 0.0
var desafio_ok := false

func setup(p_game) -> void:
	game = p_game
	mapa_id = Data.mapa_id
	lista = Contratos.misiones(mapa_id)
	_perdidos_base = Meta.contador("perdidos")

func al_derrotar(info: Dictionary) -> void:
	kills[info["id"]] = int(kills.get(info["id"], 0)) + 1
	if info["clase"] == "jefe":
		jefes += 1
	var e = info.get("enemigo")
	if e != null and is_instance_valid(e) and e.perdido:
		perdidos += 1

func al_evolucionar() -> void:
	evoluciones += 1

func nivel_estrellas() -> int:
	var base := int(game.mapa.def.get("dificultad", 1)) if not game.mapa.def.is_empty() else 1
	return Data.estrellas if Data.estrellas > 0 else base

## Progreso actual de una misión en esta partida: [valor, objetivo]
func progreso(m: Dictionary) -> Array:
	var c := int(m.get("cantidad", 1))
	match str(m["tipo"]):
		"derrotar": return [int(kills.get(m["especie"], 0)), c]
		"derrotados": return [game.run.derrotados, c]
		"capturas": return [game.run.capturas, c]
		"sobrevivir":
			if nivel_estrellas() < int(m.get("estrellas", 0)):
				return [0, c]
			return [int(game.run.tiempo / 60.0), c]
		"jefe": return [jefes, c]
		"perdido": return [perdidos + Meta.contador("perdidos") - _perdidos_base, c]  # derrotados + capturados
		"nivel": return [game.xp_sys.nivel, c]
		"evoluciones": return [evoluciones, c]
	return [0, 1]

func actualizar(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	for m in lista:
		if Contratos.completada(m["id"]) or str(m["tipo"]) in ["ganar", "desafio"]:
			continue
		var p := progreso(m)
		if int(p[0]) >= int(p[1]):
			_cumplir(m)
	# desafíos que se resuelven durante la partida
	var d := Contratos.dz(Contratos.desafio)
	if d.is_empty():
		return
	match str(d["id"]):
		"contrarreloj":
			if game.run.derrotados >= int(d["derrotados"]):
				game.run.terminar(true)
			elif game.run.tiempo >= float(d["minutos"]) * 60.0:
				game.hud.mostrar_banner("¡Se acabó el tiempo del contrarreloj!")
				game.run.terminar(false)
		"horda":
			if not desafio_ok and game.run.tiempo >= float(d["minutos"]) * 60.0:
				_superar_desafio(d)

func _cumplir(m: Dictionary) -> void:
	var nuevos := Contratos.completar(m["id"])
	mision_cumplida.emit(m, nuevos)

func _superar_desafio(d: Dictionary) -> void:
	if desafio_ok:
		return
	desafio_ok = true
	var antes := Contratos.bloqueados()
	var p := Contratos.superar(d["id"], mapa_id)
	desafio_superado.emit(d, p)
	var nuevos := []
	for pid in antes:
		if Contratos.desbloqueado(pid):
			nuevos.append(Contratos.pj(pid))
	if not nuevos.is_empty():
		personajes_nuevos.emit(nuevos)
	for m in lista:
		if str(m["tipo"]) == "desafio" and m.get("desafio", "") == d["id"] and not Contratos.completada(m["id"]):
			_cumplir(m)

## Al terminar: misiones de victoria y desafíos que piden ganar
func al_terminar(victoria: bool) -> void:
	actualizar(1.0)
	if victoria:
		for m in lista:
			if str(m["tipo"]) == "ganar" and not Contratos.completada(m["id"]) and nivel_estrellas() >= int(m.get("estrellas", 0)):
				_cumplir(m)
		var d := Contratos.dz(Contratos.desafio)
		if not d.is_empty() and str(d["id"]) != "horda":
			_superar_desafio(d)

## Texto corto para el HUD con las misiones pendientes del mapa
func resumen() -> String:
	var t := []
	for m in lista:
		if Contratos.completada(m["id"]) or str(m["tipo"]) in ["ganar", "desafio"]:
			continue
		var p := progreso(m)
		t.append("%s %d/%d" % [m["nombre"], min(int(p[0]), int(p[1])), int(p[1])])
	return "\n".join(t)
