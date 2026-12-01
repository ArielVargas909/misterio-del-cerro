extends Control
## Menú principal + pantalla de carga.
## Se construye solo al ejecutarse: todo se ajusta desde el Inspector del nodo MenuPrincipal.
## Pon MenuPrincipal.tscn como escena principal en Proyecto > Configuración > Aplicación > Run.

const Config = preload("res://Escenas/config_juego.gd")
const UI = preload("res://Escenas/ui_comun.gd")

# ============================================================
#  JUEGO
# ============================================================
@export_group("Juego")
## Escena que se carga al pulsar Jugar.
@export_file("*.tscn") var escena_juego: String = "res://Escenas/CerroLv12.tscn"

# ============================================================
#  TEXTOS
# ============================================================
@export_group("Textos")
@export var titulo: String = "El Misterio del Cerro Kallani"
## Se muestra bajo el título. Déjalo vacío para ocultarlo.
@export var subtitulo: String = ""
@export var texto_jugar: String = "Jugar"
@export var texto_dificultad: String = "Dificultad"
@export var texto_controles: String = "Controles"
@export var texto_opciones: String = "Opciones"
@export var texto_salir: String = "Salir"
@export var texto_volver: String = "Volver"
@export var texto_cargando: String = "Cargando..."
@export var texto_preparando: String = "Preparando el cerro..."
@export var texto_error_carga: String = "No se pudo cargar la escena del juego. Revisa la ruta en el Inspector."
@export_multiline var texto_lista_controles: String = ""

# ============================================================
#  IMÁGENES
# ============================================================
@export_group("Imágenes")
## Logo del juego (PNG con fondo transparente). Si lo dejas vacío se muestra el título en texto.
@export var logo: Texture2D = null
@export var ancho_logo: float = 560.0
## Imagen de fondo del menú (se ajusta a toda la pantalla).
@export var fondo: Texture2D = null
## Imagen de fondo de la pantalla de carga. Si está vacía usa la del menú.
@export var fondo_carga: Texture2D = null
@export var color_fondo: Color = Color(0.03, 0.03, 0.05, 1.0)
## Oscurece la imagen de fondo para que se lea el texto (0 = nada, 1 = negro).
@export_range(0.0, 1.0, 0.01) var oscurecer_fondo: float = 0.45

# ============================================================
#  ESTILO
# ============================================================
@export_group("Estilo")
@export var fuente: Font = null
@export var color_acento: Color = Color(0.85, 0.65, 0.3, 1.0)
@export var color_titulo: Color = Color(0.95, 0.9, 0.8, 1.0)
@export var tamano_titulo: int = 56
@export var tamano_botones: int = 24
@export var duracion_fundido: float = 0.9

# ============================================================
#  AUDIO
# ============================================================
@export_group("Audio")
## Música del menú y de la pantalla de carga (en bucle).
@export var musica_menu: AudioStream = null
@export_range(-60.0, 6.0, 0.5) var volumen_musica_db: float = -8.0
@export var sonido_click: AudioStream = null
@export_range(-60.0, 6.0, 0.5) var volumen_click_db: float = -4.0

# ============================================================
#  PANTALLA DE CARGA
# ============================================================
@export_group("Pantalla de carga")
## Mínimo de segundos que se ve la pantalla de carga (aunque el juego cargue más rápido).
@export var tiempo_minimo_carga: float = 2.5
## Qué tan rápido se mueve la barra (1 = llena en un segundo).
@export var velocidad_barra: float = 0.6
@export var segundos_por_consejo: float = 4.5
@export_multiline var consejos: Array[String] = [
	"Ladra para espantar a las almas errantes. Dos ladridos seguidos hacen retroceder hasta al Ñaqpa.",
	"Mantén Ctrl para caminar agachado: las almas apenas te notarán.",
	"Cuando la pantalla late y se nubla, algo se acerca. Ladra antes de que te alcance.",
	"Solo puedes llevar un objeto en el hocico. Suéltalo con Q.",
	"Correr con Shift hace ruido y te delata desde lejos.",
	"El aullido espanta a todos de golpe, pero gasta mucha energía.",
]

# --- Estado interno ---
var _fondo_menu: Control = null
var _oscuro: ColorRect = null
var _caja_menu: Control = null
var _caja_opciones: Control = null
var _caja_controles: Control = null
var _boton_jugar: Button = null
var _boton_opciones_volver: Button = null
var _boton_controles_volver: Button = null
var _descripcion_dif: Label = null
var _capa_carga: Control = null
var _barra: ProgressBar = null
var _etiqueta_carga: Label = null
var _etiqueta_consejo: Label = null
var _fundido: ColorRect = null
var _musica: AudioStreamPlayer = null
var _click: AudioStreamPlayer = null
var _cargando: bool = false
var _t_carga: float = 0.0
var _t_consejo: float = 0.0
var _indice_consejo: int = 0
var _progreso: float = 0.0


func _ready() -> void:
	Config.cargar()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS

	_construir_fondo()
	_construir_menu()
	_construir_opciones()
	_construir_controles()
	_construir_carga()
	_construir_audio()
	_construir_fundido()

	_mostrar(_caja_menu)
	set_process(false)


# ============================================================
#  CONSTRUCCIÓN DE LA INTERFAZ
# ============================================================
func _construir_fondo() -> void:
	var base: ColorRect = ColorRect.new()
	base.color = color_fondo
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)

	if fondo != null:
		var imagen: TextureRect = TextureRect.new()
		imagen.texture = fondo
		imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		imagen.set_anchors_preset(Control.PRESET_FULL_RECT)
		imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(imagen)
		_fondo_menu = imagen

	_oscuro = ColorRect.new()
	_oscuro.color = Color(0, 0, 0, oscurecer_fondo if fondo != null else 0.0)
	_oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_oscuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_oscuro)


func _centrar(contenido: Control) -> CenterContainer:
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_child(contenido)
	add_child(centro)
	return centro


func _construir_menu() -> void:
	var columna: VBoxContainer = VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	columna.alignment = BoxContainer.ALIGNMENT_CENTER

	if logo != null:
		var imagen: TextureRect = TextureRect.new()
		imagen.texture = logo
		imagen.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		imagen.custom_minimum_size = Vector2(ancho_logo, 0)
		imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		columna.add_child(imagen)
	else:
		var t: Label = UI.etiqueta(titulo, tamano_titulo, color_titulo, fuente, true)
		t.custom_minimum_size = Vector2(760, 0)
		columna.add_child(t)

	if subtitulo != "":
		columna.add_child(UI.etiqueta(subtitulo, 22, color_titulo.darkened(0.2), fuente, true))

	var separador: Control = Control.new()
	separador.custom_minimum_size = Vector2(0, 18)
	columna.add_child(separador)

	_boton_jugar = UI.boton(texto_jugar, color_acento, fuente, tamano_botones + 4)
	_boton_jugar.pressed.connect(_on_jugar)
	columna.add_child(_boton_jugar)

	# Dificultad
	var caja_dif: VBoxContainer = VBoxContainer.new()
	caja_dif.add_theme_constant_override("separation", 4)
	caja_dif.add_child(UI.etiqueta(texto_dificultad, 18, Color(0.85, 0.85, 0.85), fuente))
	var selector: OptionButton = OptionButton.new()
	for nombre in Config.NOMBRES_DIFICULTAD:
		selector.add_item(nombre)
	selector.selected = Config.dificultad
	selector.custom_minimum_size = Vector2(340, 48)
	UI.estilizar_boton(selector, color_acento, fuente, tamano_botones - 2)
	selector.item_selected.connect(_on_dificultad)
	caja_dif.add_child(selector)
	_descripcion_dif = UI.etiqueta(Config.DESCRIPCIONES_DIFICULTAD[Config.dificultad], 15, Color(0.75, 0.75, 0.75), fuente, true)
	_descripcion_dif.custom_minimum_size = Vector2(340, 0)
	caja_dif.add_child(_descripcion_dif)
	columna.add_child(caja_dif)

	var b_controles: Button = UI.boton(texto_controles, color_acento, fuente, tamano_botones)
	b_controles.pressed.connect(_on_controles)
	columna.add_child(b_controles)

	var b_opciones: Button = UI.boton(texto_opciones, color_acento, fuente, tamano_botones)
	b_opciones.pressed.connect(_on_opciones)
	columna.add_child(b_opciones)

	var b_salir: Button = UI.boton(texto_salir, color_acento, fuente, tamano_botones)
	b_salir.pressed.connect(_on_salir)
	columna.add_child(b_salir)

	_caja_menu = _centrar(columna)


func _construir_opciones() -> void:
	var panel: PanelContainer = UI.panel(Color(0.04, 0.04, 0.06, 0.9), color_acento.darkened(0.3))
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	col.add_child(UI.etiqueta(texto_opciones, 34, color_titulo, fuente))

	var f_vol: Array = UI.fila_slider("Volumen general", 0.0, 1.0, 0.01, Config.volumen_general, fuente, color_acento)
	var s_vol: HSlider = f_vol[1]
	var n_vol: Label = f_vol[2]
	n_vol.text = "%d%%" % int(round(Config.volumen_general * 100.0))
	s_vol.value_changed.connect(func(v: float) -> void:
		Config.volumen_general = v
		Config.aplicar_audio()
		Config.guardar()
		n_vol.text = "%d%%" % int(round(v * 100.0)))
	col.add_child(f_vol[0])

	var f_sens: Array = UI.fila_slider("Sensibilidad del ratón", 0.2, 3.0, 0.05, Config.sensibilidad_mouse, fuente, color_acento)
	var s_sens: HSlider = f_sens[1]
	var n_sens: Label = f_sens[2]
	n_sens.text = "x%.2f" % Config.sensibilidad_mouse
	s_sens.value_changed.connect(func(v: float) -> void:
		Config.sensibilidad_mouse = v
		Config.guardar()
		n_sens.text = "x%.2f" % v)
	col.add_child(f_sens[0])

	var completa: CheckButton = CheckButton.new()
	completa.text = "Pantalla completa"
	completa.button_pressed = Config.pantalla_completa
	completa.add_theme_font_size_override("font_size", 18)
	UI.aplicar_fuente(completa, fuente)
	completa.toggled.connect(func(activo: bool) -> void:
		Config.pantalla_completa = activo
		Config.aplicar_pantalla()
		Config.guardar())
	col.add_child(completa)

	_boton_opciones_volver = UI.boton(texto_volver, color_acento, fuente, tamano_botones - 2)
	_boton_opciones_volver.pressed.connect(_on_volver)
	col.add_child(_boton_opciones_volver)

	panel.add_child(col)
	_caja_opciones = _centrar(panel)


func _construir_controles() -> void:
	var panel: PanelContainer = UI.panel(Color(0.04, 0.04, 0.06, 0.9), color_acento.darkened(0.3))
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	col.add_child(UI.etiqueta(texto_controles, 34, color_titulo, fuente))

	var texto: String = texto_lista_controles if texto_lista_controles != "" else UI.texto_controles_por_defecto()
	var lista: Label = UI.etiqueta(texto, 17, Color(0.9, 0.9, 0.9), fuente, false, HORIZONTAL_ALIGNMENT_LEFT)
	col.add_child(lista)

	_boton_controles_volver = UI.boton(texto_volver, color_acento, fuente, tamano_botones - 2)
	_boton_controles_volver.pressed.connect(_on_volver)
	col.add_child(_boton_controles_volver)

	panel.add_child(col)
	_caja_controles = _centrar(panel)


func _construir_carga() -> void:
	_capa_carga = Control.new()
	_capa_carga.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_carga.mouse_filter = Control.MOUSE_FILTER_STOP
	_capa_carga.visible = false
	add_child(_capa_carga)

	var base: ColorRect = ColorRect.new()
	base.color = color_fondo
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_carga.add_child(base)

	var imagen_fondo: Texture2D = fondo_carga if fondo_carga != null else fondo
	if imagen_fondo != null:
		var imagen: TextureRect = TextureRect.new()
		imagen.texture = imagen_fondo
		imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		imagen.set_anchors_preset(Control.PRESET_FULL_RECT)
		imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_capa_carga.add_child(imagen)
		var vela: ColorRect = ColorRect.new()
		vela.color = Color(0, 0, 0, clampf(oscurecer_fondo + 0.15, 0.0, 0.9))
		vela.set_anchors_preset(Control.PRESET_FULL_RECT)
		vela.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_capa_carga.add_child(vela)

	var margen: MarginContainer = MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 90)
	margen.add_theme_constant_override("margin_right", 90)
	margen.add_theme_constant_override("margin_top", 60)
	margen.add_theme_constant_override("margin_bottom", 70)
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_carga.add_child(margen)

	var col: VBoxContainer = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", 14)
	margen.add_child(col)

	_etiqueta_consejo = UI.etiqueta("", 22, Color(0.92, 0.92, 0.92), fuente, true)
	col.add_child(_etiqueta_consejo)

	_etiqueta_carga = UI.etiqueta(texto_cargando, 26, color_titulo, fuente, false, HORIZONTAL_ALIGNMENT_LEFT)
	col.add_child(_etiqueta_carga)

	_barra = ProgressBar.new()
	_barra.min_value = 0.0
	_barra.max_value = 100.0
	_barra.show_percentage = false
	_barra.custom_minimum_size = Vector2(0, 16)
	_barra.add_theme_stylebox_override("background", UI.estilo(Color(0.1, 0.1, 0.12, 0.85), Color(0.3, 0.3, 0.3, 0.7), 1, 6))
	_barra.add_theme_stylebox_override("fill", UI.estilo(color_acento, color_acento.lightened(0.2), 0, 6))
	col.add_child(_barra)


func _construir_audio() -> void:
	_musica = AudioStreamPlayer.new()
	_musica.name = "MusicaMenu"
	_musica.volume_db = volumen_musica_db
	add_child(_musica)
	if musica_menu != null:
		_musica.stream = musica_menu
		_musica.finished.connect(func() -> void: _musica.play())
		_musica.play()

	_click = AudioStreamPlayer.new()
	_click.name = "Click"
	_click.volume_db = volumen_click_db
	add_child(_click)
	_click.stream = sonido_click


func _construir_fundido() -> void:
	_fundido = ColorRect.new()
	_fundido.color = Color(0, 0, 0, 1)
	_fundido.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fundido)
	var tween: Tween = create_tween()
	tween.tween_property(_fundido, "color:a", 0.0, maxf(0.05, duracion_fundido))
	tween.tween_callback(func() -> void: _fundido.visible = false)


# ============================================================
#  NAVEGACIÓN
# ============================================================
func _mostrar(caja: Control) -> void:
	_caja_menu.visible = (caja == _caja_menu)
	_caja_opciones.visible = (caja == _caja_opciones)
	_caja_controles.visible = (caja == _caja_controles)
	if caja == _caja_menu and _boton_jugar:
		_boton_jugar.grab_focus()
	elif caja == _caja_opciones and _boton_opciones_volver:
		_boton_opciones_volver.grab_focus()
	elif caja == _caja_controles and _boton_controles_volver:
		_boton_controles_volver.grab_focus()


func _sonar_click() -> void:
	if _click and _click.stream:
		_click.play()


func _on_dificultad(indice: int) -> void:
	_sonar_click()
	Config.dificultad = indice
	Config.guardar()
	if _descripcion_dif:
		_descripcion_dif.text = Config.DESCRIPCIONES_DIFICULTAD[indice]


func _on_opciones() -> void:
	_sonar_click()
	_mostrar(_caja_opciones)


func _on_controles() -> void:
	_sonar_click()
	_mostrar(_caja_controles)


func _on_volver() -> void:
	_sonar_click()
	_mostrar(_caja_menu)


func _on_salir() -> void:
	_sonar_click()
	Config.guardar()
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if _cargando:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if not _caja_menu.visible:
			_mostrar(_caja_menu)
			get_viewport().set_input_as_handled()


# ============================================================
#  JUGAR / CARGA
# ============================================================
func _on_jugar() -> void:
	if _cargando:
		return
	_sonar_click()
	if escena_juego == "" or not ResourceLoader.exists(escena_juego):
		printerr("[MenuPrincipal] La escena del juego no existe: ", escena_juego)
		_mostrar_error()
		return

	Config.guardar()
	if ResourceLoader.load_threaded_request(escena_juego) != OK:
		_mostrar_error()
		return

	_cargando = true
	_t_carga = 0.0
	_t_consejo = 0.0
	_progreso = 0.0
	_barra.value = 0.0
	_etiqueta_carga.text = texto_cargando
	_indice_consejo = randi() % maxi(1, consejos.size())
	_mostrar_consejo()
	_caja_menu.visible = false
	_capa_carga.visible = true
	set_process(true)


func _mostrar_error() -> void:
	_capa_carga.visible = true
	_etiqueta_carga.text = texto_error_carga
	await get_tree().create_timer(3.5).timeout
	if not _cargando:
		_capa_carga.visible = false
		_mostrar(_caja_menu)


func _mostrar_consejo() -> void:
	if consejos.is_empty():
		_etiqueta_consejo.text = ""
		return
	_etiqueta_consejo.text = consejos[_indice_consejo % consejos.size()]


func _process(delta: float) -> void:
	if not _cargando:
		return
	_t_carga += delta

	var avance: Array = []
	var estado: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(escena_juego, avance)
	var objetivo: float = 0.0
	if estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if avance.size() > 0:
			objetivo = clampf(float(avance[0]), 0.0, 1.0)
	elif estado == ResourceLoader.THREAD_LOAD_LOADED:
		objetivo = 1.0
	else:
		_cargando = false
		set_process(false)
		_mostrar_error()
		return

	_progreso = move_toward(_progreso, objetivo, delta * velocidad_barra)
	_barra.value = _progreso * 100.0

	_t_consejo += delta
	if _t_consejo >= segundos_por_consejo:
		_t_consejo = 0.0
		_indice_consejo += 1
		_mostrar_consejo()

	if estado == ResourceLoader.THREAD_LOAD_LOADED and _progreso >= 0.999 and _t_carga >= tiempo_minimo_carga:
		_cargando = false
		set_process(false)
		_entrar_al_juego()


func _entrar_al_juego() -> void:
	_etiqueta_carga.text = texto_preparando
	# Dejamos dibujar un par de cuadros antes de que Godot se ocupe de crear el mundo
	await get_tree().process_frame
	await get_tree().process_frame
	var paquete: PackedScene = ResourceLoader.load_threaded_get(escena_juego) as PackedScene
	if paquete == null:
		_mostrar_error()
		return
	get_tree().change_scene_to_packed(paquete)
