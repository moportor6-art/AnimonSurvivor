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
const Holoken := preload("res://scripts/combat/holoken.gd")
const Contratos := preload("res://scripts/meta/contratos.gd")
const MisionesRun := preload("res://scripts/progression/misiones.gd")
const Historia := preload("res://scripts/historia/historia.gd")
const LumenEncuentros := preload("res://scripts/progression/lumen_encuentros.gd")
const Meta := preload("res://scripts/meta/meta.gd")
const Quirks := preload("res://scripts/animon/quirks.gd")
const Activos := preload("res://scripts/progression/activos.gd")
const Habilidades := preload("res://scripts/enemies/habilidades.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Mapa := preload("res://scripts/world/mapa.gd")
const Clima := preload("res://scripts/world/clima.gd")
const Guardado := preload("res://scripts/meta/guardado.gd")
const EnemyScript := preload("res://scripts/enemies/enemy.gd")
const SkillFX := preload("res://scripts/fx/skill_fx.gd")
const Vegetacion := preload("res://scripts/world/vegetacion.gd")
const UIManager := preload("res://scripts/ui/ui_manager.gd")
const EventosMapa := preload("res://scripts/world/eventos_mapa.gd")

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
var holoken
var misiones
var lumen
var eventos  # 0.19: tiendas, candados, teletransportes y periódico
var activos
var habilidades
## estadísticas de la partida (dinero y logros)
var stats := {"elites": 0, "jefes": 0}
var _t_logros := 0.0
var hud
var ui
var ms_logica := 0.0
var mapa
var clima
var _t_autoguardado := 0.0
var _t_granizo := 0.0
var cargada := false
var skillfx
var vegetacion
var _destello: ColorRect
var _sacudida := 0.0
var _sacudida_f := 0.0
var _sacudida_total := 0.0
var _sacudida_fase := 0.0
var _t_sin_sacudida := 0.0
var _t_sin_destello := 0.0
var _t_musica := 0.0
var _musica_fin := ""

func _ready() -> void:
	randomize()
	_crear_mundo()
	_crear_sistemas()
	_conectar()
	_aplicar_tienda()
	_t_autoguardado = Config.f("guardado", "autoguardado_seg")
	if not Guardado.cargar_al_iniciar.is_empty():
		var d: Dictionary = Guardado.cargar_al_iniciar
		Guardado.cargar_al_iniciar = {}
		Guardado.restaurar(self, d)
		cargada = true
		hud.mostrar_banner("Partida cargada: %s, %s" % [mapa.def.get("nombre", ""), run.texto_tiempo()])
	else:
		companions.agregar(Data.starter, Config.i("equipo", "nivel_inicial"))
		Meta.registrar_captura(Data.starter, false)
		if not Contratos.activo("monotipo"):
			_extras_aniespacio()
		Meta.sumar("partidas")
		var dz := Contratos.dz(Contratos.desafio)
		if not Historia.combate.is_empty():
			_iniciar_combate_historia()
		elif not dz.is_empty():
			hud.mostrar_banner("Desafío «%s»: %s" % [dz["nombre"], dz["objetivo"]])
		else:
			hud.mostrar_banner("¡Sobrevive %d minutos en %s con %s!" % [int(run.duracion / 60.0), mapa.def.get("nombre", "el campo"), Data.animon[Data.starter]["nombre"]])
	_revisar_logros()
	Audio.clima(clima.actual)
	_musica_partida(true)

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
	mapa = Mapa.new()
	mapa.name = "Mapa"
	mundo.add_child(mapa)
	mapa.cargar(Data.mapa_id)
	tamer = Tamer.new()
	mundo.add_child(tamer)
	if mapa.activo:
		suelo.visible = false
		tamer.mapa = mapa
		tamer.position = mapa.inicio()
	camara = Camera2D.new()
	var z := Config.f("tamer", "zoom_camara")
	camara.zoom = Vector2(z, z)
	camara.position_smoothing_enabled = true
	camara.position_smoothing_speed = 8.0
	tamer.add_child(camara)
	if mapa.activo:
		var lim: Rect2 = mapa.limites()
		camara.limit_left = int(lim.position.x)
		camara.limit_top = int(lim.position.y)
		camara.limit_right = int(lim.end.x)
		camara.limit_bottom = int(lim.end.y)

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
	misiones = _sistema(MisionesRun, "Misiones")
	lumen = _sistema(LumenEncuentros, "Lumen")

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
	combat.objetos = objetos
	misiones.setup(self)
	tamer.usar_personaje(Contratos.actual())
	holoken = Holoken.new()
	holoken.name = "Holoken"
	mundo.add_child(holoken)
	holoken.setup(tamer, spawner, combat, companions, upgrades, fx, loot)
	ui.holoken = holoken
	companions.objetos = objetos
	activos = _sistema(Activos, "Activos")
	activos.setup(tamer, companions, xp_sys, holoken, spawner, combat, capture, objetos, fx, run)
	hud.conectar_activos(activos)
	habilidades = Habilidades.new()
	habilidades.name = "Habilidades"
	mundo.add_child(habilidades)
	habilidades.setup(spawner, tamer, companions, combat, fx, loot)
	spawner.habilidades = habilidades
	spawner.run = run
	ui.objetos = objetos
	ui.setup(hud, upgrades, capture, companions, xp_sys, run, hud)
	# mundo (0.11): mapa horneado, clima y día/noche
	clima = Clima.new()
	clima.name = "Clima"
	add_child(clima)
	clima.setup(mundo, mapa.def if not mapa.def.is_empty() else Data.mapa_def("campo"))
	companions.mapa = mapa
	companions.clima = clima
	spawner.mapa = mapa
	spawner.clima = clima
	waves.mapa = mapa
	waves.clima = clima
	objetos.mapa = mapa
	combat.clima = clima
	vegetacion = Vegetacion.new()
	vegetacion.name = "Vegetacion"
	mapa.add_child(vegetacion)
	vegetacion.cargar(mapa, mundo, tamer)
	var originales: Array = []
	if mapa.activo and FileAccess.file_exists(mapa.def["carpeta"] + "vegetacion.json"):
		originales = JSON.parse_string(FileAccess.get_file_as_string(mapa.def["carpeta"] + "vegetacion.json")).get("objetos", [])
	mapa.poblar(mundo, originales)
	mapa.preparar_sectores(Config.i("progreso_mapa", "sectores"))
	if Historia.combate.is_empty():
		lumen.setup(self)
	lumen.aviso.connect(func(t): hud.mostrar_banner(t))
	eventos = EventosMapa.new()
	eventos.name = "EventosMapa"
	add_child(eventos)
	if Historia.combate.is_empty():
		eventos.setup(self)
	eventos.aviso.connect(func(t): hud.mostrar_banner(t))
	skillfx = SkillFX.new()
	skillfx.name = "SkillFX"
	mundo.add_child(skillfx)
	projectiles.skillfx = skillfx
	companions.skillfx = skillfx
	habilidades.skillfx = skillfx
	skillfx.camara.connect(_camara_fx)
	if mapa.vista3d:
		load("res://scripts/world/vista3d.gd").aplicar(mundo, mapa, [habilidades], [tamer])
	_destello = ColorRect.new()
	_destello.color = Color(1, 1, 1, 0)
	_destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_destello.set_anchors_preset(Control.PRESET_FULL_RECT)
	var capa := CanvasLayer.new()
	capa.layer = 4
	add_child(capa)
	capa.add_child(_destello)
	hud.minimapa.mapa = mapa
	hud.minimapa.clima = clima
	hud.minimapa.tamer = tamer
	hud.minimapa.eventos = eventos
	# 1.0: HUD como el original
	hud.selector.companions = companions
	hud.selector.holoken = holoken
	hud.selector.fx = fx
	hud.selector.tamer = tamer
	hud.rastreador.misiones = misiones
	if not Historia.combate.is_empty():
		var hc: Dictionary = Historia.combate
		hud.rastreador.principal = {"titulo": "Historia", "objetivo": ("Derrota a %s" % hc["nombre"]) if hc.has("nombre") and str(hc.get("tipo", "")) == "jefe" else "Derrota a los Animon salvajes"}
	if mapa.activo:
		hud.cartel_zona.mostrar(str(mapa.def.get("nombre", "")))
	hud.minimapa.spawner = spawner
	hud.minimapa.loot = loot
	ui.juego = self

func _conectar() -> void:
	tamer.murio.connect(func(): run.terminar(false))
	run.termino.connect(_al_terminar)
	misiones.mision_cumplida.connect(_al_mision)
	misiones.desafio_superado.connect(_al_desafio)
	misiones.personajes_nuevos.connect(func(l): for p in l: hud.mostrar_banner("¡Nuevo personaje: %s!" % p["nombre"]))
	combat.enemigo_derrotado.connect(_al_derrotar)
	loot.recogido.connect(_al_recoger)
	xp_sys.subio_nivel.connect(_al_subir_nivel)
	capture.capturado.connect(func(id, nv): hud.mostrar_banner("¡Capturaste a %s! (Nv %d)" % [Data.animon[id]["nombre"], nv]))
	capture.capturado.connect(func(id, _nv): Audio.sfx("captura_ok"); Audio.grito(id))
	companions.cayo.connect(func(_m): Audio.sfx("animon_caido"))
	companions.reanimado.connect(func(m): Audio.grito(m.id, -6.0))
	waves.jefe_aparecio.connect(func(e, _f): Audio.sfx("jefe_aparece"); Audio.grito(e.id))
	objetos.usado.connect(func(_id, _o): Audio.sfx("objeto_usar"))
	objetos.cofre_abierto.connect(func(_r, _c): Audio.sfx("cofre"))
	activos.capturado.connect(func(_id, _nv, _b): Audio.sfx("captura_inicio"))
	capture.necesita_eleccion.connect(func(id, nv): ui.pedir_captura(id, nv))
	capture.xp_compensacion.connect(func(v): xp_sys.ganar(v))
	companions.equipo_cambiado.connect(func(): hud.refrescar_equipo(companions.equipo))
	companions.evoluciono.connect(_al_evolucionar)
	companions.cayo.connect(func(m): hud.mostrar_banner("¡%s quedó debilitado!" % Data.animon[m.id]["nombre"]))
	companions.reanimado.connect(func(m): hud.mostrar_banner("¡%s volvió al combate!" % Data.animon[m.id]["nombre"]))
	companions.emergencia.connect(_al_emergencia)
	companions.uso_apoyo.connect(func(m, s, _o): hud.aviso_skill(m.id, s))
	companions.uso_apoyo.connect(func(m, s, o): skillfx.lanzar(s, m.global_position + Vector2(0, -14), m); skillfx.jugar(s, (o.global_position if o != null and is_instance_valid(o) else m.global_position) + Vector2(0, -14), m); Audio.skill(str(s.get("id", ""))))
	companions.aprendio.connect(func(m, s): hud.aviso_skill(m.id, s))
	waves.aviso.connect(hud.mostrar_banner)
	waves.jefe_aparecio.connect(hud.mostrar_jefe)
	hud.pausa_pedida.connect(ui.abrir_pausa)
	ui.modal_cerrado.connect(func(): loot.bloqueado = false)
	objetos.cofre_abierto.connect(func(r, c): ui.pedir_cofre(r, c))
	objetos.usado.connect(_al_usar_objeto)
	holoken.poder_usado.connect(_al_poder_holoken)
	companions.cayo.connect(_al_caer)
	capture.capturado.connect(func(id, _nv): Meta.registrar_captura(id))
	activos.capturado.connect(_al_capturar_bilia)
	capture.decision.connect(func(id, viejo): hud.mostrar_banner(("Cambio inteligente: %s reemplaza a %s" % [Data.animon[id]["nombre"], Data.animon[viejo]["nombre"]]) if viejo != "" else ("Cambio inteligente: %s liberado (+XP), tu equipo ya es mejor" % Data.animon[id]["nombre"])))
	companions.skill_nueva.connect(func(m, s): ui.pedir_skill(m, s))
	objetos.memopiedra.connect(_al_memopiedra)
	habilidades.aviso.connect(hud.mostrar_banner)
	habilidades.invocar.connect(func(id, nv, pos): spawner.crear(id if id != "" else waves.especie_debil(), nv, pos, "normal", {"arquetipo": ""}))
	mapa.interactuado.connect(_al_interactuar)
	companions.aviso_evolucion.connect(hud.mostrar_banner)
	clima.cambio_clima.connect(_al_cambiar_clima)
	clima.cambio_clima.connect(func(c): Audio.clima(c))
	clima.cambio_hora.connect(func(noche): hud.mostrar_banner("Cae la noche: más Animon evanescentes y perdidos" if noche else "Amanece en Talea"))

# ---------------------------------------------------------------- bucle
func _process(delta: float) -> void:
	if run.terminada:
		return
	var t0 := Time.get_ticks_usec()
	run.avanzar(delta)
	tamer.dir_input = _leer_input()
	if not mapa.activo:
		suelo.position = (camara.get_screen_center_position() / 256.0).floor() * 256.0
	clima.actualizar(delta)
	_mundo(delta)
	companions.actualizar(delta)
	spawner.actualizar(delta, waves.punto_aparicion)
	projectiles.actualizar()
	loot.actualizar(delta)
	objetos.actualizar(delta)
	if not Contratos.activo("sin_holoken"):
		holoken.actualizar(delta)
	misiones.actualizar(delta)
	lumen.actualizar(delta)
	eventos.actualizar(delta)
	activos.actualizar(delta)
	habilidades.actualizar(delta)
	_t_logros -= delta
	if _t_logros <= 0.0:
		_t_logros = 3.0
		_revisar_logros()
	waves.actualizar(delta)
	hud.actualizar(delta, run, xp_sys, tamer)
	ms_logica = (Time.get_ticks_usec() - t0) / 1000.0

## Música original según lo que pasa: segador > jefe (y su fase) > zona de día o de noche (con su ambiente)
func _musica_partida(forzar := false) -> void:
	if run.terminada:
		return
	if _hist_musica != "" and (waves.jefe_actual == null or _hist_jefe != null):
		Audio.musica(_hist_musica)
		return
	if lumen != null and lumen.musica != "" and waves.jefe_actual == null:
		Audio.musica(lumen.musica)
		return
	var MJ: Dictionary = Audio.datos.get("musica_juego", {})
	var zona: Dictionary = MJ.get(Data.mapa_id, MJ.get("campo", {}))
	var id: String = zona.get("noche" if clima.noche else "dia", "")
	var jefe = waves.jefe_actual
	var hay_segador := false
	for e in spawner.activos:
		if e.activo and e.segador:
			hay_segador = true
			break
	if hay_segador:
		id = MJ.get("segador", id)
	elif jefe != null and is_instance_valid(jefe) and jefe.activo and jefe.clase == "jefe":
		var J: Dictionary = MJ.get("jefes", {})
		id = J.get(jefe.id, J.get("defecto", id))
		if jefe.fase >= 2 and jefe.fases > 1:
			id = MJ.get("jefe_fase2", id)
	Audio.musica(id)
	Audio.ambiente(zona.get("amb", ""))

## Cámara de las animaciones originales (VFXImpactImpulse, PostProcessWeight, FOVChange) adaptada:
## sacudida suave y destello breve. Opciones › Gráficos › Sacudidas y destellos de skills.
func _camara_fx(tipo: String, fuerza: float, dur: float) -> void:
	if not Opciones.g("fx_camara"):
		return
	# 0.18: sin temblor continuo: pausa mínima entre sacudidas y destellos, fuerza limitada y regulable
	var k: float = Opciones.g("sacudida_intensidad")
	if tipo == "sacudida":
		if _t_sin_sacudida > 0.0 or _sacudida > 0.0 or k <= 0.0:
			return
		_t_sin_sacudida = Config.f("skill_fx", "sacudida_enfriamiento")
		_sacudida = minf(dur + 0.08, Config.f("skill_fx", "sacudida_max_dur"))
		_sacudida_total = _sacudida
		_sacudida_f = minf(fuerza, Config.f("skill_fx", "sacudida_max_px")) * k
	elif tipo == "destello":
		if _t_sin_destello > 0.0:
			return
		_t_sin_destello = Config.f("skill_fx", "destello_enfriamiento")
		var tw := create_tween()
		_destello.color.a = Config.f("skill_fx", "destello_alfa")
		tw.tween_property(_destello, "color:a", 0.0, max(0.12, dur))

## Sectores del mapa: se abren al llegar a los minutos de balance.json > progreso_mapa > sector_min
func _sectores() -> void:
	if not mapa.activo or mapa.n_sectores <= 1:
		return
	var mins: Array = Config.seccion("progreso_mapa")["sector_min"]
	var s := 0
	for i in mins.size():
		if run.tiempo >= float(mins[i]) * 60.0:
			s = i
	if s > mapa.sector:
		mapa.abrir_sector(s)
		Audio.sfx("mapa_pin")
		hud.mostrar_banner("¡Se abre un nuevo sector de %s!" % mapa.def.get("nombre", "la zona") if s < mapa.n_sectores - 1 else "¡Toda la zona está abierta!")

## Fuentes, Holoken contra objetos del mapa, granizo y autoguardado
func _mundo(delta: float) -> void:
	_sectores()
	if mapa.vista3d:
		# la cámara sigue a Trey también cuando sube a una meseta o un puente
		camara.position.y = lerpf(camara.position.y, -mapa.elevacion(tamer.global_position), clampf(delta * 6.0, 0.0, 1.0))
	_t_sin_sacudida -= delta
	_t_sin_destello -= delta
	if _sacudida > 0.0:
		_sacudida -= delta
		# oscilación suave que se apaga (no un salto al azar en cada fotograma)
		_sacudida_fase += delta * 38.0
		var a: float = _sacudida_f * clampf(_sacudida / maxf(_sacudida_total, 0.01), 0.0, 1.0)
		camara.offset = Vector2(sin(_sacudida_fase), cos(_sacudida_fase * 1.37)) * a
		if _sacudida <= 0.0:
			camara.offset = Vector2.ZERO
			_sacudida_f = 0.0
	_t_musica -= delta
	if _t_musica <= 0.0:
		_t_musica = 0.5
		_musica_partida()
	mapa.actualizar_fuentes(delta, tamer, companions)
	if holoken._estado != "" and not mapa.interactuables.is_empty():
		mapa.golpe_holoken(holoken._pos, 26.0, holoken._poder)
	EnemyScript.vel_global = float(clima.cfg(clima.actual).get("enemigos_vel", 1.0))
	var gd := float(clima.cfg(clima.actual).get("granizo_dano", 0.0))
	if gd > 0.0:
		_t_granizo -= delta
		if _t_granizo <= 0.0:
			_t_granizo = 1.0
			for e in spawner.activos.duplicate():
				if e.activo and e.clase == "normal":
					combat.golpear_directo(e, e.pv_max * gd * 10.0)
	_t_autoguardado -= delta
	if _t_autoguardado <= 0.0:
		_t_autoguardado = Config.f("guardado", "autoguardado_seg")
		Guardado.escribir(Guardado.ranura_activa, Guardado.capturar(self))

func guardar_y_salir() -> void:
	Audio.sfx("guardar")
	Guardado.escribir(Guardado.ranura_activa, Guardado.capturar(self))
	Meta.maximo("minutos_" + Data.mapa_id, int(run.tiempo / 60.0))
	Meta.guardar()

func _al_interactuar(tipo: String, pos: Vector2) -> void:
	var M := Config.seccion("mapa")
	match tipo:
		"fuente":
			Audio.sfx("sincronia")
			Meta.sumar("fuentes")
			hud.mostrar_banner("Fuente: tu equipo descansa y recupera PV")
			fx.onda(pos, Color(0.5, 0.9, 1.0, 0.6), float(M["fuente_radio"]))
		"cristal":
			Audio.sfx("cristal")
			fx.onda(pos, Color(0.7, 0.55, 0.35, 0.8), 40.0)
			var b: Array = M["cristal_botin"]
			for i in 1 + randi() % 2:
				loot.soltar("objeto", pos + Vector2(randf_range(-20, 20), randf_range(-8, 12)), 0, b[randi() % b.size()])
			hud.mostrar_banner("El poder de Roca rompió un cristal de anivita")
		"bomba":
			Audio.sfx("explosion")
			fx.onda(pos, Color(1, 0.45, 0.15, 0.85), float(M["bomba_radio"]))
			for e in spawner.consultar(pos, float(M["bomba_radio"])):
				if e.activo:
					combat.golpear_directo(e, e.pv_max * (float(M["bomba_dano"]) if e.clase == "normal" else 0.08))
			hud.mostrar_banner("¡El poder de Fuego hizo estallar una bomba frutal!")
		"ventilador":
			fx.onda(pos, Color(1, 1, 0.8, 0.6), float(M["ventilador_radio"]))
			for e in spawner.consultar(pos, float(M["ventilador_radio"])):
				if e.activo and not e.es_jefe():
					e.empuje = (e.global_position - pos).normalized() * float(M["ventilador_empuje"])
					e.aturdido = max(e.aturdido, 0.4)
		_:
			eventos.al_interactuar(tipo, pos)

func _al_cambiar_clima(c: String) -> void:
	if c != "clear":
		hud.mostrar_banner("Clima: %s" % clima.nombre())
	Meta.sumar("clima_" + c)
	companions.revisar_evoluciones()

## Aniespacio: Animon extra elegidos de la caja antes de empezar
func _extras_aniespacio() -> void:
	var c: Array = Guardado.caja()
	for i in Guardado.extras_elegidos:
		if int(i) < c.size() and not companions.lleno():
			var e: Dictionary = c[int(i)]
			if not Data.animon.has(e["id"]):
				continue
			companions.perdido_siguiente = bool(e.get("perdido", false))
			var m = companions.agregar(e["id"], min(int(e["nivel"]), Config.i("aniespacio", "nivel_extra")))
			if e.get("quirk", "") != "":
				m.quirk = e["quirk"]
	Guardado.extras_elegidos = []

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
	if not Historia.combate.is_empty():
		_progreso_historia(info)
	misiones.al_derrotar(info)
	lumen.al_derrotar(info)
	if info["clase"] == "jefe":
		activos.cargar_sincronia()  # 1.0: cada jefe derrotado recarga la Sincronía
	Meta.registrar_derrota(info["id"])
	var en = info.get("enemigo")
	if en != null:
		if en.arquetipo == "explosivo":
			habilidades.al_morir(en)
		if en.evanescente:
			Meta.sumar("evanescentes")
		if en.clase != "normal":
			Meta.sumar("jefe_%s_%s" % [info["id"], en.forma if en.forma != "" else "base"])
	match info["clase"]:
		"elite":
			stats["elites"] += 1
		"jefe":
			stats["jefes"] += 1
			for m in companions.equipo:
				if Data.animon[m.id].get("evoluciona") != null and not Data.animon[m.id].get("evoluciona", {}).is_empty():
					Meta.sumar("jefe_sin_evolucionar")
					break
	if info["clase"] != "normal":
		Meta.sumar("jefe_" + info["id"])
	loot.al_derrotar(info)
	objetos.al_derrotar(info)
	if info["clase"] == "jefe":
		hud.mostrar_banner("¡Derrotaste al jefe %s!" % Data.animon[info["id"]]["nombre"])
		if waves.es_jefe_final(info["enemigo"]) and not Contratos.activo("horda"):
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
			capture.procesar(especie, nv, valor > 0.5)
		"objeto":
			if especie != "":
				objetos.obtener(especie)
				fx.texto(tamer.global_position + Vector2(0, -64), Data.objetos[especie]["nombre"], Color(1, 0.9, 0.55), 0.9)
		"cofre":
			objetos.abrir_cofre(especie)
	if ui.abierto():
		loot.bloqueado = true

func _al_subir_nivel(_n: int) -> void:
	Audio.sfx("subir_nivel")
	companions.subir_todos(1)
	for m in companions.equipo:
		if m.nivel >= int(Meta.defs["nivel_maximo_logro"]):
			Meta.maximo("nivel_maximo", 1)
	ui.pedir_subida()
	loot.bloqueado = true

func _al_evolucionar(a: String, b: String) -> void:
	Meta.sumar("evoluciones")
	misiones.al_evolucionar()
	Audio.sfx("evolucion")
	Audio.grito(b)
	Meta.registrar_captura(b, false)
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
	Audio.musica("victoria" if victoria else "derrota", 0.6)
	Audio.ambiente("")
	Audio.clima("")
	Audio.bucle("")
	Meta.sumar("victorias" if victoria else "derrotas")
	var dz := Contratos.dz(Contratos.desafio)
	if dz.get("id", "") == "horda":
		Meta.maximo("horda_" + Data.mapa_id, int(run.tiempo / 60.0))
		Meta.maximo("horda_max", int(run.tiempo / 60.0))
	misiones.al_terminar(victoria)
	Meta.sumar("rematados_holoken", holoken.rematados)
	if victoria:
		var linea: String = Data.animon[Data.starter]["linea"]
		for m in companions.equipo:
			if Data.animon[m.id]["linea"] == linea:
				Meta.sumar("victoria_con_inicial")
				break
	var s := {"derrotados": run.derrotados, "elites": stats["elites"], "jefes": stats["jefes"], "capturas": run.capturas,
		"minutos": run.tiempo / 60.0, "victoria": victoria}
	var ganado := int(Meta.dinero_partida(s) * (1.0 + Config.f("progreso_mapa", "dinero_por_estrella") * waves.estrellas_extra()) * Contratos.pasiva("dinero") * Contratos.temporal("dinero") * float(dz.get("dinero_mult", 1.0)))
	var venta: int = objetos.valor_botin()
	ganado += venta
	Meta.sumar_dinero(ganado)
	# 1.0: afecto (BaseAffection): el equipo que ha peleado junto se lleva puntos
	var A := Config.seccion("afecto")
	var suben := []
	for m in companions.equipo:
		if Meta.sumar_afecto(m.id, int(run.tiempo / 60.0) * int(A["por_minuto"]) + (int(A["por_victoria"]) if victoria else 0)) > 0:
			suben.append("%s (afecto %d)" % [Data.animon[m.id]["nombre"], Meta.nivel_afecto(m.id)])
	if not suben.is_empty():
		hud.mostrar_banner("Sube el afecto: " + ", ".join(suben))
	Meta.maximo("minutos_" + Data.mapa_id, int(run.tiempo / 60.0))
	if victoria:
		Meta.sumar("victoria_" + Data.mapa_id)
		# nivel de dificultad siguiente del mapa
		var base_d := int(mapa.def.get("dificultad", 1)) if not mapa.def.is_empty() else 1
		var nivel_d := Data.estrellas if Data.estrellas > 0 else base_d
		if nivel_d < Config.i("progreso_mapa", "niveles_max"):
			Meta.maximo("estrellas_" + Data.mapa_id, nivel_d + 1)
	if Config.g("aniespacio", "guardar_al_terminar", true):
		Guardado.guardar_en_caja(companions.equipo)
	if Config.g("guardado", "borrar_al_terminar", true):
		Guardado.borrar(Guardado.ranura_activa)
	var nuevos := Meta.revisar()
	Meta.guardar()
	ui.resumen_meta = {"dinero": ganado, "venta": venta, "logros": nuevos, "misiones": _misiones_hechas, "desafio": dz, "desafio_ok": misiones.desafio_ok}
	ui.abrir_fin(victoria)

## Mejoras permanentes de la tienda
func _aplicar_tienda() -> void:
	tamer.pv_max *= Meta.bono("pv_trey")
	tamer.pv = tamer.pv_max
	tamer.velocidad *= Meta.bono("vel_trey")
	upgrades.mods["iman"] *= Meta.bono("iman")
	upgrades.mods["dano"] = Meta.bono("dano")
	xp_sys.mult_base = Meta.bono("xp")
	if Meta.extra("bolsa") > 0:
		objetos.obtener("pozione", Meta.extra("bolsa"))
	if Meta.extra("revitabaya") > 0:
		objetos.obtener("revitalbacca", Meta.extra("revitabaya"))
	_aplicar_contratos()

## 0.16: pasiva del personaje elegido y reglas del desafío
func _aplicar_contratos() -> void:
	tamer.pv_max *= Contratos.pasiva("pv")
	tamer.velocidad *= Contratos.pasiva("vel")
	upgrades.mods["iman"] *= Contratos.pasiva("iman")
	upgrades.mods["dano"] += Contratos.pasiva("dano", 0.0)
	upgrades.mods["holoken_dano"] += Contratos.pasiva("holoken_dano", 0.0)
	xp_sys.mult_base *= Contratos.pasiva("xp")
	var dz := Contratos.dz(Contratos.desafio)
	tamer.pv_max *= float(dz.get("pv_mult", 1.0))
	tamer.pv = tamer.pv_max
	if dz.get("id", "") == "horda":
		run.duracion = 1.0e9
	if dz.get("id", "") == "sin_objetos":
		objetos.inv.clear()
	objetos.bloqueado_desafio = dz.get("id", "") == "sin_objetos"

var _misiones_hechas: Array = []

func _al_mision(m: Dictionary, nuevos: Array) -> void:
	_misiones_hechas.append(m)
	Audio.sfx("logro")
	hud.mostrar_banner("¡Misión cumplida: %s! (+%d %s)" % [m["nombre"], int(m.get("dinero", 0)), Meta.defs["moneda"].to_lower()])
	for p in nuevos:
		hud.mostrar_banner("¡Nuevo personaje: %s!" % p["nombre"])

func _al_desafio(d: Dictionary, dinero: int) -> void:
	Audio.sfx("logro")
	hud.mostrar_banner("¡Desafío «%s» superado!%s" % [d["nombre"], (" (+%d)" % dinero) if dinero > 0 else ""])

func _revisar_logros() -> void:
	for l in Meta.revisar():
		Audio.sfx("logro")
		hud.mostrar_banner("¡Logro: %s! (+%d %s)" % [l["nombre"], Meta.recompensa(l), Meta.defs["moneda"].to_lower()])

func _al_usar_objeto(id: String, _obj) -> void:
	if Data.objetos[id]["categoria"] == "comida":
		Meta.sumar("recetas")

func _al_poder_holoken(tipo: int) -> void:
	Audio.sfx("poder_%d" % tipo, -3.0, 1.0, 250)
	if Meta.contador("poder_%d" % tipo) == 0:
		Meta.sumar("poder_%d" % tipo)
		var n := 0
		for t in range(1, 14):
			if Meta.contador("poder_%d" % t) > 0:
				n += 1
		Meta.maximo("poderes_holoken", n)
		hud.mostrar_banner("Holoken imbuido de poder de %s" % Holoken.NOMBRE_PODER[tipo])

func _al_capturar_bilia(id: String, nv: int, bilia: String) -> void:
	if Contratos.activo("monotipo") and not _comparte_tipo(id, Data.starter):
		hud.mostrar_banner("Monotipo: %s no comparte tipo con tu inicial" % Data.animon[id]["nombre"])
		return
	Meta.sumar("capturas_bilia")
	fx.captura(tamer.global_position + Vector2(0, -40), Data.TIPO_COLOR[int(Data.animon[id]["tipos"][1])])
	capture.procesar(id, nv, bilia == "perdido")

## Memopiedra (original): enseña una skill que no se aprende por nivel
func _al_memopiedra() -> void:
	var cands: Array = companions.equipo.duplicate()
	cands.shuffle()
	for m in cands:
		var s: Dictionary = companions.aprender_memo(m)
		if s.is_empty():
			continue
		hud.mostrar_banner("Memopiedra: %s puede usar %s" % [Data.animon[m.id]["nombre"], s["nombre"]])
		if Opciones.g("auto_skills"):
			m.refrescar_skills()
		else:
			ui.pedir_skill(m, s, "Memopiedra: %s aprende %s" % [Data.animon[m.id]["nombre"], s["nombre"]])
		return
	hud.mostrar_banner("La Memopiedra no tiene nada nuevo que enseñar")

## Regalo de despedida (rasgo original): cura a los aliados al quedar debilitado
func _al_caer(m) -> void:
	if Quirks.tiene(m, "PartingGift"):
		for o in companions.activos():
			o.curar(o.pv_max * Quirks.q("parting"))
		fx.onda(m.global_position, Color(0.5, 1, 0.6, 0.6), 60.0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not ui.abierto():
		ui.abrir_pausa()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if ui != null and not ui.abierto() and run != null and not run.terminada:
			ui.abrir_pausa()

## Monotipo: mismo tipo elemental que el inicial
func _comparte_tipo(a: String, b: String) -> bool:
	return int(Data.animon[a]["tipos"][1]) == int(Data.animon[b]["tipos"][1])

# ---------------------------------------------------------------- 0.15: combates de la historia
var _hist_musica := ""
var _hist_jefe = null
var _hist_cuenta := 0

func _iniciar_combate_historia() -> void:
	var c: Dictionary = Historia.combate
	run.duracion = 1.0e9
	waves.sin_jefes = true
	var esp: Array = c.get("especies", [])
	if not esp.is_empty():
		waves._pool_especies = esp.duplicate()
	_hist_musica = str(c.get("musica", ""))
	if str(c.get("tipo", "")) == "jefe":
		hud.mostrar_banner("Historia: ¡derrota a %s!" % c.get("nombre", "el jefe"))
	else:
		var nombres := []
		for e in esp:
			nombres.append(Data.animon[e]["nombre"])
		hud.mostrar_banner("Historia: derrota %d %s" % [int(c.get("cantidad", 20)), ", ".join(nombres) if not nombres.is_empty() else "Animon"])

func _progreso_historia(info: Dictionary) -> void:
	var c: Dictionary = Historia.combate
	var esp: Array = c.get("especies", [])
	if str(c.get("tipo", "")) == "jefe":
		_hist_cuenta += 1
		if _hist_jefe == null and _hist_cuenta >= 25:
			_aparecer_jefe_historia()
		return
	if esp.is_empty() or esp.has(info["id"]):
		_hist_cuenta += 1
		if _hist_cuenta >= int(c.get("cantidad", 20)):
			run.terminar(true)

func _aparecer_jefe_historia() -> void:
	var c: Dictionary = Historia.combate
	var j = spawner.crear(str(c["jefe"]), waves.nivel_enemigo() + int(c.get("nivel", 8)), waves.punto_aparicion(), "jefe")
	_hist_jefe = j
	waves.jefe_final = j
	waves.jefe_actual = j
	waves.jefe_aparecio.emit(j, true)
	var nom := str(c.get("nombre", ""))
	hud.mostrar_banner("¡%s aparece!%s" % [nom, (" (lo representa %s)" % Data.animon[c["jefe"]]["nombre"]) if bool(c.get("sustituto", false)) else ""])
