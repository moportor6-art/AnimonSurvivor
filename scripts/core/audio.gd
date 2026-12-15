extends Node
## Audio original de LumenTale (0.12). Sale de los bancos Wwise del juego (`BGM`, `SFX`, `ANIMON_CRY`,
## `ANIMON_MOVES`, `MASTER`) generados con wwiser y renderizados con vgmstream (capas, aleatorios y bucles
## tal cual el proyecto Wwise). Todo el mapeo está en data/audio.json.
## Buses: Musica, Ambiente, Efectos, Gritos (volumen en Opciones › Sonido).

const BUSES := ["Musica", "Ambiente", "Efectos", "Gritos"]
const VOL := {"Musica": "vol_musica", "Ambiente": "vol_ambiente", "Efectos": "vol_efectos", "Gritos": "vol_gritos"}
const FUNDIDO := 1.2

var datos := {}
var _mus: Array = []        # dos reproductores para fundidos cruzados
var _mus_activo := 0
var musica_actual := ""
var _amb: AudioStreamPlayer
var _clima: AudioStreamPlayer
var _loop: AudioStreamPlayer  # bucles cortos (holotabla, fuente)
var _pool: Array = []
var _pool_i := 0
var _ultimo := {}           # id -> ms del último disparo
var _streams := {}
var _tweens := {}
var silencio := false       # pruebas sin audio

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if FileAccess.file_exists("res://data/audio.json"):
		datos = JSON.parse_string(FileAccess.get_file_as_string("res://data/audio.json"))
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Musica"
		add_child(p)
		_mus.append(p)
	_amb = _nuevo("Ambiente")
	_clima = _nuevo("Ambiente")
	_loop = _nuevo("Efectos")
	for i in 20:
		_pool.append(_nuevo("Efectos"))
	aplicar_volumenes()
	if Opciones.has_signal("cambiadas"):
		Opciones.cambiadas.connect(aplicar_volumenes)

func _nuevo(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

func aplicar_volumenes() -> void:
	var g := float(Opciones.g("vol_general")) if Opciones.datos.has("vol_general") else 1.0
	AudioServer.set_bus_volume_db(0, linear_to_db(max(0.0001, g)))
	for b in BUSES:
		var v := float(Opciones.g(VOL[b])) if Opciones.datos.has(VOL[b]) else 0.8
		var i := AudioServer.get_bus_index(b)
		AudioServer.set_bus_volume_db(i, linear_to_db(max(0.0001, v)))
		AudioServer.set_bus_mute(i, v <= 0.001)

func _stream(ruta: String, loop: bool, loop_inicio := 0.0) -> AudioStream:
	var k := ruta + ("#L" if loop else "")
	if _streams.has(k):
		return _streams[k]
	if not ResourceLoader.exists(ruta):
		return null
	var s = load(ruta)
	if s is AudioStreamOggVorbis:
		s = s.duplicate() if loop != s.loop else s
		s.loop = loop
		s.loop_offset = loop_inicio
	_streams[k] = s
	return s

# ---------------------------------------------------------------- música
func musica(id: String, fundido := FUNDIDO) -> void:
	if id == musica_actual or silencio:
		return
	var d: Dictionary = datos.get("musica", {}).get(id, {})
	if d.is_empty():
		return
	musica_actual = id
	var viejo: AudioStreamPlayer = _mus[_mus_activo]
	_mus_activo = 1 - _mus_activo
	var nuevo: AudioStreamPlayer = _mus[_mus_activo]
	var bucle: bool = not (id in ["victoria", "derrota"])
	nuevo.stream = _stream(d["archivo"], bucle, float(d.get("loop_inicio", 0.0)))
	var gan := float(d.get("ganancia_db", 0.0))
	nuevo.volume_db = -40.0
	nuevo.play()
	_fundir(nuevo, gan, fundido)
	_fundir(viejo, -40.0, fundido, true)

func parar_musica(fundido := FUNDIDO) -> void:
	musica_actual = ""
	for p in _mus:
		_fundir(p, -40.0, fundido, true)

func _fundir(p: AudioStreamPlayer, db: float, t: float, parar := false) -> void:
	if _tweens.has(p) and _tweens[p].is_valid():
		_tweens[p].kill()
	if not p.playing:
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", db, max(0.01, t))
	if parar:
		tw.tween_callback(p.stop)
	_tweens[p] = tw

## Capa de ambiente (pájaros, viento, olas…) y capa de clima (lluvia, tormenta, nieve…)
func ambiente(id: String) -> void:
	_capa(_amb, id)

func clima(id: String) -> void:
	_capa(_clima, "clima_" + id if id != "" and id != "clear" else "")

func _capa(p: AudioStreamPlayer, id: String) -> void:
	if silencio:
		return
	var d: Dictionary = datos.get("ambiente", {}).get(id, {})
	if d.is_empty():
		_fundir(p, -40.0, FUNDIDO, true)
		p.set_meta("id", "")
		return
	if p.get_meta("id", "") == id and p.playing:
		return
	p.set_meta("id", id)
	p.stream = _stream(d["archivo"], true)
	p.volume_db = -40.0
	p.play()
	_fundir(p, float(d.get("ganancia_db", 0.0)), FUNDIDO)

## Bucle corto (Holotabla en marcha). id vacío lo apaga.
func bucle(id: String) -> void:
	_capa(_loop, id)

# ---------------------------------------------------------------- efectos
## Evento del juego (data/audio.json > eventos) o nombre directo de un sonido sfx
func sfx(evento: String, vol_db := 0.0, tono := 1.0, intervalo_ms := 60) -> void:
	var id: String = datos.get("eventos", {}).get(evento, evento)
	var ruta: String = datos.get("sfx", {}).get(id, "")
	if ruta != "":
		_disparar("sfx:" + id, ruta, vol_db, tono, intervalo_ms, "Efectos")

func grito(especie: String, vol_db := 0.0) -> void:
	var ruta: String = datos.get("gritos", {}).get(especie, "")
	if ruta != "":
		_disparar("grito:" + especie, ruta, vol_db, randf_range(0.97, 1.03), 400, "Gritos")

## Sonido original de la skill (por el guid de SkillData)
func skill(guid: String, vol_db := -4.0) -> void:
	var ruta: String = datos.get("skills", {}).get(guid, "")
	if ruta != "":
		_disparar("skill:" + guid, ruta, vol_db, randf_range(0.96, 1.04), 140, "Efectos")

func _disparar(k: String, ruta: String, vol_db: float, tono: float, intervalo_ms: int, bus: String) -> void:
	if silencio:
		return
	var ahora := Time.get_ticks_msec()
	if ahora - int(_ultimo.get(k, -100000)) < intervalo_ms:
		return
	_ultimo[k] = ahora
	var s := _stream(ruta, false)
	if s == null:
		return
	# busca un reproductor libre; si no hay, reutiliza el más antiguo
	var p: AudioStreamPlayer = null
	for i in _pool.size():
		var q: AudioStreamPlayer = _pool[(_pool_i + i) % _pool.size()]
		if not q.playing:
			p = q
			_pool_i = (_pool_i + i + 1) % _pool.size()
			break
	if p == null:
		p = _pool[_pool_i]
		_pool_i = (_pool_i + 1) % _pool.size()
	p.bus = bus
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = tono
	p.play()

func tiene(seccion: String, id: String) -> bool:
	return datos.get(seccion, {}).has(id)
