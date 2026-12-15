extends SceneTree
## Prueba rápida (0.18.1) sin partida: duración mínima de las fases del jefe, defensa y tope suave del dinero.
## godot --headless --path . -s tools/pruebas/jefes_economia_unidad.gd

var fallos := 0

func ok(c: bool, txt: String) -> void:
	print(("OK    " if c else "FALLO ") + txt)
	if not c:
		fallos += 1

var _hecho := false

## Se ejecuta en el primer fotograma para que los autoloads (Data, Config) ya tengan sus datos
func _process(_d: float) -> bool:
	if _hecho:
		return true
	_hecho = true
	_probar()
	return true

func _probar() -> void:
	var Enemy = load("res://scripts/enemies/enemy.gd")
	var Meta = load("res://scripts/meta/meta.gd")
	var e = Enemy.new()
	root.add_child(e)
	e.setup("cadedro", 30, "jefe", {"fases": 4})
	e.fase_min = 5.0
	var pv0: float = e.pv_max
	e.herir(pv0 * 10.0, Vector2.ZERO)
	ok(e.pv > pv0 * 0.75 - 2.0 and e.fase == 1, "un golpe enorme no salta la primera barra antes de tiempo")
	e.fase_t = 5.0
	e.herir(pv0 * 0.3, Vector2.ZERO)
	ok(e.fase == 2 and e.fase_t == 0.0, "pasado el mínimo cambia de fase y reinicia el contador")
	e.herir(pv0 * 10.0, Vector2.ZERO)
	ok(e.fase == 2 and e.pv > 0.0, "la nueva fase también dura un mínimo")
	e.fase = 4
	e.fase_t = 0.0
	ok(not e.herir(pv0 * 10.0, Vector2.ZERO), "en la última fase no muere antes del mínimo")
	e.fase_t = 5.0
	ok(e.herir(pv0 * 10.0, Vector2.ZERO), "en la última fase muere pasado el mínimo")
	e.setup("cadedro", 30, "jefe", {"fases": 1})
	e.defensa = 0.5
	e.herir(100.0, Vector2.ZERO)
	ok(is_equal_approx(e.pv, e.pv_max - 50.0), "la defensa reduce el daño a la mitad")

	Meta.reiniciar()
	Meta.dinero()  # carga defs
	var D: Dictionary = Meta.defs["dinero"]
	var poco: int = Meta.dinero_partida({"minutos": 1.0})
	ok(poco == int(round(float(D["por_minuto"]) * Meta.bono("dinero"))), "por debajo del tope no cambia nada")
	var mucho: int = Meta.dinero_partida({"derrotados": 1000000})
	var tope := float(D["tope_suave"])
	var esperado: float = (tope + (1000000.0 * float(D["por_derrotado"]) - tope) * float(D["tope_exceso"])) * Meta.bono("dinero")
	ok(absf(mucho - esperado) <= 1.0, "por encima del tope solo cuenta una parte (%d)" % mucho)
	print("RESULTADO: %s" % ("todo bien" if fallos == 0 else "%d fallos" % fallos))
	quit(1 if fallos > 0 else 0)
