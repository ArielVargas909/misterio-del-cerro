extends Node

# El "ajayu" (alma) atrapado en el perro: el reloj de las 12 horas de la historia.
# tiempo_total_segundos son los minutos/segundos REALES de juego que representan
# esas 12 horas narrativas (ajusta este número a tu gusto de duración de partida).

@export var tiempo_total_segundos: float = 900.0   # ej: 900s = 15 min reales = "12 horas" narrativas
@export var perdida_por_fantasma: float = 25.0
@export var perdida_por_naqpa: float = 60.0

var tiempo_restante: float
var activo: bool = false  # el reloj corre recién desde que el Yatiri hace el cambio de cuerpo

func _ready() -> void:
	tiempo_restante = tiempo_total_segundos
	set_process(true)
	_actualizar_hud()

func iniciar_cuenta_regresiva() -> void:
	if activo:
		return
	activo = true
	tiempo_restante = tiempo_total_segundos
	_actualizar_hud()

func _process(delta: float) -> void:
	if not activo:
		return
	tiempo_restante = max(0.0, tiempo_restante - delta)
	_actualizar_hud()
	if tiempo_restante <= 0.0:
		_agotar_tiempo()

func quitar_tiempo(cantidad: float) -> void:
	if not activo:
		return
	tiempo_restante = max(0.0, tiempo_restante - cantidad)
	_actualizar_hud()
	if tiempo_restante <= 0.0:
		_agotar_tiempo()

func quitar_tiempo_por_fantasma() -> void:
	quitar_tiempo(perdida_por_fantasma)

func quitar_tiempo_por_naqpa() -> void:
	quitar_tiempo(perdida_por_naqpa)

func _actualizar_hud() -> void:
	var escena_actual = get_tree().current_scene
	if not escena_actual:
		return

	var barra = escena_actual.get_node_or_null("CanvasLayer/BarraAlma")
	if barra:
		barra.max_value = tiempo_total_segundos
		barra.value = tiempo_restante

	var etiqueta = escena_actual.get_node_or_null("CanvasLayer/EtiquetaTiempo")
	if etiqueta:
		var proporcion = tiempo_restante / tiempo_total_segundos
		var horas_narrativas = int(ceil(proporcion * 12.0))
		etiqueta.text = "Ajayu: quedan %d h" % horas_narrativas

func _agotar_tiempo() -> void:
	activo = false
	print("El ajayu se ha desvanecido por completo. (Conecta aquí tu pantalla de derrota / final malo)")
