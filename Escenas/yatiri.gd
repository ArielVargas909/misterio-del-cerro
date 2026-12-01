extends CharacterBody3D
## El Yatiri: recibe al humano (secuencia de cambio de cuerpo), da instrucciones al perro
## y recibe los objetos que el perro le trae (mochila y cartera).

signal dialogo_inicial_terminado
signal objeto_entregado(id_objeto: String)
signal mision_completada

@onready var canvas_fade: ColorRect = get_node_or_null("../CanvasLayer/ColorRect")
@onready var etiqueta_subtitulos: Label = get_node_or_null("../CanvasLayer/Label")
@onready var jugador_h: Node3D = get_node_or_null("../JugadorH")
@onready var camara_humano: Camera3D = get_node_or_null("../JugadorH/Camera3D")

# ============================================================
#  DIÁLOGOS (todo editable desde el Inspector)
# ============================================================
@export_group("Diálogo al despertar como perro")
@export_multiline var dialogo_historia: Array[String] = [
	"Yatiri: No sé qué oscuro agravio cometiste para enfurecerlo... pero el Ñaqpa ya arrancó una parte de ti; se llevó tu ajayu.",
	"Yatiri: Lo poco que quedó de tu esencia vagando en el umbral... lo atrapé y lo anclé en este recipiente antes de que se desvaneciera.",
	"*(Intentas gritar y exigir explicaciones, pero de tu garganta solo sale un ladrido confuso y desesperado...)*",
	"Yatiri: El tiempo se desmorona. Solo tienes seis horas antes de que el lazo se rompa para siempre.",
	"Yatiri: Tráeme una prueba de quién eres... y tierra del lugar exacto donde el Ñaqpa te cazó. Si fallas, este cuerpo será tu tumba eterna.",
]
@export_multiline var dialogo_instrucciones: Array[String] = [
	"Yatiri: Escucha bien. En ese cuerpo no tienes manos: solo puedes llevar UN objeto en el hocico. Acércate y presiona E para tomarlo; presiona Q para soltarlo.",
	"Yatiri: Tu voz es tu arma. Clic izquierdo: ladras y las almas errantes huyen. Si ladras dos veces seguidas, hasta el Ñaqpa retrocede.",
	"Yatiri: Clic derecho: un aullido profundo que ahuyenta al Ñaqpa de golpe. Pero cansa: cada ladrido y aullido gasta tu energía.",
	"Yatiri: Cuando algo se acerque, tu pecho latirá y la vista se nublará. Es la señal: ladra antes de que te alcance.",
	"Yatiri: Y escucha esto: cuanto más pase el tiempo, más se desvanecerá tu ajayu y menos te obedecerá el cuerpo del perro. Tropezarás, tu voz fallará... y las alturas son mortales: una caída grande será tu fin.",
	"Yatiri: Hay almas errantes vagando por el cerro. Si caminas agachado (Ctrl) casi no te notarán; si corres (Shift), te oirán desde lejos.",
	"Yatiri: Tu mochila y tu cartera quedaron en una de las casas del cerro. Tráemelas: solo lo que esté allí me sirve. Ve, el tiempo corre.",
]
## Segundos tras los que avanza sola cada línea. 0 = solo avanza al pulsar Enter/Espacio.
@export var avance_automatico_segundos: float = 0.0
## El perro no se mueve mientras el Yatiri habla (sí puede mirar alrededor).
@export var congelar_perro_en_dialogo: bool = true
## Pausa la aparición de fantasmas y congela a los enemigos mientras habla.
@export var pausar_amenazas_en_dialogo: bool = true

@export_group("Entrega de objetos")
## Nombres (sin .tscn) de los objetos que debes traerle. Coinciden con el nombre de la escena del objeto.
@export var objetos_requeridos: Array[String] = ["mochila", "cartera"]
## Distancia (m) a la que el Yatiri recibe lo que lleva el perro en el hocico.
@export var distancia_entrega: float = 3.5
## Al recibir un objeto, las presencias cercanas al Yatiri huyen (0 = no).
@export var radio_proteccion: float = 25.0
## Segundos que se ve cada mensaje de entrega.
@export var duracion_mensaje_entrega: float = 4.0
## Usa %s para el nombre del objeto.
@export_multiline var texto_entrega: String = "*(Dejas la %s a los pies del Yatiri.)*\nYatiri: Sí... esto es tuyo. Se siente tu esencia en él."
@export_multiline var texto_entrega_repetida: String = "Yatiri: Esa %s ya la tengo. Busca lo que aún falta."
@export_multiline var texto_objeto_no_pedido: String = "Yatiri: Eso no me sirve. Búscame lo que te pertenece."
@export_multiline var texto_faltan_objetos: String = "Yatiri: Aún falta: %s."
@export_multiline var dialogo_final: Array[String] = [
	"Yatiri: Ahora sí... tu esencia está completa. El lazo aguantará un poco más.",
	"Yatiri: Has cruzado el cerro siendo lo que no eres. Eso ya dice quién eres.",
]

var evento_activado: bool = false
var dialogo_activo: bool = false
var _esperando_avance: bool = false
var _id_linea: int = 0
var _ocupado: bool = false
var _entregados: Array[String] = []
var _mision_completa: bool = false
var _t_revision: float = 0.0

signal avance


func _ready() -> void:
	add_to_group("yatiri")
	if etiqueta_subtitulos:
		etiqueta_subtitulos.text = ""
	if canvas_fade:
		canvas_fade.color.a = 0.0


func _on_zona_de_interaccion_body_entered(body: Node3D) -> void:
	if body.name == "JugadorH" and not evento_activado:
		evento_activado = true
		iniciar_transicion_misteriosa()


func iniciar_transicion_misteriosa() -> void:
	print("Iniciando transición cinemática con el Yatiri...")

	# El humano llegó: termina la música de suspenso y se apagan las guías hacia el Yatiri
	var nivel_actual: Node = get_tree().current_scene
	if nivel_actual and nivel_actual.has_method("detener_suspenso"):
		nivel_actual.detener_suspenso()
	if nivel_actual and nivel_actual.has_method("emitir_evento"):
		nivel_actual.emitir_evento("yatiri_alcanzado")

	# 1. Apagamos al humano por completo
	if jugador_h:
		if jugador_h.has_method("desactivar"):
			jugador_h.desactivar()
		else:
			jugador_h.set_process(false)
			jugador_h.set_physics_process(false)
		jugador_h.visible = false

	# 2. Secuencia de imágenes y textos en el nodo raíz
	if nivel_actual and nivel_actual.has_method("ejecutar_secuencia_yatiri"):
		await nivel_actual.ejecutar_secuencia_yatiri()

	# 3. Instanciamos al perro limpio desde la escena una vez terminada la secuencia
	var escena_perro: PackedScene = load("res://Escenas/Perro.tscn")
	if escena_perro and jugador_h:
		var perro_instancia: Node3D = escena_perro.instantiate()
		perro_instancia.name = "Perro"
		get_tree().current_scene.add_child(perro_instancia)

		# Posicionamos al perro justo donde estaba el humano
		perro_instancia.global_position = jugador_h.global_position + Vector3(0, 0.2, 0)

		if perro_instancia.has_method("activar"):
			perro_instancia.activar()

		# 4. Cambiamos la cámara correctamente en Godot 4
		var camara_perro: Camera3D = perro_instancia.get_node_or_null("Camera3D") as Camera3D
		if camara_humano:
			camara_humano.current = false
		if camara_perro:
			camara_perro.current = true
			camara_perro.make_current()

			# Sincronizamos el Terrain3D con la nueva cámara del perro
			var terreno = get_tree().current_scene.get_node_or_null("Terrain3D")
			if terreno and terreno.has_method("set_camera"):
				terreno.set_camera(camara_perro)

	# 5. Nos aseguramos de apagar cualquier capa de fundido oscuro
	if canvas_fade:
		canvas_fade.color.a = 0.0
		canvas_fade.visible = false

	# 6. Diálogo del Yatiri: historia + instrucciones
	await comenzar_dialogo()


# ============================================================
#  DIÁLOGO INICIAL (historia + instrucciones)
# ============================================================
func comenzar_dialogo() -> void:
	dialogo_activo = true
	_ocupado = true
	_congelar(true)

	await _mostrar_lineas(dialogo_historia, avance_automatico_segundos)
	await _mostrar_lineas(dialogo_instrucciones, avance_automatico_segundos)

	_congelar(false)
	dialogo_activo = false
	_ocupado = false
	_poner_texto("")
	print("¡Inicia la búsqueda contra el tiempo!")

	var estado = get_node_or_null("../EstadoJuego")
	if estado and estado.has_method("iniciar_cuenta_regresiva"):
		estado.iniciar_cuenta_regresiva()
	var nivel_listo: Node = get_tree().current_scene
	if nivel_listo and nivel_listo.has_method("emitir_evento"):
		nivel_listo.emitir_evento("perro_listo")
	dialogo_inicial_terminado.emit()


func _mostrar_lineas(lineas: Array[String], auto_segundos: float) -> void:
	for linea in lineas:
		_poner_texto(linea)
		await _esperar_avance(auto_segundos)


func _esperar_avance(auto_segundos: float) -> void:
	_id_linea += 1
	var mi_id: int = _id_linea
	_esperando_avance = true
	if auto_segundos > 0.0:
		_temporizador_avance(auto_segundos, mi_id)
	await avance
	_esperando_avance = false


func _temporizador_avance(segundos: float, id: int) -> void:
	await get_tree().create_timer(segundos).timeout
	if _esperando_avance and id == _id_linea:
		avance.emit()


func _input(event: InputEvent) -> void:
	if _esperando_avance and event.is_action_pressed("ui_accept"):
		avance.emit()


func _poner_texto(texto: String) -> void:
	if etiqueta_subtitulos:
		etiqueta_subtitulos.text = texto


# Congela al perro y a los enemigos mientras el Yatiri habla
func _congelar(congelar: bool) -> void:
	var perro: Node = get_tree().get_first_node_in_group("perro")
	if congelar_perro_en_dialogo and perro and perro.has_method("set_dialogo_activo"):
		perro.set_dialogo_activo(congelar)

	if not pausar_amenazas_en_dialogo:
		return
	var control: Node = get_tree().get_first_node_in_group("control_fantasmas")
	if control:
		if congelar and control.has_method("pausar"):
			control.pausar()
		elif not congelar and control.has_method("reanudar"):
			control.reanudar()
	var modo: int = Node.PROCESS_MODE_DISABLED if congelar else Node.PROCESS_MODE_INHERIT
	for grupo in ["fantasmas", "naqpa"]:
		for enemigo in get_tree().get_nodes_in_group(grupo):
			if is_instance_valid(enemigo):
				enemigo.process_mode = modo


# ============================================================
#  ENTREGA DE OBJETOS (el perro se acerca con algo en el hocico)
# ============================================================
func _process(delta: float) -> void:
	if _mision_completa or _ocupado:
		return
	_t_revision -= delta
	if _t_revision > 0.0:
		return
	_t_revision = 0.2
	_revisar_entrega()


func _revisar_entrega() -> void:
	var perro: Node = get_tree().get_first_node_in_group("perro")
	if perro == null or not perro.is_processing():
		return
	if not ("inventario_perro" in perro) or str(perro.inventario_perro) == "":
		return
	if global_position.distance_to(perro.global_position) > distancia_entrega:
		return
	_recibir_objeto(perro)


func _recibir_objeto(perro: Node) -> void:
	_ocupado = true
	var ruta: String = str(perro.inventario_perro)
	var id: String = ruta.get_file().get_basename()

	if not (id in objetos_requeridos):
		_poner_texto(texto_objeto_no_pedido)
		await get_tree().create_timer(duracion_mensaje_entrega).timeout
		_poner_texto("")
		# Esperamos a que el perro se aleje o suelte el objeto antes de volver a avisar
		await get_tree().create_timer(3.0).timeout
		_ocupado = false
		return

	# Recibimos el objeto (el perro queda con el hocico libre)
	if perro.has_method("vaciar_hocico"):
		perro.vaciar_hocico()

	if id in _entregados:
		_poner_texto(texto_entrega_repetida % id)
		await get_tree().create_timer(duracion_mensaje_entrega).timeout
		_poner_texto("")
		_ocupado = false
		return

	_entregados.append(id)
	objeto_entregado.emit(id)
	var nivel_evento: Node = get_tree().current_scene
	if nivel_evento and nivel_evento.has_method("emitir_evento"):
		nivel_evento.emitir_evento("entregado_" + id)
	_ahuyentar_cercanos()

	var faltan: Array[String] = []
	for requerido in objetos_requeridos:
		if not (requerido in _entregados):
			faltan.append(requerido)

	var mensaje: String = texto_entrega % id
	if not faltan.is_empty():
		mensaje += "\n" + (texto_faltan_objetos % ", ".join(faltan))
	_poner_texto(mensaje)
	await get_tree().create_timer(duracion_mensaje_entrega).timeout
	_poner_texto("")

	if faltan.is_empty():
		await _completar_mision()
	_ocupado = false


func _ahuyentar_cercanos() -> void:
	if radio_proteccion <= 0.0:
		return
	for grupo in ["fantasmas", "naqpa"]:
		for enemigo in get_tree().get_nodes_in_group(grupo):
			if is_instance_valid(enemigo) and enemigo.global_position.distance_to(global_position) <= radio_proteccion \
					and enemigo.has_method("espantar"):
				enemigo.espantar()


func _completar_mision() -> void:
	_mision_completa = true
	print("¡El perro entregó todos los objetos al Yatiri!")

	dialogo_activo = true
	_congelar(true)
	await _mostrar_lineas(dialogo_final, 4.0 if avance_automatico_segundos <= 0.0 else avance_automatico_segundos)
	_congelar(false)
	dialogo_activo = false
	_poner_texto("")

	var nivel: Node = get_tree().current_scene
	if nivel and nivel.has_method("mision_yatiri_completada"):
		nivel.mision_yatiri_completada()
	mision_completada.emit()
