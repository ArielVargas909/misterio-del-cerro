extends StaticBody3D

@export var ruta_escena: String = "res://objetos/ModelosProps/ModelosProps/linterna.tscn"
@onready var haz_luz: SpotLight3D = $Haz

var encendida: bool = false

func _ready() -> void:
	if not is_in_group("recogibles"):
		add_to_group("recogibles")
	
	# --- Capa 4 (bit 3) = Recogibles ---
	collision_layer = 4
	# --- Solo colisiona con el mundo (capa 1) ---
	collision_mask = 1
	
	if haz_luz:
		haz_luz.visible = false
		haz_luz.light_energy = 0.0

func toggle_luz() -> void:
	encendida = not encendida
	if haz_luz:
		haz_luz.visible = encendida
		haz_luz.light_energy = 4.0 if encendida else 0.0
		print(">>> ¡Linterna interna cambiada a: ", encendida, "!")

func esta_encendida() -> bool:
	return encendida
