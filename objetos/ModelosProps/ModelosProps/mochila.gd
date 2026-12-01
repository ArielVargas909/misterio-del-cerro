extends Area3D

@export var ruta_escena: String = "res://objetos/ModelosProps/ModelosProps/mochila.tscn"

func _ready() -> void:
	if not is_in_group("recogibles"):
		add_to_group("recogibles")
	
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	monitorable = true
