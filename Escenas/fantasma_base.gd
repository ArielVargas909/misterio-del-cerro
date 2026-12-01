extends CharacterBody3D
## Lógica común de los fantasmas f_1 ... f_5 (cada f_N.gd extiende este script).
##
## Estados:
##   ERRANTE      -> deambula por el mapa; si el perro entra en su radio de detección, lo persigue.
##   PERSIGUIENDO -> persigue al perro acelerando poco a poco. Al acercarse, la pantalla avisa
##                   (desenfoque + latido) y el fantasma va más lento para dar tiempo a reaccionar.
##   AVISO        -> llegó junto al perro pero NO ataca todavía: espera "tiempo_reaccion".
##                   Es la ventana para ladrar (o alejarse) y hacerlo huir.
##   ATACANDO     -> screamer + daño al alma, y desaparece.
##   SALIENDO     -> espantado: se desvanece y desaparece.

enum Estado { ERRANTE, PERSIGUIENDO, AVISO, ATACANDO, SALIENDO }

const Config = preload("res://Escenas/config_juego.gd")

# ============================================================
#  PERSECUCIÓN
# ============================================================
@export_group("Persecución")
@export var distancia_aparicion: float = 10.0
@export var duracion_rampup_min: float = 10.0
@export var duracion_rampup_max: float = 18.0
@export var velocidad_inicial: float = 2.5
@export var velocidad_final: float = 9.0
@export var gravedad: float = 9.8
## Si el fantasma camina de espaldas, pon 180 aquí.
@export var ajuste_rotacion_grados: float = 0.0

# ============================================================
#  AVISO Y TIEMPO DE REACCIÓN
# ============================================================
@export_group("Aviso y reacción")
## Desde esta distancia (m) la pantalla empieza a avisar y el fantasma se frena.
@export var distancia_aviso: float = 9.0
## Intensidad del efecto justo antes de llegar al perro (0 a 1).
@export_range(0.0, 1.0, 0.01) var intensidad_aviso_maxima: float = 0.8
## Intensidad del efecto durante la ventana de reacción (0 a 1).
@export_range(0.0, 1.0, 0.01) var intensidad_en_reaccion: float = 1.0
## Multiplicador de velocidad al llegar al perro (1 = no se frena).
@export_range(0.1, 1.0, 0.01) var factor_velocidad_en_aviso: float = 0.55
## Segundos que espera junto al perro antes de atacar. Ladra en este tiempo.
@export var tiempo_reaccion: float = 1.6
## Si el perro se aleja más de esta distancia durante el aviso, el fantasma sigue persiguiendo.
@export var permite_escapar_en_aviso: bool = true
@export var distancia_escape: float = 4.5
## Sonido que se oye al entrar en la fase de aviso (opcional).
@export var sonido_aviso: AudioStream = null
@export_range(-40.0, 12.0, 0.5) var volumen_sonido_aviso_db: float = 0.0

# ============================================================
#  ATAQUE
# ============================================================
@export_group("Ataque")
@export var distancia_ataque: float = 2.0
## Daño al alma del perro. -1 = usar el valor del perro (dano_alma_por_fantasma).
@export var dano_alma: float = -1.0
@export var duracion_screamer: float = 0.6
@export var imagen_screamer: Texture2D = null
@export var sonido_screamer: AudioStream = null

# ============================================================
#  DESAPARICIÓN
# ============================================================
@export_group("Despawn")
@export var distancia_maxima_perdido: float = 80.0
## Segundos que tarda en desvanecerse cuando lo espantan.
@export var duracion_desvanecer: float = 0.45

# ============================================================
#  APARIENCIA
# ============================================================
@export_group("Apariencia")
## 0 = sólido, 1 = invisible. Un valor de 0.25 a 0.4 lo deja algo translúcido.
@export_range(0.0, 0.95, 0.01) var transparencia: float = 0.3
## Cuánto "respira" la transparencia (efecto fantasmal). 0 = fija.
@export_range(0.0, 0.5, 0.01) var oscilacion_transparencia: float = 0.06
@export var velocidad_oscilacion: float = 1.6
@export var sin_sombra: bool = true

# ============================================================
#  FANTASMA ERRANTE (aparece aleatoriamente por el mapa)
# ============================================================
@export_group("Errante")
## Lo activa ControlFantasmas al crear fantasmas aleatorios. También puedes marcarlo a mano.
@export var modo_errante: bool = false
## Distancia (m) a la que detecta al perro caminando normal.
@export var radio_deteccion: float = 14.0
## Multiplicador del radio si el perro va en sigilo (Ctrl). 0.3 = casi no te ve.
@export_range(0.05, 1.0, 0.01) var factor_deteccion_sigilo: float = 0.3
## Multiplicador del radio si el perro corre (Shift): hace ruido.
@export_range(1.0, 3.0, 0.05) var factor_deteccion_correr: float = 1.5
@export var velocidad_errante: float = 1.3
## Radio (m) alrededor de su posición donde elige a dónde caminar.
@export var radio_deambular: float = 14.0
@export var pausa_min: float = 1.5
@export var pausa_max: float = 4.0
## Si el perro va en sigilo y está más lejos que esto, el fantasma puede perderle el rastro.
@export var pierde_rastro_con_sigilo: bool = true
@export var distancia_pierde_rastro: float = 12.0
@export var tiempo_pierde_rastro: float = 3.0

# ============================================================
#  ESTADO INTERNO
# ============================================================
var estado: int = Estado.PERSIGUIENDO
var perro: CharacterBody3D = null
var atacando: bool = false
var aparecido: bool = false
var tiempo_desde_aparicion: float = 0.0
var duracion_rampup_actual: float = 14.0

var modelo: Node3D = null
var _mallas: Array[GeometryInstance3D] = []
var _t_aviso: float = 0.0
var _t_sin_rastro: float = 0.0
var _pausa: float = 0.0
var _destino_errante: Vector3 = Vector3.ZERO
var _t_caminando: float = 0.0
var _fade: float = 0.0
var _tiempo_vida: float = 0.0
var _alerta: Node = null
var _t_buscar_alerta: float = 0.0
var _audio_aviso: AudioStreamPlayer3D = null


# ============================================================
#  READY
# ============================================================
func _ready() -> void:
	add_to_group("fantasmas")
	if modo_errante:
		add_to_group("fantasmas_errantes")
	_tiempo_vida = randf() * 10.0
	_encontrar_modelo()
	_recolectar_mallas(self)
	_aplicar_apariencia()
	duracion_rampup_actual = randf_range(duracion_rampup_min, duracion_rampup_max)

	if modo_errante:
		estado = Estado.ERRANTE
		_elegir_destino_errante()
		aparecido = true
	else:
		estado = Estado.PERSIGUIENDO

	_buscar_perro()
	# Esperamos un frame para tener al perro
	await get_tree().process_frame
	_buscar_perro()

	if not modo_errante:
		_aparecer_cerca_del_perro()


func _buscar_perro() -> void:
	if perro and is_instance_valid(perro):
		return
	var perros: Array = get_tree().get_nodes_in_group("perro")
	if perros.size() > 0:
		perro = perros[0]


func _encontrar_modelo() -> void:
	modelo = get_node_or_null("Modelo") as Node3D
	if modelo:
		return
	# Los f1..f5 no tienen un nodo "Modelo": usamos el primer hijo 3D que no sea colisión.
	for hijo in get_children():
		if hijo is Node3D and not (hijo is CollisionShape3D):
			modelo = hijo
			return


func _recolectar_mallas(nodo: Node) -> void:
	for hijo in nodo.get_children():
		if hijo is GeometryInstance3D:
			_mallas.append(hijo)
		_recolectar_mallas(hijo)


func _aplicar_apariencia() -> void:
	for malla in _mallas:
		if not is_instance_valid(malla):
			continue
		malla.transparency = clampf(transparencia, 0.0, 0.95)
		if sin_sombra:
			malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _actualizar_transparencia() -> void:
	var valor: float = transparencia
	if oscilacion_transparencia > 0.0:
		valor += sin(_tiempo_vida * velocidad_oscilacion) * oscilacion_transparencia
	valor = lerpf(clampf(valor, 0.0, 0.95), 1.0, _fade)
	for malla in _mallas:
		if is_instance_valid(malla):
			malla.transparency = valor


func _process(delta: float) -> void:
	_tiempo_vida += delta
	if oscilacion_transparencia > 0.0 or _fade > 0.0:
		_actualizar_transparencia()


# ============================================================
#  PHYSICS
# ============================================================
func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravedad * delta

	if estado == Estado.ATACANDO or estado == Estado.SALIENDO:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	_buscar_perro()
	if perro == null or not is_instance_valid(perro):
		move_and_slide()
		return

	# Despawn si está muy lejos
	var dist_3d: float = global_position.distance_to(perro.global_position)
	if dist_3d > distancia_maxima_perdido:
		queue_free()
		return

	var hacia: Vector3 = perro.global_position - global_position
	hacia.y = 0.0
	var dist: float = hacia.length()

	match estado:
		Estado.ERRANTE:
			_procesar_errante(delta, dist)
		Estado.PERSIGUIENDO:
			_procesar_persecucion(delta, hacia, dist)
		Estado.AVISO:
			_procesar_aviso(delta, dist)


# ============================================================
#  ERRANTE
# ============================================================
func _radio_deteccion_actual() -> float:
	var radio: float = radio_deteccion * Config.mult_deteccion
	if perro:
		if _perro_en_sigilo():
			radio *= factor_deteccion_sigilo
		elif bool(perro.get("esta_corriendo")):
			radio *= factor_deteccion_correr
	return radio


func _perro_en_sigilo() -> bool:
	return perro != null and bool(perro.get("esta_en_sigilo"))


func _procesar_errante(delta: float, dist: float) -> void:
	# ¿Detecta al perro?
	if dist <= _radio_deteccion_actual():
		_empezar_persecucion()
		return

	if _pausa > 0.0:
		_pausa -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	var hacia_destino: Vector3 = _destino_errante - global_position
	hacia_destino.y = 0.0
	_t_caminando += delta
	if hacia_destino.length() < 1.2 or _t_caminando > 14.0:
		_pausa = randf_range(pausa_min, pausa_max)
		_elegir_destino_errante()
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	var dir: Vector3 = hacia_destino.normalized()
	velocity.x = dir.x * velocidad_errante
	velocity.z = dir.z * velocidad_errante
	_mirar_hacia(global_position + dir)
	move_and_slide()


func _elegir_destino_errante() -> void:
	var angulo: float = randf() * TAU
	var distancia: float = randf_range(radio_deambular * 0.4, radio_deambular)
	_destino_errante = global_position + Vector3(cos(angulo), 0.0, sin(angulo)) * distancia
	_t_caminando = 0.0


func _empezar_persecucion() -> void:
	estado = Estado.PERSIGUIENDO
	tiempo_desde_aparicion = 0.0
	_t_sin_rastro = 0.0
	duracion_rampup_actual = randf_range(duracion_rampup_min, duracion_rampup_max)


func _perder_rastro() -> void:
	estado = Estado.ERRANTE
	_t_sin_rastro = 0.0
	tiempo_desde_aparicion = 0.0
	_pausa = randf_range(pausa_min, pausa_max)
	_elegir_destino_errante()


# ============================================================
#  PERSECUCIÓN
# ============================================================
func _procesar_persecucion(delta: float, hacia: Vector3, dist: float) -> void:
	# ¿Le pierde el rastro si el perro va en sigilo y está lejos?
	if pierde_rastro_con_sigilo and _perro_en_sigilo() and dist > distancia_pierde_rastro:
		_t_sin_rastro += delta
		if _t_sin_rastro >= tiempo_pierde_rastro:
			_perder_rastro()
			return
	else:
		_t_sin_rastro = maxf(0.0, _t_sin_rastro - delta * 2.0)

	_mirar_hacia(perro.global_position)

	tiempo_desde_aparicion += delta
	var t: float = clampf(tiempo_desde_aparicion / maxf(0.01, duracion_rampup_actual), 0.0, 1.0)
	var velocidad_actual: float = lerpf(velocidad_inicial, velocidad_final, t) * Config.mult_velocidad_enemigos

	# Cercanía: 0 lejos (>= distancia_aviso) ... 1 al llegar a distancia_ataque
	var cercania: float = 0.0
	if distancia_aviso > distancia_ataque:
		cercania = clampf(inverse_lerp(distancia_aviso, distancia_ataque, dist), 0.0, 1.0)
	_reportar_alerta(cercania * intensidad_aviso_maxima)
	velocidad_actual *= lerpf(1.0, factor_velocidad_en_aviso, cercania)

	if dist <= distancia_ataque:
		_iniciar_aviso()
		return

	var dir: Vector3 = hacia.normalized()
	velocity.x = dir.x * velocidad_actual
	velocity.z = dir.z * velocidad_actual
	move_and_slide()


# ============================================================
#  AVISO (ventana de reacción)
# ============================================================
func _iniciar_aviso() -> void:
	estado = Estado.AVISO
	_t_aviso = 0.0
	velocity.x = 0.0
	velocity.z = 0.0
	if sonido_aviso:
		if _audio_aviso == null:
			_audio_aviso = AudioStreamPlayer3D.new()
			_audio_aviso.name = "AudioAviso"
			add_child(_audio_aviso)
		_audio_aviso.stream = sonido_aviso
		_audio_aviso.volume_db = volumen_sonido_aviso_db
		_audio_aviso.play()


func _procesar_aviso(delta: float, dist: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_reportar_alerta(intensidad_en_reaccion)
	_mirar_hacia(perro.global_position)

	if permite_escapar_en_aviso and dist > distancia_escape:
		# El perro se alejó a tiempo: sigue la persecución
		estado = Estado.PERSIGUIENDO
		return

	_t_aviso += delta
	if _t_aviso >= tiempo_reaccion * Config.mult_reaccion:
		_atacar()
		return
	move_and_slide()


# ============================================================
#  APARICIÓN (fantasmas atacantes)
# ============================================================
func _aparecer_cerca_del_perro() -> void:
	if not perro:
		return

	var angulo: float = randf() * TAU
	var offset: Vector3 = Vector3(cos(angulo), 0.0, sin(angulo)) * distancia_aparicion
	var nueva_pos: Vector3 = perro.global_position + offset

	# Ajustar al suelo si podemos
	var space_state: PhysicsDirectSpaceState3D = perro.get_world_3d().direct_space_state
	if space_state:
		var origen: Vector3 = nueva_pos + Vector3(0, 30.0, 0)
		var destino: Vector3 = nueva_pos + Vector3(0, -50.0, 0)
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origen, destino)
		query.collision_mask = 1
		var resultado: Dictionary = space_state.intersect_ray(query)
		if resultado.has("position"):
			nueva_pos = resultado.position + Vector3(0, 0.5, 0)

	global_position = nueva_pos
	aparecido = true
	tiempo_desde_aparicion = 0.0


# ============================================================
#  MIRAR
# ============================================================
func _mirar_hacia(objetivo_pos: Vector3) -> void:
	if not modelo:
		return
	var direccion: Vector3 = objetivo_pos - modelo.global_position
	direccion.y = 0.0
	if direccion.length() < 0.1:
		return
	direccion = direccion.normalized()
	# El modelo (Mixamo) mira hacia su +Z local: lo giramos hacia el objetivo
	modelo.rotation.y = atan2(direccion.x, direccion.z) + deg_to_rad(ajuste_rotacion_grados)


# ============================================================
#  ALERTA EN PANTALLA
# ============================================================
func _reportar_alerta(valor: float) -> void:
	if valor <= 0.001:
		return
	if _alerta == null or not is_instance_valid(_alerta):
		_t_buscar_alerta -= get_physics_process_delta_time()
		if _t_buscar_alerta > 0.0:
			return
		_t_buscar_alerta = 2.0
		_alerta = get_tree().get_first_node_in_group("alerta_peligro")
		if _alerta == null:
			return
	_alerta.reportar(get_instance_id(), valor)


# ============================================================
#  ATAQUE — SCREAMER CON IMAGEN
# ============================================================
func _atacar() -> void:
	if estado == Estado.ATACANDO or estado == Estado.SALIENDO:
		return
	estado = Estado.ATACANDO
	atacando = true

	# Sacudir cámara
	var camara: Camera3D = null
	if perro:
		camara = perro.get_node_or_null("Camera3D") as Camera3D
	_sacudir_camara(camara)

	# Daño al alma
	if perro:
		if dano_alma >= 0.0 and perro.has_method("reducir_alma"):
			perro.call("reducir_alma", dano_alma)
		elif perro.has_method("reducir_alma_por_fantasma"):
			perro.call("reducir_alma_por_fantasma")

	# Screamer con imagen (usando el nivel)
	var nivel: Node = get_tree().current_scene
	if nivel and nivel.has_method("ejecutar_screamer_fantasma"):
		await nivel.ejecutar_screamer_fantasma(imagen_screamer, sonido_screamer, duracion_screamer)
	else:
		await get_tree().create_timer(duracion_screamer).timeout

	queue_free()


func _sacudir_camara(camara: Camera3D) -> void:
	if not camara:
		return
	var rot_original: Vector3 = camara.rotation
	var tween: Tween = create_tween()
	for i in range(5):
		var offset: Vector3 = Vector3(randf_range(-0.06, 0.06), randf_range(-0.06, 0.06), 0.0)
		tween.tween_property(camara, "rotation", rot_original + offset, 0.04)
	tween.tween_property(camara, "rotation", rot_original, 0.06)


# ============================================================
#  ESPANTAR (lo llama el ladrido / aullido del perro)
# ============================================================
func espantar() -> void:
	if estado == Estado.ATACANDO or estado == Estado.SALIENDO:
		return
	estado = Estado.SALIENDO
	collision_layer = 0
	collision_mask = 0
	var tween: Tween = create_tween()
	tween.tween_method(_fijar_fade, 0.0, 1.0, maxf(0.05, duracion_desvanecer))
	tween.tween_callback(queue_free)


func _fijar_fade(valor: float) -> void:
	_fade = valor
	_actualizar_transparencia()
