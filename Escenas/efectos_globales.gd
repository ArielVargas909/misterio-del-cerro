extends CanvasLayer

@onready var sonido_susto: AudioStreamPlayer = get_node_or_null("SonidoSusto")
@onready var grito_prota: AudioStreamPlayer = get_node_or_null("GritoProta")
@onready var imagen_screamer: TextureRect = get_node_or_null("TextureRect")
@onready var etiqueta_contexto: Label = get_node_or_null("TextoContexto") if get_node_or_null("TextoContexto") else get_node_or_null("Label")

# Listas configurables desde el Inspector de Godot
@export var secuencia_screamer: Array[Texture2D] = []
@export_multiline var textos_secuencia: Array[String] = [] 
@export var tiempo_por_imagen: float = 0.8 # Tiempo que dura cada imagen en pantalla

# Variable para guardar la textura original del TextureRect al iniciar
var textura_original: Texture2D = null

func _ready() -> void:
	if imagen_screamer:
		textura_original = imagen_screamer.texture # Guardamos la imagen base
		imagen_screamer.visible = false
	if etiqueta_contexto:
		etiqueta_contexto.text = ""

# 1. Secuencia completa larga (para el primer encuentro del humano)
func ejecutar_screamer() -> void:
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
		if textura_original:
			imagen_screamer.texture = textura_original # Restauramos la original al terminar
	if etiqueta_contexto:
		etiqueta_contexto.text = ""

# 2. Secuencia rápida y limpia (exclusiva para el perro o ataques repetidos)
func ejecutar_screamer_rapido() -> void:
	if imagen_screamer:
		# Forzamos a que use estrictamente la textura original del TextureRect y no las del array
		if textura_original:
			imagen_screamer.texture = textura_original
		
		imagen_screamer.visible = true
		imagen_screamer.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Reproduce el sonido de susto o el grito directamente
	if sonido_susto:
		sonido_susto.play()
	elif grito_prota:
		grito_prota.play()
	
	# Se muestra un instante rápido en pantalla y se oculta
	await get_tree().create_timer(0.6).timeout
	
	if imagen_screamer:
		imagen_screamer.visible = false
	if etiqueta_contexto:
		etiqueta_contexto.text = ""
