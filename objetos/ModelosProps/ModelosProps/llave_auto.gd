extends StaticBody3D

@export var ruta_escena: String = "res://objetos/ModelosProps/ModelosProps/llave_auto.tscn"

func _ready() -> void:
	if not is_in_group("recogibles"):
		add_to_group("recogibles")
	
	# --- Capa 4 (bit 3) = Recogibles ---
	# El RayCast de los jugadores la detectará.
	collision_layer = 4
	
	# --- Máscara: solo colisiona con el mundo (capa 1) ---
	# NO colisiona con jugadores, enemigos ni otros recogibles.
	collision_mask = 1
