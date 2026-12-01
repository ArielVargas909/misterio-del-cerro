extends CharacterBody3D
const Config = preload("res://Escenas/config_juego.gd")

@onready var audio_acciones: AudioStreamPlayer3D = get_node_or_null("AudioAcciones")
@export var sonido_ladrido: AudioStream = null
@export var sonido_aullido: AudioStream = null

# =====================================================================
#  MOVIMIENTO
# =====================================================================
@export_group("Movimiento")
@export var speed: float = 4.0
@export var speed_correr: float = 7.0
@export var speed_sigilo: float = 2.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.003

var yaw: float = 0.0
var pitch: float = 0.0
var bloqueado_por_audio: bool = false

# ✅ Variable que leen los fantasmas para saber si estás en sigilo
var esta_en_sigilo: bool = false

@onready var camera: Camera3D = $Camera3D
var altura_camara_normal: float = 1.2
var altura_camara_sigilo: float = 0.7

# =====================================================================
#  ENERGÍA (ladrido / aullido)
# =====================================================================
@export_group("Energía (Ladrido / Aullido)")
@export var energia_maxima: float = 100.0
var energia_actual: float = 100.0
@export var regen_energia_por_segundo: float = 15.0

@export var coste_aullido_derecho: float = 50.0
@export var coste_ladrido_izquierdo: float = 33.3

# =====================================================================
#  ESTAMINA (correr)
# =====================================================================
@export_group("Estamina (Correr)")
@export var estamina_maxima: float = 100.0
var estamina_actual: float = 100.0
@export var consumo_estamina_correr: float = 25.0
@export var regen_estamina_por_segundo: float = 12.0
@export var umbral_recuperacion_estamina: float = 20.0
var puede_correr: bool = true

# =====================================================================
#  ALMA
# =====================================================================
@export_group("Alma")
@export var alma_maxima: float = 100.0
var alma_actual: float = 100.0
@export var dano_alma_por_fantasma: float = 10.0
@export var dano_alma_por_naqpa: float = 20.0

# =====================================================================
#  ALMA QUE SE DESVANECE (tiempo limitado dentro del perro)
# =====================================================================
@export_group("Alma: tiempo limitado")
## El alma se apaga con el tiempo. Si llega a cero, pierdes.
@export var alma_se_desvanece: bool = true
## Horas "de historia" que dura el alma en el perro (solo para mostrar en pantalla).
@export var horas_alma: float = 6.0
## Minutos REALES que equivalen a esas horas. La dificultad lo multiplica.
@export var minutos_reales_alma: float = 10.0
## Texto de la etiqueta de horas. Debe llevar %d.
@export var formato_horas_restantes: String = "Ajayu: quedan %d h"
## Cuando el alma baja de cada valor (fracción 0 a 1) sale el aviso del mismo número.
@export var umbrales_aviso_alma: Array[float] = [0.65, 0.35, 0.15]
@export_multiline var textos_aviso_alma: Array[String] = [
	"*(Algo se afloja dentro de ti... tu cuerpo empieza a responder tarde.)*",
	"*(Tu ajayu se desvanece. Las patas ya no te obedecen del todo...)*",
	"*(Casi no sientes tu cuerpo. Si no llegas a tiempo, te perderás.)*",
]

@export_group("Alma: pérdida de control")
## Cuanto más se apaga el alma, menos te obedece el perro.
@export var perdida_control_activa: bool = true
## Fracción de alma restante por debajo de la cual empieza la pérdida de control (0.65 = al perder el 35%).
@export_range(0.0, 1.0, 0.01) var umbral_inicio_perdida: float = 0.65
## Multiplica la intensidad de todos los efectos (0 = ninguno).
@export_range(0.0, 2.0, 0.05) var intensidad_perdida_global: float = 1.0
## Velocidad que te queda cuando el alma casi se acaba (0.7 = 70%).
@export_range(0.2, 1.0, 0.01) var velocidad_minima_factor: float = 0.7
## Qué tan rápido responde el cuerpo al final (más bajo = más "pesado" y con inercia).
@export_range(0.5, 20.0, 0.1) var respuesta_minima_movimiento: float = 3.0
## El perro se desvía solo hacia los lados (grados máximos).
@export_range(0.0, 60.0, 0.5) var deriva_maxima_grados: float = 22.0
## Probabilidad por segundo de tropezar (al final). Al tropezar te frenas un momento.
@export_range(0.0, 1.0, 0.01) var tropiezos_por_segundo_max: float = 0.1
@export var tropiezo_duracion_min: float = 0.45
@export var tropiezo_duracion_max: float = 0.9
@export var tropiezo_enfriamiento: float = 6.0
## Probabilidad (al final) de que el ladrido o el aullido no salgan.
@export_range(0.0, 1.0, 0.01) var fallo_voz_max: float = 0.35
## Sensibilidad del ratón que te queda al final (0.75 = 75%).
@export_range(0.2, 1.0, 0.01) var sensibilidad_minima_factor: float = 0.75
## Balanceo de la cámara (grados) cuando el alma está casi apagada.
@export_range(0.0, 15.0, 0.1) var balanceo_camara_grados: float = 3.5
## Qué tan cerrada se ve la viñeta oscura al final (0 = sin viñeta).
@export_range(0.0, 1.0, 0.01) var vineta_alma_maxima: float = 0.8
@export_range(0.0, 1.0, 0.01) var parpadeo_vision_alma: float = 0.6
@export_multiline var texto_tropiezo: String = "*(Tus patas flaquean y tropiezas...)*"
@export_multiline var texto_voz_fallida: String = "*(La voz se te apaga en la garganta...)*"

@export_group("Caídas")
## Una caída muy alta mata; una media quita alma y te ralentiza.
@export var caidas_peligrosas: bool = true
## Altura (m) desde la que una caída ya hace daño al alma.
@export var altura_caida_dano: float = 6.0
## Altura (m) a partir de la cual la caída es mortal.
@export var altura_caida_mortal: float = 14.0
## Daño al alma en la altura mínima y en la máxima antes de ser mortal (se interpola).
@export var dano_alma_caida_minimo: float = 10.0
@export var dano_alma_caida_maximo: float = 60.0
## Segundos tras aparecer como perro en que las caídas no cuentan.
@export var inmunidad_caida_al_inicio: float = 2.5
@export_multiline var texto_caida_dano: String = "*(El golpe te sacude el ajayu...)*"

const RUTA_SHADER_ALMA: String = "res://Escenas/fx/alma_desvaneciente.gdshader"

var alma_corriendo: bool = false
var _alma_a_salvo: bool = false
var _muerto: bool = false
var _umbrales_mostrados: Array[int] = []
var _tiempo_alma: float = 0.0
var _t_tropiezo: float = 0.0
var _t_enfriamiento_tropiezo: float = 0.0
var _jolt_roll: float = 0.0
var _roll_aplicado: bool = false
var _capa_alma: CanvasLayer = null
var _material_alma: ShaderMaterial = null
var _etiqueta_horas: Label = null
var _pos_anterior: Vector3 = Vector3.ZERO
var _y_max_aire: float = 0.0
var _en_aire: bool = false
var _primer_frame_fisica: bool = true
var _t_inmunidad_caida: float = 0.0

# =====================================================================
#  LADRIDO / AULLIDO (espantan fantasmas y al Ñaqpa)
# =====================================================================
@export_group("Ladrido contra el Ñaqpa")
## Segundos máximos entre dos ladridos para que cuenten como "seguidos".
@export var ventana_segundo_ladrido: float = 2.0
## Cuántos ladridos seguidos hacen huir al Ñaqpa (el aullido lo ahuyenta de una vez).
@export var ladridos_para_ahuyentar_naqpa: int = 2
@export var radio_ladrido: float = 12.0
@export var radio_aullido: float = 18.0
## Segundos mínimos entre un ladrido y el siguiente.
@export var enfriamiento_ladrido: float = 0.5

@export_group("Tiempos de ladrido y aullido")
## Segundos hasta que el ladrido surte efecto (no depende de lo largo que sea el audio).
@export var retraso_efecto_ladrido: float = 0.15
@export var retraso_efecto_aullido: float = 0.5
## Segundos que el perro se queda quieto al ladrar / aullar (0 = no se frena).
@export var duracion_bloqueo_ladrido: float = 0.3
@export var duracion_bloqueo_aullido: float = 1.0
## Corta el audio a estos segundos (0 = que suene completo). Útil si el archivo es largo.
@export var recorte_audio_ladrido: float = 0.0
@export var recorte_audio_aullido: float = 0.0

@export_group("Textos de ladrido y aullido")
@export_multiline var texto_aullido: String = "*(El perro emite un aullido desgarrador que ahuyenta a la sombra por completo...)*"
@export_multiline var texto_ladrido_simple: String = "*(El perro ladra con insistencia hacia la oscuridad...)*"
@export_multiline var texto_ladrido_ahuyenta_fantasma: String = "*(Tu ladrido hace retroceder a la sombra...)*"
@export_multiline var texto_ladrido_ahuyenta_naqpa: String = "*(Tus ladridos continuos logran disuadir a la presencia oscura...)*"
@export_multiline var texto_sin_energia: String = "*(Estás agotado... no te alcanza el aire para ladrar.)*"
@export var duracion_texto_accion: float = 2.0

var _marcas_ladridos: Array[float] = []
var _proximo_ladrido_permitido: float = 0.0
var _id_audio_accion: int = 0
var _id_bloqueo: int = 0
var _id_subtitulo: int = 0

# =====================================================================
#  CHECKPOINT
# =====================================================================
var posicion_segura: Vector3
var tiempo_desde_checkpoint: float = 0.0

# =====================================================================
#  INVENTARIO
# =====================================================================
var inventario_perro: String = ""
var objeto_en_hocico_nodo: Node3D = null

@export_group("Objeto en el hocico")
## Muestra el objeto que llevas delante del hocico.
@export var mostrar_objeto_en_hocico: bool = true
## Posición del objeto respecto al nodo HocicoItem (ajústala para que se vea bien).
@export var posicion_objeto_hocico: Vector3 = Vector3(0.0, -0.38, -0.55)
@export var escala_objeto_hocico: float = 0.7
@export_multiline var texto_recoger: String = "*(Tomas la %s con el hocico.)*"
@export_multiline var texto_hocico_ocupado: String = "*(Ya llevas algo en el hocico. Suéltalo con Q.)*"

## Los fantasmas leen esto para saber si vas corriendo (haces más ruido).
var esta_corriendo: bool = false
## Mientras el Yatiri habla, el perro se queda quieto (pero puede mirar).
var dialogo_activo: bool = false
@onready var hocico_item: Node3D = get_node_or_null("Camera3D/HocicoItem")
@onready var raycast_recoger_perro: RayCast3D = get_node_or_null("Camera3D/RayCastRecoger")

# =====================================================================
#  RALENTIZACIÓN
# =====================================================================
var ralentizado: bool = false
var tiempo_ralentizacion: float = 0.0

# =====================================================================
#  AUDIO AMBIENTAL
# =====================================================================
@export_group("Audio Ambiental")
@export var sonidos_ambiente_perro: Array[AudioStream] = []
@onready var audio_player_perro: AudioStreamPlayer3D = get_node_or_null("AudioStreamPlayer3D")
var reproduciendo_audio_perro: bool = false
var _tiempo_espera_audio_perro: float = 0.0
@export var audio_inactivo_min: float = 4.0
@export var audio_inactivo_max: float = 8.0

# =====================================================================
#  REFERENCIAS A LA UI (resueltas de forma absoluta)
# =====================================================================
var barra_energia_nodo: Control = null
var barra_estamina_nodo: Control = null
var barra_alma_nodo: Control = null
var etiqueta_subtitulos_nodo: Label = null

# =====================================================================
#  READY
# =====================================================================
func _ready() -> void:
	add_to_group("perro")
	energia_actual = energia_maxima
	estamina_actual = estamina_maxima
	alma_actual = alma_maxima
	posicion_segura = global_position
	set_process(false)
	set_physics_process(false)
	_tiempo_espera_audio_perro = randf_range(audio_inactivo_min, audio_inactivo_max)
	
	yaw = rotation.y
	if camera:
		pitch = camera.rotation.x
		altura_camara_normal = camera.position.y
	
	if audio_player_perro:
		audio_player_perro.top_level = true
		if not audio_player_perro.finished.is_connected(_on_audio_perro_terminado):
			audio_player_perro.finished.connect(_on_audio_perro_terminado)
	
	# ✅ RayCast: detecta mundo (1) + áreas recogibles (4)
	if raycast_recoger_perro:
		raycast_recoger_perro.collision_mask = 1 | 4
		raycast_recoger_perro.collide_with_areas = true
		raycast_recoger_perro.collide_with_bodies = true
	
	# ✅ El perro NO colisiona con recogibles
	collision_layer = 2
	collision_mask = 1 | 2
	
	# Esperamos un frame para que current_scene esté listo
	await get_tree().process_frame
	_resolver_nodos_ui()

# =====================================================================
#  RESOLUCIÓN ROBUSTA DE UI
# =====================================================================
func _resolver_nodos_ui() -> void:
	var escena = get_tree().current_scene
	if not escena:
		printerr("[Perro] current_scene es null, no puedo resolver la UI.")
		return
	
	print("[Perro] Buscando UI en: ", escena.name)
	
	# Rutas absolutas desde la raíz del nivel
	barra_energia_nodo = escena.get_node_or_null("CanvasLayer/EnergiaPerro")
	barra_estamina_nodo = escena.get_node_or_null("CanvasLayer/BarraEstamina")
	barra_alma_nodo = escena.get_node_or_null("CanvasLayer/BarraAlma")
	etiqueta_subtitulos_nodo = escena.get_node_or_null("CanvasLayer/Label")
	
	# Respaldo por nombre (recursivo)
	if not barra_energia_nodo:
		barra_energia_nodo = escena.find_child("EnergiaPerro", true, false)
	if not barra_estamina_nodo:
		barra_estamina_nodo = escena.find_child("BarraEstamina", true, false)
	if not barra_alma_nodo:
		barra_alma_nodo = escena.find_child("BarraAlma", true, false)
	if not etiqueta_subtitulos_nodo:
		etiqueta_subtitulos_nodo = escena.find_child("Label", true, false)
	
	print("[Perro] UI resuelta -> Energia: ", barra_energia_nodo, 
		" | Estamina: ", barra_estamina_nodo,
		" | Alma: ", barra_alma_nodo,
		" | Label: ", etiqueta_subtitulos_nodo)

# =====================================================================
#  ACTIVAR / DESACTIVAR
# =====================================================================
func activar() -> void:
	velocity = Vector3.ZERO
	set_process(true)
	set_physics_process(true)
	if camera:
		camera.current = true
		_asignar_camara_al_terreno()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	energia_actual = energia_maxima
	estamina_actual = estamina_maxima
	puede_correr = true
	posicion_segura = global_position
	
	# ✅ Recordar no colisionar con recogibles
	collision_layer = 2
	collision_mask = 1 | 2
	
	_resolver_nodos_ui()
	_actualizar_vision_nocturna(true)
	
	alma_actual = alma_maxima
	_muerto = false
	_alma_a_salvo = false
	alma_corriendo = alma_se_desvanece
	_umbrales_mostrados.clear()
	_t_tropiezo = 0.0
	_t_enfriamiento_tropiezo = 0.0
	_primer_frame_fisica = true
	_t_inmunidad_caida = inmunidad_caida_al_inicio
	_crear_overlay_alma()
	_actualizar_barra_alma()
	_actualizar_barra_energia()
	_actualizar_barra_estamina()
	
	var nivel = get_tree().current_scene
	if nivel and nivel.has_method("set_alma_visible"):
		nivel.call("set_alma_visible", true)
	if nivel and nivel.has_method("set_energia_perro_visible"):
		nivel.call("set_energia_perro_visible", true)
	
	if barra_energia_nodo: barra_energia_nodo.visible = true
	if barra_alma_nodo: barra_alma_nodo.visible = true
	if barra_estamina_nodo: barra_estamina_nodo.visible = true

func _asignar_camara_al_terreno() -> void:
	var terreno = get_tree().current_scene.get_node_or_null("Terrain3D")
	if terreno and terreno.has_method("set_camera") and camera:
		terreno.set_camera(camera)

func desactivar() -> void:
	set_process(false)
	set_physics_process(false)
	_actualizar_vision_nocturna(false)
	var nivel = get_tree().current_scene
	if nivel and nivel.has_method("set_energia_perro_visible"):
		nivel.call("set_energia_perro_visible", false)

func _actualizar_vision_nocturna(encendida: bool) -> void:
	var overlay = get_tree().current_scene.find_child("VisionNocturna", true, false)
	if overlay:
		overlay.visible = encendida

# =====================================================================
#  INPUT
# =====================================================================
func _input(event):
	if not processing_input():
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var factor_alma: float = lerpf(1.0, sensibilidad_minima_factor, _intensidad_perdida())
		yaw -= event.relative.x * mouse_sensitivity * Config.sensibilidad_mouse * factor_alma
		pitch -= event.relative.y * mouse_sensitivity * Config.sensibilidad_mouse * factor_alma
		pitch = clamp(pitch, deg_to_rad(-60), deg_to_rad(60))
		
		rotation.y = yaw
		if camera:
			camera.rotation.x = pitch
			camera.rotation.y = 0.0
			camera.rotation.z = 0.0

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_intentar_aullido_derecho()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_intentar_ladrido_izquierdo()

	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_R:
			global_position = posicion_segura
			velocity = Vector3.ZERO
		elif event.keycode == KEY_E:
			_intentar_recoger_objeto_perro()
		elif event.keycode == KEY_Q:
			_soltar_objeto_perro()

# =====================================================================
#  AULLIDO
# =====================================================================
func _intentar_aullido_derecho() -> void:
	if dialogo_activo or bloqueado_por_audio:
		return
	if energia_actual < _coste_aullido():
		_mostrar_subtitulo(texto_sin_energia, duracion_texto_accion)
		return

	if _falla_la_voz():
		return
	energia_actual -= _coste_aullido()
	_reproducir_accion(sonido_aullido, recorte_audio_aullido)
	_bloquear_movimiento(duracion_bloqueo_aullido)

	await get_tree().create_timer(retraso_efecto_aullido).timeout

	# El aullido ahuyenta de una vez a los fantasmas y al Ñaqpa cercanos
	for fantasma in get_tree().get_nodes_in_group("fantasmas"):
		if is_instance_valid(fantasma) and fantasma.global_position.distance_to(global_position) <= radio_aullido and fantasma.has_method("espantar"):
			fantasma.espantar()

	for naqpa in get_tree().get_nodes_in_group("naqpa"):
		if is_instance_valid(naqpa) and naqpa.global_position.distance_to(global_position) <= radio_aullido and naqpa.has_method("espantar"):
			naqpa.espantar()

	_marcas_ladridos.clear()
	_mostrar_subtitulo(texto_aullido, 2.5)

# =====================================================================
#  LADRIDO
#  1 ladrido  -> ahuyenta a los fantasmas cercanos
#  2 ladridos seguidos (ventana_segundo_ladrido) -> además ahuyenta al Ñaqpa
# =====================================================================
func _intentar_ladrido_izquierdo() -> void:
	if dialogo_activo or bloqueado_por_audio:
		return
	var ahora: float = Time.get_ticks_msec() / 1000.0
	if ahora < _proximo_ladrido_permitido:
		return
	if energia_actual < _coste_ladrido():
		_mostrar_subtitulo(texto_sin_energia, duracion_texto_accion)
		return

	if _falla_la_voz():
		_proximo_ladrido_permitido = ahora + 1.0
		return
	energia_actual -= _coste_ladrido()
	_proximo_ladrido_permitido = ahora + enfriamiento_ladrido
	_reproducir_accion(sonido_ladrido, recorte_audio_ladrido)
	_bloquear_movimiento(duracion_bloqueo_ladrido)

	# Registramos el ladrido (aunque no haya nadie cerca) para contar los "seguidos"
	_marcas_ladridos.append(ahora)
	while _marcas_ladridos.size() > 0 and ahora - _marcas_ladridos[0] > ventana_segundo_ladrido:
		_marcas_ladridos.remove_at(0)
	var ladridos_seguidos: int = _marcas_ladridos.size()

	await get_tree().create_timer(retraso_efecto_ladrido).timeout

	var espanto_fantasma: bool = false
	for fantasma in get_tree().get_nodes_in_group("fantasmas"):
		if is_instance_valid(fantasma) and fantasma.global_position.distance_to(global_position) <= radio_ladrido and fantasma.has_method("espantar"):
			fantasma.espantar()
			espanto_fantasma = true

	var espanto_naqpa: bool = false
	if ladridos_seguidos >= ladridos_para_ahuyentar_naqpa:
		for naqpa in get_tree().get_nodes_in_group("naqpa"):
			if is_instance_valid(naqpa) and naqpa.global_position.distance_to(global_position) <= radio_ladrido and naqpa.has_method("espantar"):
				naqpa.espantar()
				espanto_naqpa = true
		if espanto_naqpa:
			_marcas_ladridos.clear()

	if espanto_naqpa:
		_mostrar_subtitulo(texto_ladrido_ahuyenta_naqpa, duracion_texto_accion)
	elif espanto_fantasma:
		_mostrar_subtitulo(texto_ladrido_ahuyenta_fantasma, duracion_texto_accion)
	else:
		_mostrar_subtitulo(texto_ladrido_simple, duracion_texto_accion)

# --- Audio de acciones (con recorte opcional) ---
func _reproducir_accion(sonido: AudioStream, recorte: float) -> void:
	if audio_acciones == null or sonido == null:
		return
	audio_acciones.stream = sonido
	audio_acciones.play()
	_id_audio_accion += 1
	if recorte > 0.0:
		get_tree().create_timer(recorte).timeout.connect(_cortar_audio_accion.bind(_id_audio_accion))

func _cortar_audio_accion(id: int) -> void:
	if id == _id_audio_accion and audio_acciones:
		audio_acciones.stop()

# --- Quieto un instante al ladrar / aullar ---
func _bloquear_movimiento(segundos: float) -> void:
	if segundos <= 0.0:
		return
	bloqueado_por_audio = true
	_id_bloqueo += 1
	var id: int = _id_bloqueo
	await get_tree().create_timer(segundos).timeout
	if id == _id_bloqueo:
		bloqueado_por_audio = false

# --- Subtítulos ---
func _mostrar_subtitulo(texto: String, duracion: float) -> void:
	if etiqueta_subtitulos_nodo:
		etiqueta_subtitulos_nodo.text = texto
		_borrar_subtitulo_tras(duracion)

func _borrar_subtitulo_tras(segundos: float) -> void:
	_id_subtitulo += 1
	var id: int = _id_subtitulo
	await get_tree().create_timer(segundos).timeout
	if id == _id_subtitulo and etiqueta_subtitulos_nodo:
		etiqueta_subtitulos_nodo.text = ""

# =====================================================================
#  PROCESS
# =====================================================================
func _process(delta: float) -> void:
	_gestionar_audios_perro(delta)
	_actualizar_alma(delta)

	energia_actual = min(energia_maxima, energia_actual + regen_energia_por_segundo * delta)
	_actualizar_barra_energia()

	if estamina_actual < estamina_maxima:
		estamina_actual = min(estamina_maxima, estamina_actual + regen_estamina_por_segundo * delta)
		if estamina_actual >= umbral_recuperacion_estamina:
			puede_correr = true
	_actualizar_barra_estamina()

	if ralentizado:
		tiempo_ralentizacion -= delta
		if tiempo_ralentizacion <= 0.0:
			ralentizado = false
			_quitar_desenfoque_camara()

# =====================================================================
#  PHYSICS
# =====================================================================
func _physics_process(delta):
	_fisica_principal(delta)
	_vigilar_caida(delta)

func _fisica_principal(delta):
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Mientras el Yatiri habla: quieto (la gravedad sí actúa)
	if dialogo_activo:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if Input.is_action_just_pressed("ui_accept") and is_on_floor() and not bloqueado_por_audio:
		velocity.y = jump_velocity

	if bloqueado_por_audio:
		velocity.x = move_toward(velocity.x, 0, speed * 2)
		velocity.z = move_toward(velocity.z, 0, speed * 2)
		move_and_slide()
		return

	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Cuanto más se desvanece el alma, menos control: deriva, tropiezos, inercia...
	var ctrl: float = _intensidad_perdida()
	direction = _degradar_direccion(direction, ctrl, delta)

	var quiere_correr = Input.is_key_pressed(KEY_SHIFT) and direction.length() > 0.1 and puede_correr
	# Sigilo: basta con mantener Ctrl (agachado también cuenta si estás quieto)
	var quiere_sigilo = Input.is_key_pressed(KEY_CTRL)
	
	# ✅ Los fantasmas leen esto para detectarte con más dificultad
	esta_en_sigilo = quiere_sigilo

	if quiere_correr:
		estamina_actual = max(0.0, estamina_actual - consumo_estamina_correr * delta)
		if estamina_actual <= 0.0:
			puede_correr = false
			quiere_correr = false

	esta_corriendo = quiere_correr

	var velocidad_base = speed * 0.5 if ralentizado else speed
	var velocidad_correr_efectiva = speed_correr * 0.5 if ralentizado else speed_correr
	var velocidad_sigilo_efectiva = speed_sigilo * 0.5 if ralentizado else speed_sigilo

	var velocidad_actual = velocidad_base
	if quiere_correr:
		velocidad_actual = velocidad_correr_efectiva
	elif quiere_sigilo:
		velocidad_actual = velocidad_sigilo_efectiva

	velocidad_actual *= lerpf(1.0, velocidad_minima_factor, ctrl)

	if camera:
		var objetivo_y = altura_camara_sigilo if quiere_sigilo else altura_camara_normal
		camera.position.y = move_toward(camera.position.y, objetivo_y, delta * 6.0)

	if ctrl > 0.0:
		# El cuerpo responde con retraso: más pesado cuanto menos alma queda
		var respuesta: float = lerpf(60.0, respuesta_minima_movimiento, ctrl)
		var k: float = 1.0 - exp(-respuesta * delta)
		var objetivo_vel: Vector3 = direction * velocidad_actual if direction else Vector3.ZERO
		velocity.x = lerpf(velocity.x, objetivo_vel.x, k)
		velocity.z = lerpf(velocity.z, objetivo_vel.z, k)
	elif direction:
		velocity.x = direction.x * velocidad_actual
		velocity.z = direction.z * velocidad_actual
	else:
		velocity.x = move_toward(velocity.x, 0, velocidad_base)
		velocity.z = move_toward(velocity.z, 0, velocidad_base)

	move_and_slide()
	
	if is_on_floor():
		posicion_segura = global_position

	_actualizar_checkpoint(delta)

# =====================================================================
#  BARRAS
# =====================================================================
func _actualizar_barra_energia() -> void:
	if not barra_energia_nodo:
		return
	barra_energia_nodo.max_value = energia_maxima
	barra_energia_nodo.value = energia_actual
	var etiqueta = barra_energia_nodo.get_node_or_null("EtiquetaTextoEnergia")
	if etiqueta:
		var porcentaje = int((energia_actual / energia_maxima) * 100.0)
		etiqueta.text = str(porcentaje) + "%"

func _actualizar_barra_estamina() -> void:
	if not barra_estamina_nodo:
		return
	barra_estamina_nodo.max_value = estamina_maxima
	barra_estamina_nodo.value = estamina_actual
	var etiqueta = barra_estamina_nodo.get_node_or_null("EtiquetaTextoEstamina")
	if etiqueta:
		var porcentaje = int((estamina_actual / estamina_maxima) * 100.0)
		etiqueta.text = str(porcentaje) + "%"

func _actualizar_barra_alma() -> void:
	_actualizar_horas_hud()
	_revisar_umbrales()
	if not barra_alma_nodo:
		return
	barra_alma_nodo.max_value = alma_maxima
	barra_alma_nodo.value = alma_actual
	var etiqueta = barra_alma_nodo.get_node_or_null("EtiquetaTextoAlma")
	if etiqueta:
		var porcentaje = int((alma_actual / alma_maxima) * 100.0)
		etiqueta.text = str(porcentaje) + "%"

# =====================================================================
#  ALMA
# =====================================================================
func reducir_alma_por_fantasma() -> void:
	reducir_alma(dano_alma_por_fantasma)

func reducir_alma_por_naqpa() -> void:
	reducir_alma(dano_alma_por_naqpa)

func reducir_alma(cantidad: float) -> void:
	# La dificultad escala el daño (Fácil menos, Pesadilla más)
	alma_actual = max(0.0, alma_actual - cantidad * Config.mult_dano_alma)
	_actualizar_barra_alma()
	if alma_actual <= 0.0:
		_on_alma_vacia()

func _on_alma_vacia() -> void:
	print("¡El alma del perro se ha agotado!")
	_morir("alma")

# =====================================================================
#  ALMA: DESVANECIMIENTO, PÉRDIDA DE CONTROL Y CAÍDAS
# =====================================================================
## Empieza o reanuda la cuenta atrás del alma.
func iniciar_cuenta_alma() -> void:
	alma_corriendo = alma_se_desvanece

## La llama el mapa cuando el Yatiri ya tiene todo: el alma se salva y el cuerpo vuelve a obedecer.
func detener_cuenta_alma() -> void:
	alma_corriendo = false
	_alma_a_salvo = true
	alma_actual = alma_maxima
	_actualizar_barra_alma()

## Resta alma por el paso del tiempo (no aplica la dificultad de daño).
func drenar_alma(cantidad: float) -> void:
	if _muerto:
		return
	alma_actual = maxf(0.0, alma_actual - cantidad)
	_actualizar_barra_alma()
	if alma_actual <= 0.0:
		_morir("tiempo")

func _actualizar_alma(delta: float) -> void:
	_tiempo_alma += delta

	if alma_corriendo and alma_se_desvanece and not dialogo_activo and not _muerto:
		var total: float = maxf(1.0, minutos_reales_alma * 60.0 * Config.mult_duracion_alma)
		drenar_alma(alma_maxima / total * delta)

	var ctrl: float = _intensidad_perdida()

	# Balanceo de la cámara + sacudida de los tropiezos
	if camera:
		var balanceo: float = 0.0
		if ctrl > 0.0 and balanceo_camara_grados > 0.0:
			var onda: float = sin(_tiempo_alma * 1.3) * 0.6 + sin(_tiempo_alma * 0.47 + 0.8) * 0.4
			balanceo = deg_to_rad(balanceo_camara_grados) * ctrl * onda
		_jolt_roll = move_toward(_jolt_roll, 0.0, delta * 0.25)
		var giro: float = balanceo + _jolt_roll
		if absf(giro) > 0.0001 or _roll_aplicado:
			camera.rotation.z = giro
			_roll_aplicado = absf(giro) > 0.0001

	# Viñeta oscura que se cierra
	if _material_alma:
		_material_alma.set_shader_parameter("intensidad", ctrl * vineta_alma_maxima)
		_material_alma.set_shader_parameter("tiempo", _tiempo_alma)
		_material_alma.set_shader_parameter("parpadeo", parpadeo_vision_alma)

## 0 = control total, 1 = alma casi apagada.
func _intensidad_perdida() -> float:
	if not perdida_control_activa or _muerto or _alma_a_salvo or umbral_inicio_perdida <= 0.001:
		return 0.0
	var fraccion: float = clampf(alma_actual / maxf(1.0, alma_maxima), 0.0, 1.0)
	var t: float = clampf((umbral_inicio_perdida - fraccion) / umbral_inicio_perdida, 0.0, 1.0)
	return clampf(t * intensidad_perdida_global, 0.0, 1.0)

func _degradar_direccion(direccion: Vector3, ctrl: float, delta: float) -> Vector3:
	_t_enfriamiento_tropiezo = maxf(0.0, _t_enfriamiento_tropiezo - delta)
	if _t_tropiezo > 0.0:
		_t_tropiezo -= delta
		return Vector3.ZERO
	if ctrl <= 0.0 or direccion.length() < 0.1:
		return direccion

	# Deriva: el perro se desvía solo
	if deriva_maxima_grados > 0.0:
		var ruido: float = sin(_tiempo_alma * 0.9) * 0.6 + sin(_tiempo_alma * 2.3 + 1.7) * 0.4
		direccion = direccion.rotated(Vector3.UP, deg_to_rad(deriva_maxima_grados * ctrl * ruido))

	# Tropiezo ocasional
	if tropiezos_por_segundo_max > 0.0 and _t_enfriamiento_tropiezo <= 0.0 and is_on_floor():
		if randf() < tropiezos_por_segundo_max * ctrl * delta:
			_t_tropiezo = randf_range(tropiezo_duracion_min, maxf(tropiezo_duracion_min, tropiezo_duracion_max))
			_t_enfriamiento_tropiezo = tropiezo_enfriamiento
			_jolt_roll = deg_to_rad(6.0) * (1.0 if randf() < 0.5 else -1.0)
			if randf() < 0.5:
				_mostrar_subtitulo(texto_tropiezo, 2.0)
	return direccion

func _falla_la_voz() -> bool:
	var ctrl: float = _intensidad_perdida()
	if ctrl <= 0.0 or fallo_voz_max <= 0.0:
		return false
	if randf() < ctrl * fallo_voz_max:
		_mostrar_subtitulo(texto_voz_fallida, duracion_texto_accion)
		return true
	return false

func _revisar_umbrales() -> void:
	if _muerto or _alma_a_salvo:
		return
	var fraccion: float = clampf(alma_actual / maxf(1.0, alma_maxima), 0.0, 1.0)
	for i in range(umbrales_aviso_alma.size()):
		if i in _umbrales_mostrados:
			continue
		if fraccion <= umbrales_aviso_alma[i]:
			_umbrales_mostrados.append(i)
			if i < textos_aviso_alma.size() and textos_aviso_alma[i] != "":
				_mostrar_subtitulo(textos_aviso_alma[i], 4.5)

func _actualizar_horas_hud() -> void:
	if _etiqueta_horas == null or not is_instance_valid(_etiqueta_horas):
		var escena: Node = get_tree().current_scene
		if escena == null:
			return
		_etiqueta_horas = escena.get_node_or_null("CanvasLayer/EtiquetaTiempo") as Label
		if _etiqueta_horas == null:
			return
	var fraccion: float = clampf(alma_actual / maxf(1.0, alma_maxima), 0.0, 1.0)
	_etiqueta_horas.text = formato_horas_restantes % int(ceil(fraccion * horas_alma))
	if barra_alma_nodo:
		_etiqueta_horas.visible = barra_alma_nodo.visible

func _crear_overlay_alma() -> void:
	if _capa_alma != null and is_instance_valid(_capa_alma):
		return
	if not ResourceLoader.exists(RUTA_SHADER_ALMA):
		return
	_capa_alma = CanvasLayer.new()
	_capa_alma.name = "VisionAlma"
	# Capa negativa: queda DETRÁS del HUD (los textos no se oscurecen) pero sobre el mundo 3D
	_capa_alma.layer = -1
	var rect: ColorRect = ColorRect.new()
	rect.color = Color.WHITE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material_alma = ShaderMaterial.new()
	_material_alma.shader = load(RUTA_SHADER_ALMA) as Shader
	_material_alma.set_shader_parameter("intensidad", 0.0)
	rect.material = _material_alma
	_capa_alma.add_child(rect)
	add_child(_capa_alma)

# --- Caídas ---
func _vigilar_caida(delta: float) -> void:
	if _muerto:
		return
	if _t_inmunidad_caida > 0.0:
		_t_inmunidad_caida -= delta

	# Si la posición "salta" (aparición, teletransporte con R...) reiniciamos el seguimiento
	var salto: float = global_position.distance_to(_pos_anterior)
	_pos_anterior = global_position
	if _primer_frame_fisica or salto > 6.0:
		_primer_frame_fisica = false
		_y_max_aire = global_position.y
		_en_aire = false
		return

	if is_on_floor():
		if _en_aire:
			_en_aire = false
			_evaluar_caida(_y_max_aire - global_position.y)
		_y_max_aire = global_position.y
	else:
		_en_aire = true
		_y_max_aire = maxf(_y_max_aire, global_position.y)

func _evaluar_caida(altura: float) -> void:
	if not caidas_peligrosas or _t_inmunidad_caida > 0.0:
		return
	if altura >= altura_caida_mortal:
		_morir("caida")
		return
	if altura >= altura_caida_dano:
		var t: float = inverse_lerp(altura_caida_dano, altura_caida_mortal, altura)
		reducir_alma(lerpf(dano_alma_caida_minimo, dano_alma_caida_maximo, t))
		ralentizado = true
		tiempo_ralentizacion = lerpf(1.0, 3.5, t)
		_aplicar_desenfoque_camara()
		_jolt_roll = deg_to_rad(8.0) * (1.0 if randf() < 0.5 else -1.0)
		_mostrar_subtitulo(texto_caida_dano, 2.5)

# --- Muerte ---
func _morir(motivo: String) -> void:
	if _muerto:
		return
	var nivel = get_tree().current_scene
	if nivel == null or not nivel.has_method("mostrar_derrota"):
		return
	# Si el mapa tiene la derrota desactivada, no se muere
	if "derrota_activada" in nivel and not nivel.derrota_activada:
		return
	_muerto = true
	alma_corriendo = false
	if motivo == "caida":
		alma_actual = 0.0
		_actualizar_barra_alma()
	nivel.mostrar_derrota(motivo)

# Coste de energía según la dificultad
func _coste_aullido() -> float:
	return coste_aullido_derecho * Config.mult_costo_energia

func _coste_ladrido() -> float:
	return coste_ladrido_izquierdo * Config.mult_costo_energia

# =====================================================================
#  HOCICO / INVENTARIO (solo se puede llevar UN objeto)
# =====================================================================
func _buscar_recogible(nodo: Node) -> Node3D:
	# El rayo puede golpear una pieza hija (p. ej. un CSG): subimos hasta el objeto recogible
	var actual: Node = nodo
	var saltos: int = 0
	while actual != null and saltos < 4:
		if actual.is_in_group("recogibles"):
			return actual as Node3D
		actual = actual.get_parent()
		saltos += 1
	return null

func _intentar_recoger_objeto_perro() -> void:
	if dialogo_activo:
		return
	if not raycast_recoger_perro or not raycast_recoger_perro.is_colliding():
		return
	var golpeado: Object = raycast_recoger_perro.get_collider()
	var objeto: Node3D = _buscar_recogible(golpeado as Node)
	if objeto == null:
		return

	if inventario_perro != "":
		_mostrar_subtitulo(texto_hocico_ocupado, 2.5)
		return
	if not ("ruta_escena" in objeto) or str(objeto.ruta_escena) == "":
		return

	# El mapa decide si este objeto se puede tomar (p. ej. solo los de Casa2)
	var nivel = get_tree().current_scene
	if nivel and nivel.has_method("puede_recogerse") and not nivel.puede_recogerse(objeto, self):
		return

	inventario_perro = str(objeto.ruta_escena)
	print("🐕 Perro guardó: ", inventario_perro)

	# Desactivar colisión antes de eliminar
	if objeto.has_node("CollisionShape3D"):
		objeto.get_node("CollisionShape3D").set_deferred("disabled", true)
	objeto.queue_free()

	_actualizar_hocico_perro()
	var nombre: String = inventario_perro.get_file().get_basename()
	_mostrar_subtitulo(texto_recoger % nombre, 2.0)

func _soltar_objeto_perro() -> void:
	if dialogo_activo:
		return
	if inventario_perro == "" or not ResourceLoader.exists(inventario_perro):
		return
	var escena_objeto: PackedScene = load(inventario_perro) as PackedScene
	if escena_objeto:
		var objeto_suelo: Node3D = escena_objeto.instantiate()
		get_tree().current_scene.add_child(objeto_suelo)
		# Marca para que se pueda volver a recoger aunque esté lejos de su casa
		objeto_suelo.set_meta("soltado_por_jugador", true)
		objeto_suelo.global_position = _punto_en_suelo(global_position + (-transform.basis.z * 1.0))
		vaciar_hocico()

## Vacía el hocico (lo usa el Yatiri al recibir un objeto).
func vaciar_hocico() -> void:
	inventario_perro = ""
	if objeto_en_hocico_nodo:
		objeto_en_hocico_nodo.queue_free()
		objeto_en_hocico_nodo = null

func lleva_objeto() -> bool:
	return inventario_perro != ""

## Lo llama el Yatiri para congelar/liberar al perro durante sus diálogos.
func set_dialogo_activo(valor: bool) -> void:
	dialogo_activo = valor
	if valor:
		velocity.x = 0.0
		velocity.z = 0.0

func _punto_en_suelo(posicion: Vector3) -> Vector3:
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		posicion + Vector3(0, 2.0, 0), posicion + Vector3(0, -6.0, 0))
	query.collision_mask = 1
	var resultado: Dictionary = space_state.intersect_ray(query)
	if resultado.has("position"):
		return resultado.position + Vector3(0, 0.05, 0)
	return posicion + Vector3(0, 0.3, 0)

func _actualizar_hocico_perro() -> void:
	if objeto_en_hocico_nodo:
		objeto_en_hocico_nodo.queue_free()
		objeto_en_hocico_nodo = null
	if not mostrar_objeto_en_hocico or hocico_item == null:
		return
	if inventario_perro == "" or not ResourceLoader.exists(inventario_perro):
		return
	var escena: PackedScene = load(inventario_perro) as PackedScene
	if escena == null:
		return
	var nodo: Node3D = escena.instantiate()
	hocico_item.add_child(nodo)
	_quitar_fisica(nodo)
	nodo.position = posicion_objeto_hocico
	nodo.scale = Vector3.ONE * escala_objeto_hocico
	objeto_en_hocico_nodo = nodo

# El objeto que llevas en la boca no debe chocar ni ser "recogible" otra vez
func _quitar_fisica(nodo: Node) -> void:
	if nodo is CollisionObject3D:
		nodo.collision_layer = 0
		nodo.collision_mask = 0
	if nodo is CSGShape3D:
		nodo.use_collision = false
	if nodo.is_in_group("recogibles"):
		nodo.remove_from_group("recogibles")
	for hijo in nodo.get_children():
		_quitar_fisica(hijo)

# =====================================================================
#  AUDIO AMBIENTAL
# =====================================================================
func _gestionar_audios_perro(delta: float) -> void:
	if sonidos_ambiente_perro.is_empty() or not audio_player_perro or reproduciendo_audio_perro or (audio_player_perro and audio_player_perro.playing):
		return
	_tiempo_espera_audio_perro -= delta
	if _tiempo_espera_audio_perro <= 0.0:
		audio_player_perro.stream = sonidos_ambiente_perro.pick_random()
		audio_player_perro.global_position = global_position
		audio_player_perro.unit_size = 10.0
		audio_player_perro.volume_db = -6.0
		reproduciendo_audio_perro = true
		audio_player_perro.play()

func _on_audio_perro_terminado() -> void:
	reproduciendo_audio_perro = false
	_tiempo_espera_audio_perro = randf_range(audio_inactivo_min, audio_inactivo_max)

# =====================================================================
#  EFECTOS ÑAQPA
# =====================================================================
func quitar_tiempo_por_naqpa() -> void:
	ralentizado = true
	tiempo_ralentizacion = randf_range(4.0, 6.0)
	_aplicar_desenfoque_camara()
	reducir_alma_por_naqpa()

func _aplicar_desenfoque_camara() -> void:
	if camera and ResourceLoader.exists("res://recursos/efecto_desenfoque.tres"):
		camera.attributes = load("res://recursos/efecto_desenfoque.tres")

func _quitar_desenfoque_camara() -> void:
	if camera:
		camera.attributes = null

# =====================================================================
#  CHECKPOINT
# =====================================================================
func _actualizar_checkpoint(delta: float) -> void:
	tiempo_desde_checkpoint += delta
	if is_on_floor() and tiempo_desde_checkpoint > 1.5:
		posicion_segura = global_position
		tiempo_desde_checkpoint = 0.0

func processing_input() -> bool:
	return is_processing()
