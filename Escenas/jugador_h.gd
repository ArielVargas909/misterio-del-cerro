extends CharacterBody3D

@export var velocidad: float = 5.0
@export var velocidad_correr: float = 8.0
const JUMP_VELOCITY = 4.5
const SENSITIVITY = 0.003
const Config = preload("res://Escenas/config_juego.gd")

@onready var anim_tree = $AnimationTree
@onready var anim_player: AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var camera = $Camera3D
@onready var mano_item: Node3D = get_node_or_null("Camera3D/ManoItem") 
@onready var raycast_recoger: RayCast3D = get_node_or_null("Camera3D/RayCastRecoger")

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

# =====================================================================
#  ESTAMINA
# =====================================================================
@export_group("Estamina")
@export var estamina_maxima: float = 100.0
@export var consumo_por_segundo: float = 20.0
@export var regen_por_segundo: float = 12.0
@export var umbral_recuperacion: float = 20.0

var estamina: float = 100.0
var puede_correr: bool = true
var activo: bool = true

var debilitado: bool = false
var tiempo_debilidad: float = 0.0

var posicion_segura: Vector3
var tiempo_desde_checkpoint: float = 0.0

# =====================================================================
#  ALMA
# =====================================================================
@export_group("Alma")
@export var alma_maxima: float = 100.0
var alma_actual: float = 100.0
@export var alma_tras_ataque_naqpa: float = 20.0
@export var ruta_barra_alma: NodePath = ^"../CanvasLayer/BarraAlma"

var barra_alma_nodo: Control = null

# =====================================================================
#  INVENTARIO
# =====================================================================
var inventario: Array = [
	"res://objetos/ModelosProps/ModelosProps/linterna.tscn",
	"res://objetos/ModelosProps/ModelosProps/llave_auto.tscn",
	"", "", "", "", "", "", ""
]
var slot_seleccionado: int = 0
var objeto_en_mano_nodo: Node3D = null
var linterna_encendida: bool = false


func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	estamina = estamina_maxima
	alma_actual = alma_maxima
	posicion_segura = global_position
	set_process(true)
	set_physics_process(true)
	_equipar_slot(0)
	
	# --- Barra de alma ---
	if ruta_barra_alma != NodePath():
		barra_alma_nodo = get_node_or_null(ruta_barra_alma)
	if not barra_alma_nodo:
		barra_alma_nodo = get_tree().current_scene.find_child("BarraAlma", true, false)
	if barra_alma_nodo:
		barra_alma_nodo.visible = false
	
	# --- Apagar visión nocturna (solo el perro la usa) ---
	_apagar_vision_nocturna()
	
	# --- Asegurar que EnergiaPerro y Alma estén ocultas al inicio ---
	var nivel = get_tree().current_scene
	if nivel and nivel.has_method("set_energia_perro_visible"):
		nivel.call("set_energia_perro_visible", false)
	if nivel and nivel.has_method("set_alma_visible"):
		nivel.call("set_alma_visible", false)
	
	# ✅ RayCast: detecta mundo (1) + recogibles (4)
	if raycast_recoger:
		raycast_recoger.collision_mask = 1 | 4
		raycast_recoger.collide_with_areas = false
		raycast_recoger.collide_with_bodies = true

func _apagar_vision_nocturna() -> void:
	var vn = get_tree().current_scene.find_child("VisionNocturna", true, false)
	if vn:
		vn.visible = false

func activar() -> void:
	activo = true
	visible = true
	collision_layer = 1
	collision_mask = 1 | 2
	set_process(true)
	set_physics_process(true)
	if camera:
		camera.current = true
		_asignar_camara_al_terreno()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_apagar_vision_nocturna()

func _asignar_camara_al_terreno() -> void:
	var terreno = get_tree().current_scene.get_node_or_null("Terrain3D")
	if terreno and terreno.has_method("set_camera") and camera:
		terreno.set_camera(camera)

func desactivar() -> void:
	activo = false
	set_process(false)
	set_physics_process(false)
	if objeto_en_mano_nodo:
		objeto_en_mano_nodo.queue_free()
		objeto_en_mano_nodo = null

func debilitar(duracion: float = 20.0) -> void:
	if debilitado:
		return
	debilitado = true
	tiempo_debilidad = duracion
	velocidad *= 0.5
	velocidad_correr = velocidad
	
	inventario = ["", "", "", "", "", "", "", "", ""]
	if objeto_en_mano_nodo:
		objeto_en_mano_nodo.queue_free()
		objeto_en_mano_nodo = null
	print("¡El Ñaqpa te ha arrebatado todo!")

	# --- ALMA: el Ñaqpa drena el 80% ---
	alma_actual = alma_tras_ataque_naqpa
	_actualizar_barra_alma()
	
	# --- Pedimos al nivel que revele la barra de alma ---
	# (si hay una secuencia en curso, solo se marca la bandera y aparecerá al terminar)
	var nivel = get_tree().current_scene
	if nivel and nivel.has_method("set_alma_visible"):
		nivel.call("set_alma_visible", true)

	var niebla = get_tree().current_scene.get_node_or_null("CanvasLayer/NieblaMental")
	if niebla:
		niebla.visible = true
		if niebla.material:
			niebla.material.set_shader_parameter("intensidad", 0.3)

func _actualizar_barra_alma() -> void:
	if not barra_alma_nodo:
		return
	barra_alma_nodo.max_value = alma_maxima
	barra_alma_nodo.value = alma_actual
	var etiqueta = barra_alma_nodo.get_node_or_null("EtiquetaTextoAlma")
	if etiqueta:
		var porcentaje = int((alma_actual / alma_maxima) * 100.0)
		etiqueta.text = str(porcentaje) + "%"

func _input(event):
	if not activo:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * SENSITIVITY * Config.sensibilidad_mouse)
		camera.rotate_x(event.relative.y * SENSITIVITY * Config.sensibilidad_mouse)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-70), deg_to_rad(70))

	if event is InputEventKey and event.pressed:
		# (Esc ahora lo maneja el menú de pausa)
		if event.keycode == KEY_R:
			global_position = posicion_segura
			velocity = Vector3.ZERO
		elif event.keycode == KEY_F:
			_toggle_linterna()
		elif event.keycode == KEY_E:
			_intentar_recoger_objeto()
		elif event.keycode == KEY_Q:
			_soltar_objeto_actual()
		
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
			var nuevo_slot = event.keycode - KEY_1
			_equipar_slot(nuevo_slot)
			
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _intentar_recoger_objeto() -> void:
	if not raycast_recoger or not raycast_recoger.is_colliding():
		return
	
	var objeto = raycast_recoger.get_collider()
	if objeto and objeto.is_in_group("recogibles"):
		var ruta = ""
		if "ruta_escena" in objeto and objeto.ruta_escena != "":
			ruta = objeto.ruta_escena
		else:
			ruta = "res://objetos/ModelosProps/ModelosProps/linterna.tscn"
			
		var slot_libre = inventario.find("")
		if slot_libre != -1:
			inventario[slot_libre] = ruta
			print("Objeto recogido en slot: ", slot_libre + 1)
			
			# ✅ Desactivar la colisión antes de eliminar (evita micro-empujones)
			if objeto.has_node("CollisionShape3D"):
				objeto.get_node("CollisionShape3D").set_deferred("disabled", true)
			
			objeto.queue_free()
			
			var ui_inventario = get_tree().current_scene.get_node_or_null("CanvasLayer/BarraInventario")
			if ui_inventario and ui_inventario.has_method("actualizar_inventario_visual"):
				ui_inventario.call("actualizar_inventario_visual", inventario, slot_seleccionado)
		else:
			print("¡Inventario lleno!")
func _soltar_objeto_actual() -> void:
	var ruta_actual = inventario[slot_seleccionado]
	if ruta_actual == "":
		return
	
	if ResourceLoader.exists(ruta_actual):
		var escena_objeto = load(ruta_actual)
		if escena_objeto:
			var objeto_suelo = escena_objeto.instantiate()
			get_tree().current_scene.add_child(objeto_suelo)
			
			var offset = -global_transform.basis.z * 1.5
			objeto_suelo.global_position = global_position + offset + Vector3(0, 0.5, 0)
			
			if objeto_en_mano_nodo:
				objeto_en_mano_nodo.queue_free()
				objeto_en_mano_nodo = null
			
			inventario[slot_seleccionado] = ""
			
			var ui_inventario = get_tree().current_scene.get_node_or_null("CanvasLayer/BarraInventario")
			if ui_inventario and ui_inventario.has_method("actualizar_inventario_visual"):
				ui_inventario.call("actualizar_inventario_visual", inventario, slot_seleccionado)
			print("Objeto soltado al suelo.")

func _equipar_slot(index: int) -> void:
	slot_seleccionado = index
	
	if objeto_en_mano_nodo:
		objeto_en_mano_nodo.queue_free()
		objeto_en_mano_nodo = null
	
	linterna_encendida = false 
	
	var ruta_escena = inventario[slot_seleccionado]
	if ruta_escena != "" and ResourceLoader.exists(ruta_escena):
		var escena_objeto = load(ruta_escena)
		if escena_objeto:
			objeto_en_mano_nodo = escena_objeto.instantiate()
			if mano_item:
				mano_item.add_child(objeto_en_mano_nodo)
				_actualizar_estado_linterna_nodo()
	
	var ui_inventario = get_tree().current_scene.get_node_or_null("CanvasLayer/BarraInventario")
	if ui_inventario and ui_inventario.has_method("actualizar_inventario_visual"):
		ui_inventario.call("actualizar_inventario_visual", inventario, slot_seleccionado)
	
	print("Slot seleccionado: ", slot_seleccionado + 1)

func _toggle_linterna() -> void:
	if objeto_en_mano_nodo and objeto_en_mano_nodo.has_method("toggle_luz"):
		objeto_en_mano_nodo.call("toggle_luz")

func _actualizar_estado_linterna_nodo() -> void:
	if objeto_en_mano_nodo and objeto_en_mano_nodo.has_method("esta_encendida"):
		linterna_encendida = objeto_en_mano_nodo.call("esta_encendida")

func _physics_process(delta):
	if not activo:
		return

	if debilitado:
		tiempo_debilidad -= delta
		var lbl_tiempo = get_tree().current_scene.get_node_or_null("CanvasLayer/EtiquetaTiempo")
		if lbl_tiempo:
			lbl_tiempo.text = "Debilidad: " + str(int(tiempo_debilidad)) + "s"
			lbl_tiempo.visible = true
			
		if tiempo_debilidad <= 0.0:
			debilitado = false
			velocidad = 5.0 
			velocidad_correr = 8.0
			if lbl_tiempo:
				lbl_tiempo.visible = false
			var niebla = get_tree().current_scene.get_node_or_null("CanvasLayer/NieblaMental")
			if niebla:
				niebla.visible = false

	if not is_on_floor():
		velocity.y -= gravity * delta

	var input_dir = Input.get_vector("ui_right", "ui_left", "ui_down", "ui_up")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y))

	var shift_presionado = Input.is_key_pressed(KEY_SHIFT)
	var quiere_correr = (not debilitado) and shift_presionado and direction.length() > 0.1
	
	_procesar_estamina(delta, quiere_correr)
	var velocidad_actual = velocidad_correr if (quiere_correr and puede_correr) else velocidad

	if direction:
		velocity.x = direction.x * velocidad_actual
		velocity.z = direction.z * velocidad_actual
	else:
		velocity.x = move_toward(velocity.x, 0, velocidad)
		velocity.z = move_toward(velocity.z, 0, velocidad)

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		if anim_tree:
			anim_tree.set("parameters/conditions/is_jumping", true)
			anim_tree.set("parameters/conditions/is_running", false)
			anim_tree.set("parameters/conditions/is_walking", false)
			anim_tree.set("parameters/conditions/is_idle", false)
	elif is_on_floor():
		if anim_tree:
			anim_tree.set("parameters/conditions/is_jumping", false)
			
			var esta_moviendose = direction.length() > 0.1
			var esta_corriendo = esta_moviendose and quiere_correr and puede_correr
			var esta_caminando = esta_moviendose and not esta_corriendo
			var esta_quieto = not esta_moviendose
			
			anim_tree.set("parameters/conditions/is_running", esta_corriendo)
			anim_tree.set("parameters/conditions/is_walking", esta_caminando)
			anim_tree.set("parameters/conditions/is_idle", esta_quieto)

	move_and_slide()
	_actualizar_barra_estamina()
	_actualizar_checkpoint(delta)

func _actualizar_checkpoint(delta: float) -> void:
	tiempo_desde_checkpoint += delta
	if is_on_floor() and tiempo_desde_checkpoint > 1.5:
		posicion_segura = global_position
		tiempo_desde_checkpoint = 0.0

func _procesar_estamina(delta: float, quiere_correr: bool) -> void:
	if quiere_correr and puede_correr:
		estamina = max(0.0, estamina - consumo_por_segundo * delta)
		if estamina <= 0.0:
			puede_correr = false
	else:
		estamina = min(estamina_maxima, estamina + regen_por_segundo * delta)
		if estamina >= umbral_recuperacion:
			puede_correr = true

func _actualizar_barra_estamina() -> void:
	var barra = get_tree().current_scene.get_node_or_null("CanvasLayer/BarraEstamina")
	if barra:
		barra.max_value = estamina_maxima
		barra.value = estamina

func teletransportar(nueva_posicion: Vector3) -> void:
	if anim_player and anim_player.is_playing():
		anim_player.stop()
	global_position = nueva_posicion
	velocity = Vector3.ZERO
	print(">>> JUGADOR TELETRANSPORTADO A: ", global_position)
