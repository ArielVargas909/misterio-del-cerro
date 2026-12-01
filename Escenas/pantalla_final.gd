extends CanvasLayer
## Pantallas de fin de partida: DERROTA (el alma del perro se agota) y VICTORIA (misión del Yatiri completa).
## El mapa las llama con mostrar_derrota(motivo) y mostrar_victoria().
## Todo (textos, imágenes, sonidos, colores) se ajusta desde el Inspector.

const Config = preload("res://Escenas/config_juego.gd")
const UI = preload("res://Escenas/ui_comun.gd")

@export_group("General")
@export_file("*.tscn") var escena_menu_principal: String = "res://Escenas/MenuPrincipal.tscn"
## Segundos que tarda en aparecer la pantalla.
@export var duracion_aparicion: float = 1.2

@export_group("Derrota")
@export var titulo_derrota: String = "El ajayu se desvaneció"
@export_multiline var texto_derrota_alma: String = "Tu alma se agotó antes de completar el trato con el Yatiri."
@export_multiline var texto_derrota_tiempo: String = "El tiempo se acabó y el lazo se rompió para siempre."
@export_multiline var texto_derrota_caida: String = "Caíste desde demasiado alto. El cuerpo del perro no resistió y tu ajayu se perdió."
@export var texto_reintentar: String = "Reintentar"
@export var imagen_derrota: Texture2D = null
@export var sonido_derrota: AudioStream = null
@export var color_derrota: Color = Color(0.75, 0.15, 0.15, 1.0)

@export_group("Victoria")
@export var titulo_victoria: String = "Tu esencia está completa"
@export_multiline var texto_victoria: String = "Cruzaste el cerro siendo lo que no eras. Eso ya dice quién eres."
@export var texto_seguir_explorando: String = "Seguir explorando"
@export var imagen_victoria: Texture2D = null
@export var sonido_victoria: AudioStream = null
@export var color_victoria: Color = Color(0.85, 0.65, 0.3, 1.0)

@export_group("Textos comunes")
@export var texto_menu: String = "Menú principal"
@export var texto_salir: String = "Salir del juego"

@export_group("Estilo")
@export var fuente: Font = null
@export_range(0.0, 1.0, 0.01) var oscurecer_pantalla: float = 0.8
@export var tamano_titulo: int = 52

var _raiz: Control = null
var _velo: ColorRect = null
var _imagen: TextureRect = null
var _titulo: Label = null
var _mensaje: Label = null
var _botones: VBoxContainer = null
var _audio: AudioStreamPlayer = null
var _activa: bool = false


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("pantalla_final")
	_construir()
	_raiz.visible = false


func esta_activa() -> bool:
	return _activa


func _construir() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_raiz)

	_velo = ColorRect.new()
	_velo.color = Color(0, 0, 0, oscurecer_pantalla)
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(_velo)

	_imagen = TextureRect.new()
	_imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_imagen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_imagen.modulate = Color(1, 1, 1, 0.5)
	_raiz.add_child(_imagen)

	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(centro)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(col)

	_titulo = UI.etiqueta("", tamano_titulo, Color.WHITE, fuente, true)
	_titulo.custom_minimum_size = Vector2(820, 0)
	col.add_child(_titulo)

	_mensaje = UI.etiqueta("", 22, Color(0.9, 0.9, 0.9), fuente, true)
	_mensaje.custom_minimum_size = Vector2(700, 0)
	col.add_child(_mensaje)

	var espacio: Control = Control.new()
	espacio.custom_minimum_size = Vector2(0, 14)
	col.add_child(espacio)

	_botones = VBoxContainer.new()
	_botones.add_theme_constant_override("separation", 12)
	_botones.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_botones)

	_audio = AudioStreamPlayer.new()
	add_child(_audio)


# ============================================================
#  MOSTRAR
# ============================================================
func mostrar_derrota(motivo: String = "alma") -> void:
	if _activa:
		return
	var texto: String = texto_derrota_alma
	if motivo == "tiempo":
		texto = texto_derrota_tiempo
	elif motivo == "caida":
		texto = texto_derrota_caida
	_preparar(titulo_derrota, texto, color_derrota, imagen_derrota, sonido_derrota)

	_agregar_boton(texto_reintentar, color_derrota, _reintentar)
	_agregar_boton(texto_menu, color_derrota, _ir_al_menu)
	_agregar_boton(texto_salir, color_derrota, _salir)
	_abrir()


func mostrar_victoria() -> void:
	if _activa:
		return
	_preparar(titulo_victoria, texto_victoria, color_victoria, imagen_victoria, sonido_victoria)

	_agregar_boton(texto_seguir_explorando, color_victoria, _seguir)
	_agregar_boton(texto_menu, color_victoria, _ir_al_menu)
	_agregar_boton(texto_salir, color_victoria, _salir)
	_abrir()


func _preparar(titulo: String, texto: String, color: Color, imagen: Texture2D, sonido: AudioStream) -> void:
	for hijo in _botones.get_children():
		hijo.queue_free()
	_titulo.text = titulo
	_titulo.add_theme_color_override("font_color", color.lightened(0.25))
	_mensaje.text = texto
	_imagen.texture = imagen
	_imagen.visible = imagen != null
	if sonido != null:
		_audio.stream = sonido
		_audio.play()


func _agregar_boton(texto: String, color: Color, accion: Callable) -> void:
	var b: Button = UI.boton(texto, color, fuente, 22)
	b.pressed.connect(accion)
	_botones.add_child(b)


func _abrir() -> void:
	_activa = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_raiz.modulate.a = 0.0
	_raiz.visible = true
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_raiz, "modulate:a", 1.0, maxf(0.05, duracion_aparicion))
	await get_tree().process_frame
	if _botones.get_child_count() > 0:
		(_botones.get_child(0) as Button).grab_focus()


# ============================================================
#  ACCIONES
# ============================================================
func _reintentar() -> void:
	_activa = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().reload_current_scene()


func _seguir() -> void:
	_activa = false
	_raiz.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _ir_al_menu() -> void:
	_activa = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if escena_menu_principal != "" and ResourceLoader.exists(escena_menu_principal):
		get_tree().change_scene_to_file(escena_menu_principal)


func _salir() -> void:
	Config.guardar()
	get_tree().quit()
