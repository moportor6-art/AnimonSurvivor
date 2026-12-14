extends RefCounted
## StatusEffects de una criatura (enemigo o Animon). Traduce los efectos originales de las skills
## (ChangeStat, ApplyEoT, ChangeIncomingDamageEffect, ChangeOutgoingDamageEffect, ChangeCritChanceEffect,
## ChangeHealing) a efectos con duración en segundos (1 turno original = Config estados.seg_por_turno).

## Bits de estadística del juego original (campo Stat de ChangeStat; -1 = todas)
const ATQ := 1
const DEF := 2
const ATQ_E := 4
const DEF_E := 8
const AGI := 16
const CRIT := 32
const NOMBRES := {1: "ATQ", 2: "DEF", 4: "ATQ.E", 8: "DEF.E", 16: "AGI", 32: "CRÍT"}

var lista: Array = []  # {clase, valor, t, positivo, bits?, tick?}

func limpiar() -> void:
	lista.clear()

func agregar(clase: String, valor: float, seg: float, positivo: bool, bits := 0) -> void:
	# mismo efecto y misma fuente: renueva duración en vez de acumular sin fin
	for e in lista:
		if e["clase"] == clase and e["bits"] == bits and sign(e["valor"]) == sign(valor):
			if clase == "stat":
				e["valor"] = clamp(e["valor"] + valor, -Config.f("estados", "etapas_max"), Config.f("estados", "etapas_max"))
			else:
				e["valor"] = valor
			e["t"] = max(e["t"], seg)
			return
	lista.append({"clase": clase, "valor": valor, "t": seg, "positivo": positivo, "bits": bits, "tick": 0.0})

## Avanza el tiempo; devuelve el daño por turno (DoT) que toca aplicar este cuadro
func actualizar(delta: float) -> float:
	var dano := 0.0
	var turno := Config.f("estados", "seg_por_turno")
	for i in range(lista.size() - 1, -1, -1):
		var e: Dictionary = lista[i]
		e["t"] -= delta
		if e["clase"] == "dot":
			e["tick"] += delta
			if e["tick"] >= turno:
				e["tick"] -= turno
				dano += e["valor"]
		if e["t"] <= 0.0:
			lista.remove_at(i)
	return dano

## Etapas acumuladas de un bit de estadística
func etapas(bit: int) -> float:
	var s := 0.0
	for e in lista:
		if e["clase"] == "stat" and (e["bits"] == -1 or (e["bits"] & bit) != 0):
			s += e["valor"]
	return clamp(s, -Config.f("estados", "etapas_max"), Config.f("estados", "etapas_max"))

## Multiplicador de una estadística: +etapa_mult por etapa positiva; 1/(1+etapa_mult*|n|) si es negativa
func mult(bit: int) -> float:
	var n := etapas(bit)
	var k := Config.f("estados", "etapa_mult")
	return 1.0 + k * n if n >= 0.0 else 1.0 / (1.0 + k * -n)

func producto(clase: String) -> float:
	var m := 1.0
	for e in lista:
		if e["clase"] == clase:
			m *= e["valor"]
	return m

func tiene(clase: String) -> bool:
	for e in lista:
		if e["clase"] == clase:
			return true
	return false

## Dispel original: quita efectos positivos (buffs) o negativos
func disipar(positivos: bool, cantidad := 99) -> int:
	var n := 0
	for i in range(lista.size() - 1, -1, -1):
		if n >= cantidad:
			break
		if lista[i]["positivo"] == positivos:
			lista.remove_at(i)
			n += 1
	return n

static func texto_bits(bits: int) -> String:
	if bits == -1:
		return "TODO"
	var p := []
	for b in NOMBRES:
		if (bits & b) != 0:
			p.append(NOMBRES[b])
	return "/".join(p)
