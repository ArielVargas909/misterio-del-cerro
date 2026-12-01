extends Node
## Crea los fantasmas del mapa:
##   - ATACANTES: aparecen cerca del perro cada cierto tiempo y lo persiguen.
##   - ERRANTES: deambulan aleatoriamente por el mapa; solo persiguen si detectan al perro
##               (el sigilo reduce mucho su radio de detección).

# ============================================================
#  FANTASMAS ATACANTES
# ============================================================
@export_group("Fantasmas")
@export var escenas_fantasmas: Array[PackedScene] = []
@export var max_fantasmas_cercanos: int = 4
@export var distancia_considera_cercano: float = 60.0

# ============================================================
#  APARICIÓN
# ============================================================
@export_group("Aparición")
@export var intervalo_min: float = 15.0
@export var intervalo_max: float = 20.0
@export var radio_min: float = 10.0
@export var radio_max: float = 10.0

# ============================================================
#  FANTASMAS ERRANTES (aleatorios por el mapa)
# ============================================================
@export_group("Fantasmas errantes")
@export var errantes_activos: bool = true
## Escenas usadas para los errantes. Si está vacío se usan las de "Fantasmas".
@export var escenas_errantes: Array[PackedScene] = []
## Máximo de errantes vivos a la vez (alrededor del perro).
@export var errantes_max: int = 6
## Cuántos aparecen de golpe cuando el perro entra en juego.
@export var errantes_cantidad_inicial: int = 4
## Distancia mínima/máxima (m) al perro a la que aparecen.
@export var errantes_radio_min: float = 25.0
@export var errantes_radio_max: float = 60.0
## Cada cuántos segundos se revisa si hace falta reponer uno.
@export var errantes_intervalo_reposicion: float = 5.0

# ============================================================
#  ESTADO
# ============================================================
var perro: CharacterBody3D = null
var pausado: bool = false
var _tiempo_siguiente_spawn: float = 0.0
var _t_errantes: float = 0.0
var _t_conteo: float = 0.0
var _cercanos: int = 0
var _errantes_iniciales_creados: bool = false


func _ready() -> void:
	add_to_group("control_fantasmas")
	if escenas_fantasmas.is_empty():
		printerr("[ControlFantasmas] No hay escenas de fantasmas asignadas.")
		return
	_tiempo_siguiente_spawn = randf_range(intervalo_min, intervalo_max)
	print("[ControlFantasmas] Iniciado. Esperando al perro...")


## Detiene la aparición de fantasmas (por ejemplo durante un diálogo).
func pausar() -> void:
	pausado = true


func reanudar() -> void:
	pausado = false


func _process(delta: float) -> void:
	if escenas_fantasmas.is_empty() or pausado:
		return
	if not perro or not is_instance_valid(perro):
		_buscar_perro()
		return
	if not perro.is_processing():
		return

	# Contamos fantasmas cercanos solo cada medio segundo (no cada frame)
	_t_conteo -= delta
	if _t_conteo <= 0.0:
		_t_conteo = 0.5
		_cercanos = 0
		for f in get_tree().get_nodes_in_group("fantasmas"):
			if is_instance_valid(f) and not f.is_in_group("fantasmas_errantes") \
					and f.global_position.distance_to(perro.global_position) <= distancia_considera_cercano:
				_cercanos += 1

	if _cercanos < max_fantasmas_cercanos:
		_tiempo_siguiente_spawn -= delta
		if _tiempo_siguiente_spawn <= 0.0:
			_spawnear_fantasma()
			_tiempo_siguiente_spawn = randf_range(intervalo_min, intervalo_max)

	if errantes_activos:
		_procesar_errantes(delta)


func _buscar_perro() -> void:
	var perros: Array = get_tree().get_nodes_in_group("perro")
	if perros.size() > 0:
		perro = perros[0]
		print("[ControlFantasmas] Perro detectado: ", perro.name)


# ============================================================
#  ATACANTES
# ============================================================
func _spawnear_fantasma() -> void:
	if escenas_fantasmas.is_empty():
		return

	var escena_elegida: PackedScene = escenas_fantasmas.pick_random()
	if not escena_elegida:
		return

	# Posición alrededor del perro, a la altura del perro
	var angulo: float = randf() * TAU
	var distancia: float = randf_range(radio_min, radio_max)
	var offset: Vector3 = Vector3(cos(angulo) * distancia, 0.0, sin(angulo) * distancia)
	var posicion_final: Vector3 = perro.global_position + offset + Vector3(0, 0.5, 0)

	var fantasma: Node3D = escena_elegida.instantiate()
	get_tree().current_scene.add_child(fantasma)
	fantasma.global_position = posicion_final
	print("👻 Fantasma apareció en: ", posicion_final)


# ============================================================
#  ERRANTES
# ============================================================
func _procesar_errantes(delta: float) -> void:
	if not _errantes_iniciales_creados:
		_errantes_iniciales_creados = true
		for i in range(errantes_cantidad_inicial):
			_spawnear_errante()
		return

	_t_errantes -= delta
	if _t_errantes > 0.0:
		return
	_t_errantes = errantes_intervalo_reposicion
	if get_tree().get_nodes_in_group("fantasmas_errantes").size() < errantes_max:
		_spawnear_errante()


func _spawnear_errante() -> void:
	var lista: Array[PackedScene] = escenas_errantes if not escenas_errantes.is_empty() else escenas_fantasmas
	if lista.is_empty():
		return
	var escena: PackedScene = lista.pick_random()
	if not escena:
		return

	# Buscamos un punto del suelo alrededor del perro
	var space_state: PhysicsDirectSpaceState3D = perro.get_world_3d().direct_space_state
	var punto: Vector3 = Vector3.ZERO
	var encontrado: bool = false
	for intento in range(6):
		var angulo: float = randf() * TAU
		var distancia: float = randf_range(errantes_radio_min, errantes_radio_max)
		var candidato: Vector3 = perro.global_position + Vector3(cos(angulo) * distancia, 0.0, sin(angulo) * distancia)
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			candidato + Vector3(0, 60.0, 0), candidato + Vector3(0, -120.0, 0))
		query.collision_mask = 1
		var resultado: Dictionary = space_state.intersect_ray(query)
		if resultado.has("position"):
			punto = resultado.position + Vector3(0, 0.5, 0)
			encontrado = true
			break
	if not encontrado:
		return

	var fantasma: Node3D = escena.instantiate()
	fantasma.set("modo_errante", true)
	get_tree().current_scene.add_child(fantasma)
	fantasma.global_position = punto
	print("👻 Fantasma errante en: ", punto)
