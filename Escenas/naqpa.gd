extends CharacterBody3D
const Config = preload("res://Escenas/config_juego.gd")

@export var radio_aparicion_min: float = 6.0
@export var radio_aparicion_max: float = 10.0
@export var distancia_contacto: float = 2.2
@export var distancia_perdida: float = 32.0

@export var intervalo_min: float = 3.0
@export var intervalo_max: float = 7.0
@export var paso_acercamiento_min: float = 2.0
@export var paso_acercamiento_max: float = 5.0
@export var umbral_mirada: float = 0.55
@export var tiempo_dormido_tras_espanto: float = 20.0

# ============================================================
#  PERSECUCIÓN CONTRA EL PERRO (nueva mecánica)
# ============================================================
@export_group("Persecución contra el Perro")
@export var tiempo_aparicion_min: float = 30.0       # ⏱️ 30-45s desde que se activa
@export var tiempo_aparicion_max: float = 45.0
@export var distancia_aparicion_perro: float = 10.0  # aparece a 10m
@export var duracion_rampup_min: float = 10.0        # 10-18s para volverse rápido
@export var duracion_rampup_max: float = 18.0
@export var velocidad_inicial_persecucion: float = 2.5
@export var velocidad_final_persecucion: float = 9.0 # más rápido que el perro corriendo

# ============================================================
#  AVISO Y TIEMPO DE REACCIÓN (contra el perro)
# ============================================================
@export_group("Aviso de ataque (perro)")
## Desde esta distancia (m) la pantalla late/desenfoca cada vez más y el Ñaqpa se frena.
@export var distancia_aviso: float = 18.0
@export_range(0.0, 1.0, 0.01) var intensidad_aviso_maxima: float = 0.8
## Intensidad del efecto mientras espera para atacar (ventana para ladrar/aullar).
@export_range(0.0, 1.0, 0.01) var intensidad_en_reaccion: float = 1.0
## Multiplicador de velocidad al llegar al perro (1 = no se frena).
@export_range(0.1, 1.0, 0.01) var factor_velocidad_en_aviso: float = 0.6
## Segundos que espera junto al perro antes de atacar. Aquí se puede hacer huir con aullido o 2 ladridos.
@export var tiempo_reaccion_perro: float = 2.5

# ============================================================
#  FRASES Y AUDIO
# ============================================================
@export var frases_naqpa: Array[String] = [
	"*(Un frío húmedo te recorre la nuca, como si algo respirara detrás de ti...)*",
	"*(Escuchas piedras rodar donde no hay nadie...)*",
	"*(El silencio se vuelve pesado. Algo te observa desde la oscuridad.)*",
	"*(Un olor a tierra removida te eriza la piel...)*",
]

@export var sonidos_ambiente: Array[AudioStream] = []

@export_group("Sonido de Ataque")
@export var sonido_ataque_inminente: AudioStream = null

@export_group("Configuracion de Parpadeo")
@export var duracion_parpadeo: float = 1.0

@export_group("Intervalos de Audio Ambiental")
@export var audio_inactivo_min: float = 3.0
@export var audio_inactivo_max: float = 6.0
@export var audio_activo_min: float = 1.5
@export var audio_activo_max: float = 3.0

# ============================================================
#  ESTADO
# ============================================================
var atacando: bool = false
var ataco_al_humano: bool = false
var visible_actualmente: bool = false
var tiempo_para_moverse: float = 0.0
var dormido_hasta_msec: int = 0
var pudo_tocar_perro: bool = true

var esta_activo: bool = false
var cronometro_ataque: float = 0.0
var tiempo_limite_ataque: float = 0.0
var primer_ataque_realizado: bool = false

# Persecución contra el perro
var cronometro_ataque_perro: float = 0.0
var tiempo_limite_ataque_perro: float = 45.0
var persiguiendo_perro: bool = false
var tiempo_desde_aparicion_perro: float = 0.0
var duracion_rampup_actual: float = 14.0

var advertencia_en_curso: bool = false

var _alerta: Node = null
var _t_buscar_alerta: float = 0.0

var reproduciendo_audio_ambiental: bool = false
var _tiempo_espera_audio: float = 0.0

@onready var jugador_h: CharacterBody3D = get_node_or_null("../JugadorH")
var perro_p: CharacterBody3D = null

@onready var etiqueta_subtitulos: Label = get_node_or_null("../CanvasLayer/Label")
@onready var flash_susto: ColorRect = get_node_or_null("../CanvasLayer/FlashScreamer")
@onready var modelo: Node3D = get_node_or_null("Modelo")
@onready var audio_player: AudioStreamPlayer3D = get_node_or_null("AudioStreamPlayer3D")

# ============================================================
#  READY
# ============================================================
func _ready() -> void:
	add_to_group("naqpa")
	visible = false
	visible_actualmente = false
	set_process(true)
	tiempo_para_moverse = randf_range(intervalo_min, intervalo_max)
	tiempo_limite_ataque_perro = randf_range(tiempo_aparicion_min, tiempo_aparicion_max)
	_tiempo_espera_audio = randf_range(audio_inactivo_min, audio_inactivo_max)
	
	if audio_player:
		audio_player.top_level = true
		if not audio_player.finished.is_connected(_on_audio_ambiental_terminado):
			audio_player.finished.connect(_on_audio_ambiental_terminado)

func activar_naqpa() -> void:
	esta_activo = true
	tiempo_limite_ataque = randf_range(30.0, 40.0)
	cronometro_ataque = 0.0
	cronometro_ataque_perro = 0.0
	tiempo_limite_ataque_perro = randf_range(tiempo_aparicion_min, tiempo_aparicion_max)
	persiguiendo_perro = false
	print("¡El Ñaqpa ha despertado!")

func _obtener_perro() -> CharacterBody3D:
	if not perro_p or not is_instance_valid(perro_p):
		perro_p = get_tree().current_scene.get_node_or_null("Perro")
	return perro_p

func _objetivo_actual() -> Node3D:
	var perro = _obtener_perro()
	if perro and perro.is_processing():
		return perro
	if jugador_h and jugador_h.is_processing():
		return jugador_h
	return null

# ============================================================
#  PROCESS
# ============================================================
func _process(delta: float) -> void:
	if atacando:
		return
	
	_gestionar_audios_ambientales(delta)
	
	if not esta_activo:
		return
	
	# --- Chequeo de sueño tras espanto ---
	if Time.get_ticks_msec() < dormido_hasta_msec:
		return
	
	var perro = _obtener_perro()
	
	# ============================================================
	#  FASE PERRO (persecución continua)
	# ============================================================
	if perro and perro.is_processing():
		_procesar_persecucion_perro(delta, perro)
		return
	
	# ============================================================
	#  FASE HUMANO (comportamiento original)
	# ============================================================
	var objetivo_humano = jugador_h if (jugador_h and jugador_h.is_processing() and not ataco_al_humano) else null
	if objetivo_humano:
		cronometro_ataque += delta
		if cronometro_ataque >= tiempo_limite_ataque:
			global_position = _ajustar_al_suelo(objetivo_humano.global_position + Vector3(0, 0, -1.5))
			visible = true
			visible_actualmente = true
			_orientar_hacia(objetivo_humano.global_position)
			_atacar(objetivo_humano)
			return
	
	# Stalker original (aparecer/desaparecer alrededor del humano)
	var objetivo = _objetivo_actual()
	if not objetivo:
		if visible_actualmente:
			_ocultarme_parcial()
		return
	
	if not visible_actualmente:
		tiempo_para_moverse -= delta
		if tiempo_para_moverse <= 0.0:
			_aparecer_cerca_de(objetivo, false)
		return
	
	var distancia = global_position.distance_to(objetivo.global_position)
	if distancia > distancia_perdida:
		_ocultarme_parcial()
		return
	
	if distancia <= distancia_contacto:
		_ocultarme_parcial()
		tiempo_para_moverse = randf_range(intervalo_min, intervalo_max)
		return
	
	_gestionar_reaparicion(delta, objetivo, false)

# ============================================================
#  PERSECUCIÓN CONTRA EL PERRO
# ============================================================
func _procesar_persecucion_perro(delta: float, perro: CharacterBody3D) -> void:
	# --- Fase 1: aún no ha aparecido ---
	if not persiguiendo_perro:
		cronometro_ataque_perro += delta
		if cronometro_ataque_perro >= tiempo_limite_ataque_perro:
			_aparecer_cerca_del_perro(perro)
			persiguiendo_perro = true
			tiempo_desde_aparicion_perro = 0.0
			duracion_rampup_actual = randf_range(duracion_rampup_min, duracion_rampup_max)
			print("👹 Ñaqpa apareció. Rampup: ", duracion_rampup_actual, "s")
		return
	
	# --- Fase 2: persiguiendo ---
	tiempo_desde_aparicion_perro += delta
	var t = clamp(tiempo_desde_aparicion_perro / duracion_rampup_actual, 0.0, 1.0)
	var velocidad_actual = lerp(velocidad_inicial_persecucion, velocidad_final_persecucion, t) * Config.mult_velocidad_enemigos
	
	var direccion = perro.global_position - global_position
	direccion.y = 0.0
	var dist = direccion.length()
	
	# Aviso: la pantalla late más fuerte y el Ñaqpa se frena al acercarse
	var cercania: float = 0.0
	if distancia_aviso > distancia_contacto:
		cercania = clampf(inverse_lerp(distancia_aviso, distancia_contacto, dist), 0.0, 1.0)
	_reportar_alerta(cercania * intensidad_aviso_maxima)
	velocidad_actual *= lerpf(1.0, factor_velocidad_en_aviso, cercania)
	
	# Llegó al perro: atacar
	if dist <= distancia_contacto:
		_orientar_hacia(perro.global_position)
		_atacar(perro)
		return
	
	# Avanzar hacia el perro
	direccion = direccion.normalized()
	var nueva_pos = global_position + direccion * velocidad_actual * delta
	global_position = _ajustar_al_suelo(nueva_pos)
	_orientar_hacia(perro.global_position)
	visible = true
	visible_actualmente = true

func _aparecer_cerca_del_perro(objetivo: Node3D) -> void:
	var angulo = randf() * TAU
	var offset = Vector3(cos(angulo), 0, sin(angulo)) * distancia_aparicion_perro
	var nueva_pos = objetivo.global_position + offset
	global_position = _ajustar_al_suelo(nueva_pos)
	visible = true
	visible_actualmente = true
	_orientar_hacia(objetivo.global_position)

# ============================================================
#  ATAQUES
# ============================================================
func cancelar_advertencia_ataque() -> void:
	advertencia_en_curso = false

func espantar() -> void:
	cancelar_advertencia_ataque()
	atacando = false
	persiguiendo_perro = false
	_ocultarme()
	cronometro_ataque_perro = 0.0
	tiempo_limite_ataque_perro = randf_range(tiempo_aparicion_min, tiempo_aparicion_max)
	dormido_hasta_msec = Time.get_ticks_msec() + int(tiempo_dormido_tras_espanto * 1000.0)
	print("👹 Ñaqpa espantado. Vuelve en ", tiempo_limite_ataque_perro, "s")

func _atacar(objetivo: Node3D) -> void:
	if atacando:
		return
	atacando = true
	
	var perro = _obtener_perro()
	var es_perro = (objetivo == perro)

	if es_perro:
		advertencia_en_curso = true
		
		if etiqueta_subtitulos:
			etiqueta_subtitulos.text = "*(Un escalofrío helado te paraliza... ¡Algo está a punto de abalanzarse sobre ti!)*"
		
		if audio_player and sonido_ataque_inminente:
			audio_player.global_position = global_position
			audio_player.stream = sonido_ataque_inminente
			audio_player.unit_size = 20.0
			audio_player.volume_db = 2.0
			audio_player.play()
		
		var tiempo_espera = 0.0
		while tiempo_espera < tiempo_reaccion_perro * Config.mult_reaccion:
			if not advertencia_en_curso:
				if etiqueta_subtitulos:
					etiqueta_subtitulos.text = ""
				atacando = false
				return
			_reportar_alerta(intensidad_en_reaccion)
			await get_tree().create_timer(0.1).timeout
			tiempo_espera += 0.1
		
		if advertencia_en_curso:
			if etiqueta_subtitulos:
				etiqueta_subtitulos.text = ""
			
			var mapa_actual = get_tree().current_scene
			if mapa_actual.has_method("ejecutar_screamer_rapido"):
				mapa_actual.ejecutar_screamer_rapido()
			
			_tocar_al_perro()
			await _secuencia_screamer_rapido(objetivo)
	else:
		if not primer_ataque_realizado:
			primer_ataque_realizado = true
			var mapa_actual = get_tree().current_scene
			if mapa_actual.has_method("ejecutar_screamer"):
				mapa_actual.ejecutar_screamer()
			await _secuencia_de_ataque_humano(objetivo)
		else:
			var mapa_actual = get_tree().current_scene
			if mapa_actual.has_method("ejecutar_screamer_rapido"):
				mapa_actual.ejecutar_screamer_rapido()
			await _secuencia_screamer_rapido(objetivo)

func _tocar_al_perro() -> void:
	var estado = get_tree().current_scene.get_node_or_null("EstadoJuego")
	if estado and estado.has_method("quitar_tiempo_por_naqpa"):
		estado.quitar_tiempo_por_naqpa()

	var perro = _obtener_perro()
	if perro:
		if perro.has_method("quitar_tiempo_por_naqpa"):
			perro.call("quitar_tiempo_por_naqpa")
		_sacudir_camara(perro.get_node_or_null("Camera3D") as Camera3D)

	if etiqueta_subtitulos:
		etiqueta_subtitulos.text = "*(Un frío que ya conocías te atraviesa. Pierdes tiempo...)*"
		_borrar_subtitulo_tras(3.0)

func _secuencia_screamer_rapido(objetivo: Node3D) -> void:
	var camara := objetivo.get_node_or_null("Camera3D") as Camera3D
	if camara:
		var pos_ataque = camara.global_position + (-camara.global_transform.basis.z) * 0.8
		global_position = _ajustar_al_suelo(pos_ataque)
		_orientar_hacia(camara.global_position)

	if flash_susto:
		flash_susto.visible = true
		flash_susto.modulate.a = 1.0

	_sacudir_camara(camara)

	await get_tree().create_timer(0.4).timeout

	if flash_susto:
		var tween = create_tween()
		tween.tween_property(flash_susto, "modulate:a", 0.0, 0.3)

	_ocultarme()
	atacando = false
	persiguiendo_perro = false
	cronometro_ataque_perro = 0.0
	tiempo_limite_ataque_perro = randf_range(tiempo_aparicion_min, tiempo_aparicion_max)

func _secuencia_de_ataque_humano(objetivo: Node3D) -> void:
	var camara := objetivo.get_node_or_null("Camera3D") as Camera3D
	if camara:
		var pos_ataque = camara.global_position + (-camara.global_transform.basis.z) * 0.8
		global_position = _ajustar_al_suelo(pos_ataque)
		_orientar_hacia(camara.global_position)

	if audio_player and sonido_ataque_inminente:
		audio_player.global_position = global_position
		audio_player.stream = sonido_ataque_inminente
		audio_player.unit_size = 25.0
		audio_player.volume_db = 6.0
		audio_player.play()

	await get_tree().create_timer(1.2).timeout

	if flash_susto:
		flash_susto.visible = true
		flash_susto.modulate.a = 1.0

	_sacudir_camara(camara)

	if objetivo.has_method("reproducir_animacion_si_existe"):
		objetivo.reproducir_animacion_si_existe("caer_ataque")

	await get_tree().create_timer(0.35).timeout

	if flash_susto:
		var tween = create_tween()
		tween.tween_property(flash_susto, "modulate:a", 0.0, 0.4)

	var punto_spawn = get_tree().current_scene.find_child("PuntoYatiriReal", true, false)
	if punto_spawn and objetivo:
		var destino = punto_spawn.global_position
		if objetivo.has_method("teletransportar"):
			objetivo.call("teletransportar", destino)
		else:
			objetivo.global_position = destino

	if objetivo.has_method("debilitar"):
		objetivo.call("debilitar", 20.0)

	# Empieza la música de suspenso hasta que el jugador llegue con el Yatiri
	var nivel_suspenso = get_tree().current_scene
	if nivel_suspenso and nivel_suspenso.has_method("iniciar_suspenso"):
		nivel_suspenso.iniciar_suspenso()

	if etiqueta_subtitulos:
		etiqueta_subtitulos.text = "*(Sientes que algo dentro de ti se rompe y se va... tienes que llegar a alguien que pueda ayudarte.)*"
		_borrar_subtitulo_tras(5.0)

	ataco_al_humano = true
	_ocultarme()
	atacando = false

# ============================================================
#  AUDIO AMBIENTAL
# ============================================================
func _gestionar_audios_ambientales(delta: float) -> void:
	if sonidos_ambiente.is_empty() or not audio_player or not jugador_h:
		return
	if reproduciendo_audio_ambiental or (audio_player and audio_player.playing):
		return
	_tiempo_espera_audio -= delta
	if _tiempo_espera_audio <= 0.0:
		var audio_elegido = sonidos_ambiente.pick_random()
		audio_player.stream = audio_elegido

		var objetivo_actual = _objetivo_actual()
		var camara = objetivo_actual.get_node_or_null("Camera3D") if objetivo_actual else jugador_h.get_node_or_null("Camera3D")
		
		if camara:
			var lado = -1.0 if randf() < 0.5 else 1.0
			var distancia_lateral = randf_range(4.0, 8.0)
			var vector_derecha = camara.global_transform.basis.x
			audio_player.global_position = camara.global_position + (vector_derecha * lado * distancia_lateral)

		if not esta_activo:
			audio_player.unit_size = 5.0
			audio_player.volume_db = -12.0
		elif not visible_actualmente:
			audio_player.unit_size = 15.0
			audio_player.volume_db = -2.0
		else:
			audio_player.unit_size = 25.0
			audio_player.volume_db = 4.0

		reproduciendo_audio_ambiental = true
		audio_player.play()
		
		if etiqueta_subtitulos and randf() < 0.25:
			etiqueta_subtitulos.text = frases_naqpa.pick_random()
			_borrar_subtitulo_tras(3.0)

func _on_audio_ambiental_terminado() -> void:
	reproduciendo_audio_ambiental = false
	if not esta_activo:
		_tiempo_espera_audio = randf_range(audio_inactivo_min, audio_inactivo_max)
	else:
		_tiempo_espera_audio = randf_range(audio_activo_min, audio_activo_max)

# ============================================================
#  STALKER (fase humano)
# ============================================================
func _gestionar_reaparicion(delta: float, objetivo: Node3D, es_perro: bool) -> void:
	tiempo_para_moverse -= delta
	if tiempo_para_moverse <= 0.0:
		if not _me_esta_mirando(objetivo):
			_avanzar_hacia(objetivo)
		tiempo_para_moverse = randf_range(intervalo_min, intervalo_max)

func _me_esta_mirando(objetivo: Node3D) -> bool:
	var camara := objetivo.get_node_or_null("Camera3D") as Camera3D
	if not camara:
		return false
	var hacia_mi = global_position - camara.global_position
	if hacia_mi.length() < 0.01:
		return true
	hacia_mi = hacia_mi.normalized()
	var mirada = -camara.global_transform.basis.z
	return mirada.dot(hacia_mi) > umbral_mirada

func _orientar_hacia(posicion_objetivo: Vector3) -> void:
	if modelo:
		modelo.look_at(posicion_objetivo, Vector3.UP)
		modelo.rotate_y(PI)

func _aparecer_cerca_de(objetivo: Node3D, es_perro: bool) -> void:
	var camara := objetivo.get_node_or_null("Camera3D") as Camera3D
	if not camara:
		return

	var distancia_frente = randf_range(radio_aparicion_min, radio_aparicion_max)
	var direccion_mirada = -camara.global_transform.basis.z
	direccion_mirada.y = 0.0
	direccion_mirada = direccion_mirada.normalized()
	
	var nueva_pos = objetivo.global_position + (direccion_mirada * distancia_frente)
	global_position = _ajustar_al_suelo(nueva_pos)
	
	_orientar_hacia(objetivo.global_position)
	visible = true
	visible_actualmente = true

	if not es_perro and etiqueta_subtitulos and randf() < 0.6:
		etiqueta_subtitulos.text = frases_naqpa.pick_random()
		_borrar_subtitulo_tras(2.5)

	await get_tree().create_timer(duracion_parpadeo).timeout
	if visible_actualmente and not atacando:
		_ocultarme_parcial()
	tiempo_para_moverse = randf_range(intervalo_min, intervalo_max)

func _avanzar_hacia(objetivo: Node3D) -> void:
	var paso = randf_range(paso_acercamiento_min, paso_acercamiento_max)
	var hacia_objetivo = objetivo.global_position - global_position
	hacia_objetivo.y = 0.0
	if hacia_objetivo.length() < 0.1:
		return
	hacia_objetivo = hacia_objetivo.normalized()
	var nueva_pos = global_position + (hacia_objetivo * paso)
	global_position = _ajustar_al_suelo(nueva_pos)
	_orientar_hacia(objetivo.global_position)

# ============================================================
#  ALERTA EN PANTALLA
# ============================================================
func _reportar_alerta(valor: float) -> void:
	if valor <= 0.001:
		return
	if _alerta == null or not is_instance_valid(_alerta):
		_t_buscar_alerta -= get_process_delta_time()
		if _t_buscar_alerta > 0.0:
			return
		_t_buscar_alerta = 2.0
		_alerta = get_tree().get_first_node_in_group("alerta_peligro")
		if _alerta == null:
			return
	_alerta.reportar(get_instance_id(), valor)

# ============================================================
#  UTILS
# ============================================================
func _ajustar_al_suelo(posicion_deseada: Vector3) -> Vector3:
	var space_state = get_world_3d().direct_space_state
	var origen = posicion_deseada + Vector3(0, 10.0, 0)
	var destino = posicion_deseada + Vector3(0, -20.0, 0)
	var query = PhysicsRayQueryParameters3D.create(origen, destino)
	var resultado = space_state.intersect_ray(query)
	if resultado and resultado.has("position"):
		return resultado.position + Vector3(0, 0.9, 0)
	return posicion_deseada

func _ocultarme_parcial() -> void:
	visible = false
	visible_actualmente = false
	global_position = Vector3(0, -999.0, 0)

func _ocultarme() -> void:
	collision_layer = 0
	collision_mask = 0
	visible = false
	visible_actualmente = false
	global_position = Vector3(0, -999.0, 0)

func _borrar_subtitulo_tras(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout
	if etiqueta_subtitulos:
		etiqueta_subtitulos.text = ""

func _sacudir_camara(camara: Camera3D) -> void:
	if not camara:
		return
	var rot_original = camara.rotation
	var tween = create_tween()
	for i in range(6):
		var offset = Vector3(randf_range(-0.05, 0.05), randf_range(-0.05, 0.05), 0.0)
		tween.tween_property(camara, "rotation", rot_original + offset, 0.03)
	tween.tween_property(camara, "rotation", rot_original, 0.05)
