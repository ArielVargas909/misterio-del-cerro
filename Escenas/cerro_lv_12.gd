extends Node3D

@onready var sonido_susto: AudioStreamPlayer = get_node_or_null("SonidoSusto")
@onready var grito_prota: AudioStreamPlayer = get_node_or_null("GritoProta")
@onready var imagen_screamer: TextureRect = get_node_or_null("EfectosGlobales/TextureRect")
@onready var etiqueta_contexto: Label = get_node_or_null("EfectosGlobales/TextoContexto") if get_node_or_null("EfectosGlobales/TextoContexto") else get_node_or_null("CanvasLayer/Label")

# --- Referencias UI ---
@onready var barra_estamina: Control = get_node_or_null("CanvasLayer/BarraEstamina")
@onready var barra_alma: Control = get_node_or_null("CanvasLayer/BarraAlma")
@onready var barra_inventario: Control = get_node_or_null("CanvasLayer/BarraInven") if get_node_or_null("CanvasLayer/BarraInven") else get_node_or_null("CanvasLayer/BarraInventario")
@onready var etiqueta_tiempo: Control = get_node_or_null("CanvasLayer/EtiquetaTiempo")
@onready var vision_nocturna: Control = get_node_or_null("CanvasLayer/VisionNocturna")
@onready var barra_energia_perro: Control = get_node_or_null("CanvasLayer/EnergiaPerro")

# --- Banderas de visibilidad controladas por los jugadores ---
var alma_visible_activa: bool = false
var energia_perro_visible_activa: bool = false
var secuencia_en_curso: bool = false

# --- Estado guardado de la visión nocturna ---
var _vision_nocturna_guardada: bool = false

# Listas configurables desde el Inspector
@export var secuencia_screamer: Array[Texture2D] = []
@export_multiline var textos_secuencia: Array[String] = [] 
@export var tiempo_por_imagen: float = 0.8

@export var secuencia_yatiri: Array[Texture2D] = []
@export_multiline var textos_yatiri_secuencia: Array[String] = []

@export var textura_screamer_rapido: Texture2D

# =====================================================================
#  AUDIO DEL MAPA (todo configurable desde el Inspector)
# =====================================================================
@export_group("Audio: música de fondo")
## Música que suena SIEMPRE en el mapa, en bucle.
@export var musica_fondo: AudioStream = null
@export_range(-60.0, 12.0, 0.5) var volumen_musica_fondo_db: float = -12.0
## Segundos de entrada suave al empezar el mapa.
@export var fade_in_musica_fondo: float = 3.0
@export var musica_fondo_activa: bool = true

@export_group("Audio: suspenso")
## Suena después de que el Ñaqpa ataca al humano y se detiene cuando llega con el Yatiri.
@export var audio_suspenso: AudioStream = null
@export_range(-60.0, 12.0, 0.5) var volumen_suspenso_db: float = -6.0
@export var fade_in_suspenso: float = 2.0
@export var fade_out_suspenso: float = 3.0
## Cuánto baja la música de fondo mientras suena el suspenso (0 = no baja).
@export_range(0.0, 60.0, 0.5) var bajar_fondo_en_suspenso_db: float = 12.0

@export_group("Audio: sonidos de ambiente")
## Sonidos que salen de vez en cuando (viento, aves, ramas...). Se elige uno al azar cada vez.
@export var sonidos_ambiente: Array[AudioStream] = []
@export_range(-60.0, 12.0, 0.5) var volumen_ambiente_db: float = -14.0
## Segundos de espera aleatoria entre un sonido y el siguiente.
@export var ambiente_intervalo_min: float = 8.0
@export var ambiente_intervalo_max: float = 25.0
## Variación aleatoria de tono (0 = siempre igual).
@export_range(0.0, 0.5, 0.01) var ambiente_variacion_tono: float = 0.08
@export var ambiente_activo: bool = true

# =====================================================================
#  OBJETOS QUE EL PERRO PUEDE TOMAR
# =====================================================================
@export_group("Fin de partida")
## Si el alma del perro llega a cero, se muestra la pantalla de derrota. Desmárcalo para no perder nunca.
@export var derrota_activada: bool = true

@export_group("Objetos del perro")
## Si está activo, el perro solo puede tomar los objetos que estén dentro de la casa indicada.
@export var restringir_objetos_del_perro: bool = true
## Casa donde están la mochila y la cartera (arrastra aquí el nodo Casa2).
@export var casa_objetos_perro: Node3D = null
## Distancia (m) desde el centro de esa casa a la que un objeto cuenta como "de la casa".
@export var radio_casa_objetos: float = 9.0
@export_multiline var texto_objeto_no_es_de_casa: String = "*(Eso no es lo que busco... lo mío está en la casa del cerro.)*"
@export var duracion_texto_objeto: float = 3.0

var _musica_fondo_player: AudioStreamPlayer = null
var _suspenso_player: AudioStreamPlayer = null
var _ambiente_player: AudioStreamPlayer = null
var _t_ambiente: float = 0.0
var _suspenso_activo: bool = false
var _tween_fondo: Tween = null
var _tween_suspenso: Tween = null

func _ready() -> void:
	if imagen_screamer:
		imagen_screamer.visible = false
	if etiqueta_contexto:
		etiqueta_contexto.text = ""
	if barra_alma:
		barra_alma.visible = false
	if barra_energia_perro:
		barra_energia_perro.visible = false
	if casa_objetos_perro == null:
		casa_objetos_perro = get_node_or_null("Casa2") as Node3D
	_iniciar_audio_mapa()
	call_deferred("emitir_evento", "inicio_juego")

# =====================================================================
#  EVENTOS DEL JUEGO (las guías escuchan estos eventos)
# =====================================================================
func emitir_evento(nombre: String) -> void:
	print("[Mapa] Evento: ", nombre)
	get_tree().call_group("guias_objetivo", "recibir_evento", nombre)
	get_tree().call_group("escuchas_eventos", "recibir_evento", nombre)

func mision_yatiri_completada() -> void:
	# El ajayu ya está a salvo: deja de desvanecerse
	get_tree().call_group("perro", "detener_cuenta_alma")
	emitir_evento("mision_completa")
	print("[Mapa] Misión del Yatiri completada.")
	var pantalla: Node = get_tree().get_first_node_in_group("pantalla_final")
	if pantalla and pantalla.has_method("mostrar_victoria"):
		pantalla.mostrar_victoria()

## Fin de partida por derrota. motivo: "alma" o "tiempo".
func mostrar_derrota(motivo: String = "alma") -> void:
	if not derrota_activada:
		return
	var pantalla: Node = get_tree().get_first_node_in_group("pantalla_final")
	if pantalla and pantalla.has_method("mostrar_derrota"):
		pantalla.mostrar_derrota(motivo)

# =====================================================================
#  OBJETOS DEL PERRO
# =====================================================================
## El perro pregunta aquí si puede tomar un objeto.
func puede_recogerse(objeto: Node3D, _quien: Node) -> bool:
	if not restringir_objetos_del_perro:
		return true
	# Lo que el propio perro soltó siempre se puede volver a tomar
	if objeto.has_meta("soltado_por_jugador"):
		return true
	if casa_objetos_perro == null or not is_instance_valid(casa_objetos_perro):
		return true
	if objeto.global_position.distance_to(casa_objetos_perro.global_position) <= radio_casa_objetos:
		emitir_evento("objeto_recogido")
		return true
	var etiqueta: Label = etiqueta_contexto
	if etiqueta:
		etiqueta.text = texto_objeto_no_es_de_casa
		_limpiar_texto_tras(texto_objeto_no_es_de_casa, duracion_texto_objeto)
	return false

func _limpiar_texto_tras(texto: String, segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout
	if etiqueta_contexto and etiqueta_contexto.text == texto:
		etiqueta_contexto.text = ""

# =====================================================================
#  AUDIO DEL MAPA
# =====================================================================
func _iniciar_audio_mapa() -> void:
	_musica_fondo_player = AudioStreamPlayer.new()
	_musica_fondo_player.name = "MusicaFondo"
	_musica_fondo_player.finished.connect(_al_terminar_musica_fondo)
	add_child(_musica_fondo_player)

	_suspenso_player = AudioStreamPlayer.new()
	_suspenso_player.name = "Suspenso"
	_suspenso_player.finished.connect(_al_terminar_suspenso)
	add_child(_suspenso_player)

	_ambiente_player = AudioStreamPlayer.new()
	_ambiente_player.name = "Ambiente"
	add_child(_ambiente_player)

	_t_ambiente = randf_range(ambiente_intervalo_min, ambiente_intervalo_max)

	if musica_fondo and musica_fondo_activa:
		_musica_fondo_player.stream = musica_fondo
		_musica_fondo_player.volume_db = -60.0 if fade_in_musica_fondo > 0.0 else volumen_musica_fondo_db
		_musica_fondo_player.play()
		if fade_in_musica_fondo > 0.0:
			_tween_fondo = create_tween()
			_tween_fondo.tween_property(_musica_fondo_player, "volume_db", volumen_musica_fondo_db, fade_in_musica_fondo)

func _al_terminar_musica_fondo() -> void:
	# Bucle: al terminar vuelve a empezar
	if musica_fondo and musica_fondo_activa and _musica_fondo_player:
		_musica_fondo_player.play()

func _al_terminar_suspenso() -> void:
	if _suspenso_activo and _suspenso_player:
		_suspenso_player.play()

## Empieza la música de suspenso (la llama el Ñaqpa tras atacar al humano).
func iniciar_suspenso() -> void:
	if _suspenso_activo or audio_suspenso == null:
		return
	_suspenso_activo = true
	_suspenso_player.stream = audio_suspenso
	_suspenso_player.volume_db = -60.0 if fade_in_suspenso > 0.0 else volumen_suspenso_db
	_suspenso_player.play()
	if _tween_suspenso:
		_tween_suspenso.kill()
	_tween_suspenso = create_tween()
	if fade_in_suspenso > 0.0:
		_tween_suspenso.tween_property(_suspenso_player, "volume_db", volumen_suspenso_db, fade_in_suspenso)
	if bajar_fondo_en_suspenso_db > 0.0 and musica_fondo and _musica_fondo_player:
		if _tween_fondo:
			_tween_fondo.kill()
		_tween_fondo = create_tween()
		_tween_fondo.tween_property(_musica_fondo_player, "volume_db",
			volumen_musica_fondo_db - bajar_fondo_en_suspenso_db, fade_in_suspenso)

## Detiene el suspenso (lo llama el Yatiri cuando el humano llega).
func detener_suspenso() -> void:
	if not _suspenso_activo:
		return
	_suspenso_activo = false
	if _tween_suspenso:
		_tween_suspenso.kill()
	_tween_suspenso = create_tween()
	_tween_suspenso.tween_property(_suspenso_player, "volume_db", -60.0, maxf(0.05, fade_out_suspenso))
	_tween_suspenso.tween_callback(_suspenso_player.stop)
	if musica_fondo and _musica_fondo_player:
		if _tween_fondo:
			_tween_fondo.kill()
		_tween_fondo = create_tween()
		_tween_fondo.tween_property(_musica_fondo_player, "volume_db",
			volumen_musica_fondo_db, maxf(0.05, fade_out_suspenso))

func _process(delta: float) -> void:
	if not ambiente_activo or sonidos_ambiente.is_empty() or _ambiente_player == null:
		return
	if _ambiente_player.playing:
		return
	_t_ambiente -= delta
	if _t_ambiente > 0.0:
		return
	_t_ambiente = randf_range(ambiente_intervalo_min, maxf(ambiente_intervalo_min, ambiente_intervalo_max))
	var sonido: AudioStream = sonidos_ambiente.pick_random()
	if sonido == null:
		return
	_ambiente_player.stream = sonido
	_ambiente_player.volume_db = volumen_ambiente_db
	_ambiente_player.pitch_scale = 1.0 + randf_range(-ambiente_variacion_tono, ambiente_variacion_tono)
	_ambiente_player.play()

# =====================================================================
#  FUNCIONES PÚBLICAS
# =====================================================================
func set_alma_visible(activar: bool) -> void:
	alma_visible_activa = activar
	if not secuencia_en_curso and barra_alma:
		barra_alma.visible = activar

func set_energia_perro_visible(activar: bool) -> void:
	energia_perro_visible_activa = activar
	if not secuencia_en_curso and barra_energia_perro:
		barra_energia_perro.visible = activar

# =====================================================================
#  MOSTRAR / OCULTAR TODA LA INTERFAZ
# =====================================================================
func ocultar_interfaz_juego() -> void:
	secuencia_en_curso = true
	
	# ✅ Guardamos el estado actual de la visión nocturna para restaurarlo después
	if vision_nocturna:
		_vision_nocturna_guardada = vision_nocturna.visible
		vision_nocturna.visible = false
	
	if barra_estamina: barra_estamina.visible = false
	if barra_alma: barra_alma.visible = false
	if barra_inventario: barra_inventario.visible = false
	if etiqueta_tiempo: etiqueta_tiempo.visible = false
	if barra_energia_perro: barra_energia_perro.visible = false

func mostrar_interfaz_juego() -> void:
	secuencia_en_curso = false
	
	if barra_estamina: barra_estamina.visible = true
	if barra_alma: barra_alma.visible = alma_visible_activa
	if barra_inventario: barra_inventario.visible = true
	# etiqueta_tiempo: la controla el JugadorH frame a frame si está debilitado
	if etiqueta_tiempo: etiqueta_tiempo.visible = false
	# ✅ Restauramos la visión nocturna al estado previo
	if vision_nocturna: vision_nocturna.visible = _vision_nocturna_guardada
	if barra_energia_perro: barra_energia_perro.visible = energia_perro_visible_activa

# =====================================================================
#  SCREAMER NORMAL
# =====================================================================
func ejecutar_screamer() -> void:
	ocultar_interfaz_juego()

	if imagen_screamer:
		imagen_screamer.visible = true
		imagen_screamer.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	if sonido_susto:
		sonido_susto.play()
	
	await get_tree().create_timer(tiempo_por_imagen).timeout
	
	var total_pasos = max(secuencia_screamer.size(), textos_secuencia.size())
	
	for i in range(total_pasos):
		if i < secuencia_screamer.size() and secuencia_screamer[i]:
			imagen_screamer.texture = secuencia_screamer[i]
		
		if i < textos_secuencia.size() and etiqueta_contexto:
			etiqueta_contexto.text = textos_secuencia[i]
		
		if i == 1:
			if grito_prota:
				grito_prota.play()
		
		await get_tree().create_timer(tiempo_por_imagen).timeout
	
	await get_tree().create_timer(1.0).timeout
	
	if imagen_screamer:
		imagen_screamer.visible = false
	if etiqueta_contexto:
		etiqueta_contexto.text = ""
		
	mostrar_interfaz_juego()
	print("Screamer finalizado y UI restaurada.")

# =====================================================================
#  SECUENCIA YATIRI
# =====================================================================
func ejecutar_secuencia_yatiri() -> void:
	ocultar_interfaz_juego()

	var img_yatiri = get_node_or_null("EfectosGlobales/TextureRect")
	if not img_yatiri:
		img_yatiri = imagen_screamer
		
	if img_yatiri:
		img_yatiri.visible = true
		img_yatiri.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	var total_pasos = max(secuencia_yatiri.size(), textos_yatiri_secuencia.size())
	
	for i in range(total_pasos):
		if i < secuencia_yatiri.size() and secuencia_yatiri[i] and img_yatiri:
			img_yatiri.texture = secuencia_yatiri[i]
		
		if i < textos_yatiri_secuencia.size() and etiqueta_contexto:
			etiqueta_contexto.text = textos_yatiri_secuencia[i]
		
		await get_tree().create_timer(2.5).timeout
	
	if img_yatiri:
		img_yatiri.visible = false
	if etiqueta_contexto:
		etiqueta_contexto.text = ""
		
	mostrar_interfaz_juego()
	print("Secuencia del Yatiri finalizada y UI restaurada.")

# =====================================================================
#  SCREAMER RÁPIDO
# =====================================================================
func ejecutar_screamer_rapido() -> void:
	ocultar_interfaz_juego()

	var screamer_imagen = get_node_or_null("EfectosGlobales/TextureRect")
	var audio_susto_rapido = get_node_or_null("SonidoSusto")
	
	if screamer_imagen:
		if textura_screamer_rapido:
			screamer_imagen.texture = textura_screamer_rapido
			
		screamer_imagen.visible = true
		screamer_imagen.set_anchors_preset(Control.PRESET_FULL_RECT)
		
	if audio_susto_rapido:
		audio_susto_rapido.play()
		
	await get_tree().create_timer(0.4).timeout
	
	if screamer_imagen:
		screamer_imagen.visible = false
		
	mostrar_interfaz_juego()
	print("Screamer rápido finalizado y UI restaurada.")
# =====================================================================
#  SCREAMER DE FANTASMA (imagen personalizada por fantasma)
# =====================================================================
func ejecutar_screamer_fantasma(imagen: Texture2D, sonido: AudioStream, duracion: float = 0.6) -> void:
	ocultar_interfaz_juego()
	
	# Mostrar la imagen a pantalla completa
	if imagen_screamer and imagen:
		imagen_screamer.texture = imagen
		imagen_screamer.visible = true
		imagen_screamer.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Reproducir el sonido
	if sonido_susto and sonido:
		sonido_susto.stream = sonido
		sonido_susto.play()
	
	await get_tree().create_timer(duracion).timeout
	
	# Ocultar imagen al terminar
	if imagen_screamer:
		imagen_screamer.visible = false
	
	mostrar_interfaz_juego()
	print("👻 Screamer de fantasma finalizado.")
