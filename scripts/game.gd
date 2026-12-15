extends Node2D
## GameManager: raíz de composición. Crea los sistemas, los conecta por señales y ejecuta el bucle.
## La lógica de cada sistema vive en su propio script (ver ROADMAP.md / CHANGELOG.md).

const RunManager := preload("res://scripts/core/run_manager.gd")
const Tamer := preload("res://scripts/player/tamer.gd")
const CompanionManager := preload("res://scripts/animon/companion_manager.gd")
const EnemySpawner := preload("res://scripts/enemies/enemy_spawner.gd")
const WaveDirector := preload("res://scripts/enemies/wave_director.gd")
const CombatManager := preload("res://scripts/combat/combat_manager.gd")
const ProjectileSystem := preload("res://scripts/combat/projectile_system.gd")
const FxSystem := preload("res://scripts/fx/fx_system.gd")
const ExperienceSystem := preload("res://scripts/progression/experience_system.gd")
const UpgradeSystem := preload("res://scripts/progression/upgrade_system.gd")
const LootSystem := preload("res://scripts/progression/loot_system.gd")
const CaptureSystem := preload("res://scripts/progression/capture_system.gd")
const ObjectSystem := preload("res://scripts/progression/object_system.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const UIManager := preload("res://scripts/ui/ui_manager.gd")

var mundo: Node2D
var suelo: Sprite2D
var camara: Camera2D
var tamer
var run
var companions
var spawner
var waves
var combat
var projectiles
var fx
var xp_sys
var upgrades
var loot
var capture
var objetos
var hud
var ui
var ms_logica := 0.0

func _ready() -> void:
	randomize()
	_crear_mundo()
	_crear_sistemas()
	_conectar()
	companions.agregar(Data.starter, Config.i("equipo", "nivel_inicial"))
	hud.mostrar_banner("¡Sobrevive %d minutos con %s!" % [int(run.duracion / 60.0), Data.animon[Data.starter]["nombre"]])

func _crear_mundo() -> void:
	mundo = Node2D.new()
	mundo.y_sort_enabled = true
	add_child(mundo)
	suelo = Sprite2D.new()
	suelo.texture = Data.tex("res://assets/ground/grass.png")
	suelo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	suelo.region_enabled = true
	suelo.region_rect = Rect2(0, 0, 4096, 4096)
	suelo.z_index = -1
	mundo.add_child(suelo)
	tamer = Tamer.new()
	mundo.add_child(tamer)
	camara = Camera2D.new()
	var z := Config.f("tamer", "zoom_camara")
	camara.zoom = Vector2(z, z)
	camara.position_smoothing_enabled = true
	camara.position_smoothing_speed = 8.0
	tamer.add_child(camara)

func _sistema(script, nombre: String):
	var n = script.new()
	n.name = nombre
	add_child(n)
	return n

func _crear_sistemas() -> void:
	run = _sistema(RunManager, "RunManager")
	fx = _sistema(FxSystem, "FxSystem")
	spawner = _sistema(EnemySpawner, "EnemySpawner")
	waves = _sistema(WaveDirector, "WaveDirector")
	combat = _sistema(CombatManager, "CombatManager")
	projectiles = _sistema(ProjectileSystem, "ProjectileSystem")
	xp_sys = _sistema(ExperienceSystem, "ExperienceSystem")
	upgrades = _sistema(UpgradeSystem, "UpgradeSystem")
	companions = _sistema(CompanionManager, "CompanionManager")
	capture = _sistema(CaptureSystem, "CaptureSystem")
	loot = _sistema(LootSystem, "LootSystem")
	objetos = _sistema(ObjectSystem, "ObjectSystem")
	hud = Hud.new()
	hud.name = "HUD"
	add_child(hud)
	ui = _sistema(UIManager, "UIManager")

	fx.setup(mundo)
	spawner.setup(mundo, tamer)
	waves.setup(run, spawner, tamer, camara)
	combat.setup(spawner, fx)
	upgrades.setup(tamer, companions)
	projectiles.setup(mundo, combat, spawner, fx, upgrades)
	companions.setup(mundo, tamer, combat, projectiles, spawner, upgrades, run)
	spawner.conectar(companions, combat)
	combat.companions = companions
	capture.setup(run, companions)
	loot.setup(mundo, tamer, upgrades, capture)
	objetos.setup(tamer, companions, spawner, loot, fx, run, xp_sys)
	hud.conectar_objetos(objetos)
	ui.objetos = objetos
	ui.setup(hud, upgrades, capture, companions, xp_sys, run, hud)

func _conectar() -> void:
	tamer.murio.connect(func(): run.terminar(false))
	run.termino.connect(_al_terminar)
	combat.enemigo_derrotado.connect(_al_derrotar)
	loot.recogido.connect(_al_recoger)
	xp_sys.subio_nivel.connect(_al_subir_nivel)
	capture.capturado.connect(func(id, nv): hud.mostrar_banner("¡Capturaste a %s! (Nv %d)" % [Data.animon[id]["nombre"], nv]))
	capture.necesita_eleccion.connect(func(id, nv): ui.pedir_captura(id, nv))
	capture.xp_compensacion.connect(func(v): xp_sys.ganar(v))
	companions.equipo_cambiado.connect(func(): hud.refrescar_equipo(companions.equipo))
	companions.evoluciono.connect(_al_evolucionar)
	companions.cayo.connect(func(m): hud.mostrar_banner("¡%s quedó debilitado!" % Data.animon[m.id]["nombre"]))
	companions.reanimado.connect(func(m): hud.mostrar_banner("¡%s volvió al combate!" % Data.animon[m.id]["nombre"]))
	companions.emergencia.connect(_al_emergencia)
	companions.uso_apoyo.connect(func(m, s, _o): hud.aviso_skill(m.id, s))
	companions.aprendio.connect(func(m, s): hud.aviso_skill(m.id, s))
	waves.aviso.connect(hud.mostrar_banner)
	waves.jefe_aparecio.connect(hud.mostrar_jefe)
	hud.pausa_pedida.connect(ui.abrir_pausa)
	ui.modal_cerrado.connect(func(): loot.bloqueado = false)
	objetos.cofre_abierto.connect(func(r, c): ui.pedir_cofre(r, c))

# ---------------------------------------------------------------- bucle
func _process(delta: float) -> void:
	if run.terminada:
		return
	var t0 := Time.get_ticks_usec()
	run.avanzar(delta)
	tamer.dir_input = _leer_input()
	suelo.position = (camara.get_screen_center_position() / 256.0).floor() * 256.0
	companions.actualizar(delta)
	spawner.actualizar(delta, waves.punto_aparicion)
	projectiles.actualizar()
	loot.actualizar(delta)
	objetos.actualizar(delta)
	waves.actualizar(delta)
	hud.actualizar(delta, run, xp_sys, tamer)
	ms_logica = (Time.get_ticks_usec() - t0) / 1000.0

func _leer_input() -> Vector2:
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A): v.x -= 1
	if Input.is_key_pressed(KEY_D): v.x += 1
	if Input.is_key_pressed(KEY_W): v.y -= 1
	if Input.is_key_pressed(KEY_S): v.y += 1
	var jv: Vector2 = hud.joy.vector()
	if jv.length() > 0.05:
		v = jv
	return v.limit_length(1.0)

# ---------------------------------------------------------------- eventos
func _al_derrotar(info: Dictionary) -> void:
	run.derrotados += 1
	loot.al_derrotar(info)
	objetos.al_derrotar(info)
	if info["clase"] == "jefe":
		hud.mostrar_banner("¡Derrotaste al jefe %s!" % Data.animon[info["id"]]["nombre"])
		if waves.es_jefe_final(info["enemigo"]):
			run.terminar(true)

func _al_recoger(tipo: String, valor: float, especie: String, nv: int) -> void:
	match tipo:
		"xp":
			xp_sys.ganar(valor)
		"cura":
			tamer.curar(valor)
			fx.texto(tamer.global_position + Vector2(0, -70), "+%d PV" % int(valor), Color(0.4, 1, 0.5), 0.9)
		"bilia":
			fx.captura(tamer.global_position + Vector2(0, -40), Data.TIPO_COLOR[int(Data.animon[especie]["tipos"][1])])
			capture.procesar(especie, nv)
		"objeto":
			if especie != "":
				objetos.obtener(especie)
				fx.texto(tamer.global_position + Vector2(0, -64), Data.objetos[especie]["nombre"], Color(1, 0.9, 0.55), 0.9)
		"cofre":
			objetos.abrir_cofre(especie)
	if ui.abierto():
		loot.bloqueado = true

func _al_subir_nivel(_n: int) -> void:
	companions.subir_todos(1)
	ui.pedir_subida()
	loot.bloqueado = true

func _al_evolucionar(a: String, b: String) -> void:
	hud.mostrar_banner("¡%s evolucionó a %s!" % [Data.animon[a]["nombre"], Data.animon[b]["nombre"]])
	ui.pedir_evolucion(a, b)

## Modo emergencia: todos los Animon debilitados, Trey sobrevive solo (más rápido)
func _al_emergencia(activa: bool) -> void:
	var m := Config.f("supervivencia", "emergencia_vel_mult")
	if activa:
		tamer.velocidad *= m
		hud.mostrar_banner("¡Modo emergencia! Sobrevive hasta que tu equipo se recupere")
	else:
		tamer.velocidad /= m

func _al_terminar(victoria: bool) -> void:
	ui.abrir_fin(victoria)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not ui.abierto():
		ui.abrir_pausa()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if ui != null and not ui.abierto() and run != null and not run.terminada:
			ui.abrir_pausa()
