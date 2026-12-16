extends Node
## Opciones del jugador (user://opciones.json): gráficos, sonido, controles y diseño del HUD.

signal cambiadas

const ARCHIVO := "user://opciones.json"
const DEFECTO := {
	"fps_max": 60,
	"numeros_dano": true,
	"mostrar_fps": false,
	"escena_evolucion": true,
	"fx_skills": "alta",
	"fx_camara": true,
	"vegetacion": "alta",
	"calidad_mapas": "normal",
	"clima_intensidad": 0.7,
	"sacudida_intensidad": 0.4,
	"vista3d": true,
	"objetos_auto": true,
	"auto_skills": true,
	"cambio_inteligente": false,
	"vol_general": 1.0,
	"vol_musica": 0.8,
	"vol_ambiente": 0.7,
	"vol_efectos": 0.8,
	"vol_gritos": 0.8,
	"joy_modo": "flotante",  # flotante | fijo
	"joy_lado": "izquierda",  # izquierda | derecha (zona del joystick flotante)
	"joy_tam": 1.0,
	"perfil_forzado": "",     # "" = automático (táctil/pc), o "tactil" / "pc"
	"hud": {"tactil": {}, "pc": {}},
	"disenos": [{}, {}, {}],
	"menu": {"tactil": {}, "pc": {}},   # 1.1: diseño del menú de inicio (editor de menú)
	"disenos_menu": [{}, {}, {}],
	"dev": false,
	"anivis_auto": true,   # 1.1: Nada lanza el Anivis solo
}

var datos := {}

func _ready() -> void:
	cargar()
	# 0.18: arrastre táctil en todos los menús con scroll
	var a = load("res://scripts/ui/arrastre.gd").new()
	a.name = "Arrastre"
	add_child(a)
	# 0.20: soporte de mando
	var m = load("res://scripts/core/mando.gd").new()
	m.name = "Mando"
	add_child(m)

func cargar() -> void:
	datos = DEFECTO.duplicate(true)
	if FileAccess.file_exists(ARCHIVO):
		var f := FileAccess.open(ARCHIVO, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in d:
				datos[k] = d[k]
	if not datos["hud"].has("tactil"):
		datos["hud"]["tactil"] = {}
	if not datos["hud"].has("pc"):
		datos["hud"]["pc"] = {}
	if not (datos["menu"] is Dictionary):
		datos["menu"] = {}
	for pf in ["tactil", "pc"]:
		if not datos["menu"].has(pf):
			datos["menu"][pf] = {}
	aplicar()

func guardar(emitir := true) -> void:
	var f := FileAccess.open(ARCHIVO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(datos, " "))
	aplicar()
	if emitir:
		cambiadas.emit()

func g(k: String):
	return datos.get(k, DEFECTO.get(k))

func poner(k: String, v) -> void:
	datos[k] = v
	guardar()

func aplicar() -> void:
	Engine.max_fps = int(datos["fps_max"])

func restablecer() -> void:
	datos = DEFECTO.duplicate(true)
	guardar()

func perfil() -> String:
	var forz: String = datos.get("perfil_forzado", "")
	if forz != "":
		return forz
	return "tactil" if DisplayServer.is_touchscreen_available() else "pc"

func hud_perfil(p := "") -> Dictionary:
	if p == "":
		p = perfil()
	return datos["hud"][p]
