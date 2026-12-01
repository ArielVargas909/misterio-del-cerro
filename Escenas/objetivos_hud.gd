extends CanvasLayer
## Objetivo actual en pantalla: le dice al jugador qué hacer ahora.
## Escucha los eventos del mapa (inicio_juego, agua_obtenida, yatiri_alcanzado, perro_listo,
## entregado_<objeto>, mision_completa). Todo se puede cambiar desde el Inspector.

enum Esquina { ARRIBA_IZQUIERDA, ARRIBA_DERECHA, ABAJO_IZQUIERDA, ABAJO_DERECHA }

@export_group("Pantalla")
@export var visible_en_juego: bool = true
@export var esquina: Esquina = Esquina.ARRIBA_DERECHA
@export var margen: float = 24.0
@export var ancho_panel: float = 330.0
@export var fuente: Font = null
@export var color_acento: Color = Color(0.85, 0.65, 0.3, 1.0)
@export var tamano_texto: int = 18
@export_range(0.0, 1.0, 0.01) var opacidad_fondo: float = 0.55
## Sonido corto cuando cambia el objetivo (opcional).
@export var sonido_nuevo_objetivo: AudioStream = null
@export_range(-60.0, 6.0, 0.5) var volumen_sonido_db: float = -8.0

@export_group("Textos de los objetivos")
@export var titulo: String = "OBJETIVO"
@export_multiline var texto_buscar_pozo: String = "Encuentra un pozo con agua."
@export_multiline var texto_ir_yatiri: String = "Llega hasta el Yatiri."
## Usa {entregados} y {total} para el contador.
@export_multiline var texto_traer_objetos: String = "Trae tu mochila y tu cartera desde la casa del cerro hasta el Yatiri. ({entregados}/{total})"
@export_multiline var texto_mision_completa: String = "Misión cumplida."
## Segundos que se ve el último mensaje antes de ocultarse (0 = se queda).
@export var ocultar_al_completar_tras: float = 6.0

var _panel: PanelContainer = null
var _etiqueta: Label = null
var _titulo: Label = null
var _audio: AudioStreamPlayer = null
var _entregados: int = 0
var _etapa: String = ""
var _tween: Tween = null


func _ready() -> void:
	layer = 15
	add_to_group("escuchas_eventos")
	_construir()
	_panel.visible = false


func _construir() -> void:
	var raiz: Control = Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = Color(0.03, 0.03, 0.05, opacidad_fondo)
	estilo.border_color = color_acento.darkened(0.2)
	estilo.border_width_left = 3
	estilo.set_corner_radius_all(6)
	estilo.content_margin_left = 14
	estilo.content_margin_right = 14
	estilo.content_margin_top = 10
	estilo.content_margin_bottom = 10
	_panel.add_theme_stylebox_override("panel", estilo)
	_panel.custom_minimum_size = Vector2(ancho_panel, 0)
	_colocar_panel()
	raiz.add_child(_panel)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(col)

	_titulo = Label.new()
	_titulo.text = titulo
	_titulo.add_theme_font_size_override("font_size", maxi(10, tamano_texto - 5))
	_titulo.add_theme_color_override("font_color", color_acento)
	if fuente != null:
		_titulo.add_theme_font_override("font", fuente)
	col.add_child(_titulo)

	_etiqueta = Label.new()
	_etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etiqueta.add_theme_font_size_override("font_size", tamano_texto)
	_etiqueta.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	_etiqueta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_etiqueta.add_theme_constant_override("outline_size", 3)
	if fuente != null:
		_etiqueta.add_theme_font_override("font", fuente)
	col.add_child(_etiqueta)

	_audio = AudioStreamPlayer.new()
	_audio.volume_db = volumen_sonido_db
	_audio.stream = sonido_nuevo_objetivo
	add_child(_audio)


func _colocar_panel() -> void:
	var derecha: bool = esquina == Esquina.ARRIBA_DERECHA or esquina == Esquina.ABAJO_DERECHA
	var abajo: bool = esquina == Esquina.ABAJO_IZQUIERDA or esquina == Esquina.ABAJO_DERECHA

	_panel.anchor_left = 1.0 if derecha else 0.0
	_panel.anchor_right = _panel.anchor_left
	_panel.anchor_top = 1.0 if abajo else 0.0
	_panel.anchor_bottom = _panel.anchor_top

	if derecha:
		_panel.offset_right = -margen
		_panel.offset_left = -margen - ancho_panel
		_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	else:
		_panel.offset_left = margen
		_panel.offset_right = margen + ancho_panel
		_panel.grow_horizontal = Control.GROW_DIRECTION_END

	if abajo:
		_panel.offset_bottom = -margen
		_panel.offset_top = -margen - 10.0
		_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	else:
		_panel.offset_top = margen
		_panel.offset_bottom = margen + 10.0
		_panel.grow_vertical = Control.GROW_DIRECTION_END


# ============================================================
#  EVENTOS DEL MAPA
# ============================================================
func recibir_evento(nombre: String) -> void:
	match nombre:
		"inicio_juego":
			_etapa = "pozo"
			_establecer(texto_buscar_pozo)
		"agua_obtenida":
			_etapa = "yatiri"
			_establecer(texto_ir_yatiri)
		"yatiri_alcanzado":
			_etapa = "cinematica"
			_establecer("")
		"perro_listo":
			_etapa = "entrega"
			_establecer(_texto_entrega())
		"mision_completa":
			_etapa = "fin"
			_establecer(texto_mision_completa)
			if ocultar_al_completar_tras > 0.0:
				await get_tree().create_timer(ocultar_al_completar_tras).timeout
				if _etapa == "fin":
					_establecer("")
		_:
			if nombre.begins_with("entregado_"):
				_entregados += 1
				if _etapa == "entrega":
					_establecer(_texto_entrega())


func _texto_entrega() -> String:
	var total: int = 2
	var yatiri: Node = get_tree().get_first_node_in_group("yatiri")
	if yatiri and "objetos_requeridos" in yatiri:
		total = yatiri.objetos_requeridos.size()
	return texto_traer_objetos.replace("{entregados}", str(_entregados)).replace("{total}", str(total))


func _establecer(texto: String) -> void:
	if not visible_en_juego or texto == "":
		_panel.visible = false
		return
	_etiqueta.text = texto
	_panel.visible = true
	if _audio.stream != null:
		_audio.play()
	# Destello al cambiar de objetivo
	if _tween:
		_tween.kill()
	_panel.modulate = Color(1.6, 1.4, 1.0, 1.0)
	_tween = create_tween()
	_tween.tween_property(_panel, "modulate", Color(1, 1, 1, 1), 1.2)
