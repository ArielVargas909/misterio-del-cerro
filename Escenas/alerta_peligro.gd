extends ColorRect
## Efecto de pantalla que avisa de un peligro cercano: desenfoque + viñeta roja
## que palpita (como un latido) y, opcionalmente, un sonido de latido.
##
## Los enemigos (fantasmas y Ñaqpa) le informan de cuánto peligro representan
## con reportar(). Este nodo toma el peligro MÁS ALTO de todos y lo suaviza.
## Si un enemigo desaparece, su aviso caduca solo (no hay que limpiar nada).
##
## Colócalo en el CanvasLayer del mapa, ENCIMA de VisionNocturna en el árbol.

const RUTA_SHADER: String = "res://Escenas/fx/alerta_peligro.gdshader"

@export_group("Efecto visual")
@export var efecto_activo: bool = true
## Shader del efecto. Si lo dejas vacío se carga el de res://Escenas/fx/.
@export var shader: Shader = null
@export_range(0.0, 12.0, 0.1) var desenfoque_maximo: float = 4.0
@export_range(0.0, 1.0, 0.01) var fuerza_vineta: float = 0.7
@export_range(0.0, 1.0, 0.01) var oscurecimiento: float = 0.25
@export var color_alerta: Color = Color(0.6, 0.02, 0.02, 1.0)

@export_group("Latido")
## Latidos por segundo cuando el peligro apenas se nota.
@export_range(0.3, 4.0, 0.05) var latidos_minimos: float = 1.1
## Latidos por segundo cuando el peligro es máximo.
@export_range(0.5, 6.0, 0.05) var latidos_maximos: float = 3.0
## Qué tan rápido sube/baja el efecto (más alto = más brusco).
@export_range(0.5, 20.0, 0.1) var suavizado: float = 5.0
## Segundos que dura un aviso si el enemigo no lo renueva.
@export_range(0.05, 1.0, 0.01) var caducidad_aviso: float = 0.3

@export_group("Sonido de latido")
@export var sonido_latido: AudioStream = null
@export_range(-60.0, 6.0, 0.5) var volumen_minimo_db: float = -30.0
@export_range(-60.0, 6.0, 0.5) var volumen_maximo_db: float = -2.0
@export_range(0.0, 1.0, 0.01) var intensidad_minima_sonido: float = 0.1

var _amenazas: Dictionary = {}
var _actual: float = 0.0
var _fase: float = 0.0
var _material: ShaderMaterial = null
var _audio: AudioStreamPlayer = null
## Copia de la pantalla justo antes de este efecto. Sin ella, el shader ve la pantalla
## "antes" de la visión nocturna y la borra (Godot solo copia la pantalla una vez por capa).
var _copia_pantalla: BackBufferCopy = null


func _ready() -> void:
	add_to_group("alerta_peligro")
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

	_material = material as ShaderMaterial
	if _material == null:
		_material = ShaderMaterial.new()
		if shader != null:
			_material.shader = shader
		elif ResourceLoader.exists(RUTA_SHADER):
			_material.shader = load(RUTA_SHADER) as Shader
		material = _material

	_audio = AudioStreamPlayer.new()
	_audio.name = "Latido"
	add_child(_audio)

	call_deferred("_crear_copia_pantalla")


func _crear_copia_pantalla() -> void:
	var padre: Node = get_parent()
	if padre == null:
		return
	_copia_pantalla = BackBufferCopy.new()
	_copia_pantalla.name = "CopiaPantalla"
	_copia_pantalla.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_copia_pantalla.visible = visible
	padre.add_child(_copia_pantalla)
	# Justo antes de este nodo: así incluye lo que se dibujó antes (visión nocturna incluida)
	padre.move_child(_copia_pantalla, get_index())


## Un enemigo avisa de su nivel de peligro (0 a 1). Hay que renovarlo cada
## pocos decimas de segundo mientras el peligro siga existiendo.
func reportar(fuente_id: int, intensidad: float) -> void:
	_amenazas[fuente_id] = [clampf(intensidad, 0.0, 1.0), Time.get_ticks_msec()]


## Apaga de golpe todos los avisos (por si quieres limpiar el efecto).
func limpiar() -> void:
	_amenazas.clear()


func _process(delta: float) -> void:
	var ahora: int = Time.get_ticks_msec()
	var limite_ms: float = caducidad_aviso * 1000.0
	var objetivo: float = 0.0
	var caducados: Array = []

	for id in _amenazas.keys():
		var dato: Array = _amenazas[id]
		if float(ahora - int(dato[1])) > limite_ms:
			caducados.append(id)
		else:
			objetivo = maxf(objetivo, float(dato[0]))
	for id in caducados:
		_amenazas.erase(id)

	if not efecto_activo:
		objetivo = 0.0

	_actual = lerpf(_actual, objetivo, 1.0 - exp(-suavizado * delta))

	if _actual < 0.005 and objetivo <= 0.0:
		_actual = 0.0
		if visible:
			visible = false
			if _copia_pantalla:
				_copia_pantalla.visible = false
		_actualizar_sonido(0.0)
		return

	visible = true
	if _copia_pantalla:
		_copia_pantalla.visible = true
	var latidos: float = lerpf(latidos_minimos, latidos_maximos, _actual)
	_fase = fmod(_fase + TAU * latidos * delta, TAU * 1000.0)

	if _material:
		_material.set_shader_parameter("intensidad", _actual)
		_material.set_shader_parameter("fase", _fase)
		_material.set_shader_parameter("desenfoque_maximo", desenfoque_maximo)
		_material.set_shader_parameter("fuerza_vineta", fuerza_vineta)
		_material.set_shader_parameter("oscurecimiento", oscurecimiento)
		_material.set_shader_parameter("color_alerta", color_alerta)

	_actualizar_sonido(_actual)


func _actualizar_sonido(nivel: float) -> void:
	if _audio == null:
		return
	if sonido_latido != null and nivel > intensidad_minima_sonido:
		if _audio.stream != sonido_latido:
			_audio.stream = sonido_latido
		var t: float = clampf((nivel - intensidad_minima_sonido) / maxf(0.001, 1.0 - intensidad_minima_sonido), 0.0, 1.0)
		_audio.volume_db = lerpf(volumen_minimo_db, volumen_maximo_db, t)
		if not _audio.playing:
			_audio.play()
	elif _audio.playing:
		_audio.stop()
