extends RefCounted
## Configuración global del juego (no necesita autoload).
## Uso desde cualquier script:
##     const Config = preload("res://Escenas/config_juego.gd")
##     Config.dificultad  /  Config.mult_velocidad_enemigos  /  etc.
##
## Las opciones del jugador (dificultad, volumen, sensibilidad, pantalla completa)
## se guardan solas en user://config_juego.cfg.
## Los multiplicadores "mult_*" los fija GestorDificultad al empezar el mapa.

const RUTA_CONFIG: String = "user://config_juego.cfg"

const NOMBRES_DIFICULTAD: Array[String] = ["Fácil", "Normal", "Difícil", "Pesadilla"]
const DESCRIPCIONES_DIFICULTAD: Array[String] = [
	"Almas más lentas y despistadas, más tiempo para reaccionar y menos daño al alma.",
	"La experiencia pensada originalmente.",
	"Almas más rápidas y atentas, menos tiempo para reaccionar y más apariciones.",
	"Casi sin margen de error. Para quien ya conoce el cerro de memoria.",
]

# --- Opciones del jugador (se guardan) ---
static var dificultad: int = 1
static var volumen_general: float = 0.8
static var sensibilidad_mouse: float = 1.0
static var pantalla_completa: bool = false

# --- Multiplicadores activos (los fija GestorDificultad) ---
static var mult_velocidad_enemigos: float = 1.0
static var mult_reaccion: float = 1.0
static var mult_deteccion: float = 1.0
static var mult_dano_alma: float = 1.0
static var mult_costo_energia: float = 1.0
## Multiplica cuánto dura el alma del perro (más alto = más tiempo).
static var mult_duracion_alma: float = 1.0

static var _cargado: bool = false


static func cargar() -> void:
	if _cargado:
		return
	_cargado = true
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(RUTA_CONFIG) == OK:
		dificultad = clampi(int(cfg.get_value("juego", "dificultad", 1)), 0, NOMBRES_DIFICULTAD.size() - 1)
		volumen_general = clampf(float(cfg.get_value("juego", "volumen_general", 0.8)), 0.0, 1.0)
		sensibilidad_mouse = clampf(float(cfg.get_value("juego", "sensibilidad_mouse", 1.0)), 0.1, 4.0)
		pantalla_completa = bool(cfg.get_value("juego", "pantalla_completa", false))
	aplicar_audio()
	if pantalla_completa:
		aplicar_pantalla()


static func guardar() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("juego", "dificultad", dificultad)
	cfg.set_value("juego", "volumen_general", volumen_general)
	cfg.set_value("juego", "sensibilidad_mouse", sensibilidad_mouse)
	cfg.set_value("juego", "pantalla_completa", pantalla_completa)
	cfg.save(RUTA_CONFIG)


static func aplicar_audio() -> void:
	var bus: int = AudioServer.get_bus_index("Master")
	if bus < 0:
		bus = 0
	AudioServer.set_bus_mute(bus, volumen_general <= 0.001)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volumen_general, 0.0001)))


static func aplicar_pantalla() -> void:
	if pantalla_completa:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


static func nombre_dificultad() -> String:
	return NOMBRES_DIFICULTAD[clampi(dificultad, 0, NOMBRES_DIFICULTAD.size() - 1)]
