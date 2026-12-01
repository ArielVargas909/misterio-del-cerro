extends Area3D

@export var es_pozo_cercano: bool = false # Márcalo en el Inspector si es el pozo que está cerca
@onready var etiqueta_subtitulos: Label = get_node_or_null("../CanvasLayer/Label")
@onready var naqpa: CharacterBody3D = get_node_or_null("../Naqpa") 

var ya_fue_revisado: bool = false

func _ready() -> void:
	# Conectamos la señal de entrada al área mediante código por seguridad
	if not is_connected("body_entered", _on_body_entered):
		body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	# Verificamos que sea el jugador humano el que se acerca
	if body.name != "JugadorH" or ya_fue_revisado:
		return
	
	if es_pozo_cercano:
		ya_fue_revisado = true
		if etiqueta_subtitulos:
			etiqueta_subtitulos.text = "*(El pozo está completamente seco... Tendrás que buscar el otro que está más alejado en el cerro.)*"
			_borrar_subtitulo_tras(5.0)
	else:
		# ¡Llegamos al pozo lejano!
		ya_fue_revisado = true
		if etiqueta_subtitulos:
			etiqueta_subtitulos.text = "*(Aquí hay agua... Has cumplido tu objetivo.)*"
			_borrar_subtitulo_tras(5.0)
		
		# Activamos al Ñaqpa al llegar al pozo correcto
		if naqpa and naqpa.has_method("activar_naqpa"):
			naqpa.call("activar_naqpa")

func _borrar_subtitulo_tras(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout
	if etiqueta_subtitulos:
		etiqueta_subtitulos.text = ""
