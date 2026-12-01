extends Area3D
## Pozo del cerro. El cercano está seco; el lejano da agua y despierta al Ñaqpa.

## Márcalo en el Inspector si es el pozo cercano (el seco).
@export var es_pozo_cercano: bool = false

@export_group("Textos")
@export_multiline var texto_pozo_seco: String = "*(El pozo está completamente seco... Tendrás que buscar el otro que está más alejado en el cerro.)*"
@export_multiline var texto_pozo_con_agua: String = "*(Has conseguido agua en el recipiente...)*"
@export var duracion_texto: float = 5.0
@export var nombre_objeto_agua: String = "Agua del Pozo"

@export_group("Comportamiento")
## El pozo lejano tiene una luz que sirve de guía; se apaga al llegar.
@export var luz_guia_en_pozo_lejano: bool = true
## Despierta al Ñaqpa al conseguir el agua.
@export var activar_naqpa_al_obtener_agua: bool = true

@onready var etiqueta_subtitulos: Label = get_node_or_null("../CanvasLayer/Label")
@onready var naqpa: CharacterBody3D = get_node_or_null("../Naqpa")
@onready var luz_pozo: OmniLight3D = get_node_or_null("OmniLight3D")

var ya_fue_revisado: bool = false


func _ready() -> void:
	# Si es el pozo cercano, apagamos la luz. Si es el lejano, la encendemos para que sirva de guía.
	if luz_pozo:
		luz_pozo.visible = (not es_pozo_cercano) and luz_guia_en_pozo_lejano


func _on_zona_interaccion_body_entered(body: Node3D) -> void:
	# Verificamos que sea el jugador humano el que se acerca
	if body.name != "JugadorH" or ya_fue_revisado:
		return

	ya_fue_revisado = true

	if es_pozo_cercano:
		_mostrar_texto(texto_pozo_seco)
		return

	# ¡Llegamos al pozo lejano correcto!
	_mostrar_texto(texto_pozo_con_agua)

	# Guardamos el agua en el inventario del jugador
	if body.has_method("agregar_al_inventario"):
		body.call("agregar_al_inventario", nombre_objeto_agua)

	# Apagamos la luz del faro al llegar
	if luz_pozo:
		luz_pozo.visible = false

	# El mapa avisa a las guías (la del pozo se apaga y se enciende la del Yatiri)
	var nivel: Node = get_tree().current_scene
	if nivel and nivel.has_method("emitir_evento"):
		nivel.emitir_evento("agua_obtenida")

	# --- AQUÍ ACTIVAMOS AL ÑAQPA POR PRIMERA VEZ ---
	if activar_naqpa_al_obtener_agua and naqpa:
		if naqpa.has_method("activar_naqpa"):
			naqpa.call("activar_naqpa")
		else:
			naqpa.set_process(true)
			print("¡El Ñaqpa ha despertado tras encontrar el agua!")


func _mostrar_texto(texto: String) -> void:
	if etiqueta_subtitulos:
		etiqueta_subtitulos.text = texto
		_borrar_subtitulo_tras(duracion_texto, texto)


func _borrar_subtitulo_tras(segundos: float, texto: String) -> void:
	await get_tree().create_timer(segundos).timeout
	# Solo borramos si nadie más cambió el texto mientras tanto
	if etiqueta_subtitulos and etiqueta_subtitulos.text == texto:
		etiqueta_subtitulos.text = ""
