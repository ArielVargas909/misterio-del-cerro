extends CanvasLayer
## Menú de pausa: Esc pausa el juego y lo reanuda.
## Continuar / Controles / Opciones / Reiniciar / Menú principal / Salir.
## Todo se ajusta desde el Inspector del nodo MenuPausa.

const Config = preload("res://Escenas/config_juego.gd")
const UI = preload("res://Escenas/ui_comun.gd")

@export_group("General")
## Desactívalo para impedir la pausa (por ejemplo en una cinemática).
@export var permitir_pausa: bool = true
@export_file("*.tscn") var escena_menu_principal: String = "res://Escenas/MenuPrincipal.tscn"
## Segundos para volver a pulsar un botón peligroso (Reiniciar, Menú, Salir) y confirmarlo.
@export var segundos_confirmacion: float = 3.0

@export_group("Textos")
@export var texto_titulo: String = "Pausa"
@export var texto_continuar: String = "Continuar"
@export var texto_controles: String = "Controles"
@export var texto_opciones: String = "Opciones"
@export var texto_reiniciar: String = "Reiniciar partida"
@export var texto_menu: String = "Menú principal"
@export var texto_salir: String = "Salir del juego"
@export var texto_volver: String = "Volver"
@export var texto_confirmar: String = "¿Seguro? Pulsa de nuevo"
@export var texto_dificultad: String = "Dificultad"
@export_multiline var texto_lista_controles: String = ""

@export_group("Estilo")
@export var fuente: Font = null
@export var color_acento: Color = Color(0.85, 0.65, 0.3, 1.0)
@export var color_titulo: Color = Color(0.95, 0.9, 0.8, 1.0)
@export_range(0.0, 1.0, 0.01) var oscurecer_pantalla: float = 0.65
@export var tamano_botones: int = 22

@export_group("Audio")
@export var sonido_click: AudioStream = null
@export_range(-60.0, 6.0, 0.5) var volumen_click_db: float = -4.0

var _raiz: Control = null
var _caja_principal: Control = null
var _caja_opciones: Control = null
var _caja_controles: Control = null
var _boton_continuar: Button = null
var _boton_volver_opciones: Button = null
var _boton_volver_controles: Button = null
var _click: AudioStreamPlayer = null
var _mouse_previo: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
var _pausado: bool = false
var _pendiente: Button = null
var _textos_originales: Dictionary = {}


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("menu_pausa")
	Config.cargar()
	_construir()
	_raiz.visible = false


func _construir() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_raiz)

	var velo: ColorRect = ColorRect.new()
	velo.color = Color(0, 0, 0, oscurecer_pantalla)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_raiz.add_child(velo)

	_caja_principal = _centrar(_crear_principal())
	_caja_opciones = _centrar(_crear_opciones())
	_caja_controles = _centrar(_crear_controles())

	_click = AudioStreamPlayer.new()
	_click.volume_db = volumen_click_db
	_click.stream = sonido_click
	add_child(_click)


func _centrar(contenido: Control) -> CenterContainer:
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_child(contenido)
	_raiz.add_child(centro)
	return centro


func _crear_principal() -> Control:
	var panel: PanelContainer = UI.panel(Color(0.04, 0.04, 0.06, 0.92), color_acento.darkened(0.3))
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.add_child(UI.etiqueta(texto_titulo, 40, color_titulo, fuente))
	col.add_child(UI.etiqueta("%s: %s" % [texto_dificultad, Config.nombre_dificultad()], 16, Color(0.75, 0.75, 0.75), fuente))

	_boton_continuar = UI.boton(texto_continuar, color_acento, fuente, tamano_botones + 2)
	_boton_continuar.pressed.connect(reanudar)
	col.add_child(_boton_continuar)

	var b_controles: Button = UI.boton(texto_controles, color_acento, fuente, tamano_botones)
	b_controles.pressed.connect(func() -> void:
		_sonar()
		_mostrar(_caja_controles))
	col.add_child(b_controles)

	var b_opciones: Button = UI.boton(texto_opciones, color_acento, fuente, tamano_botones)
	b_opciones.pressed.connect(func() -> void:
		_sonar()
		_mostrar(_caja_opciones))
	col.add_child(b_opciones)

	var b_reiniciar: Button = UI.boton(texto_reiniciar, color_acento, fuente, tamano_botones)
	b_reiniciar.pressed.connect(_con_confirmacion.bind(b_reiniciar, _reiniciar))
	col.add_child(b_reiniciar)

	var b_menu: Button = UI.boton(texto_menu, color_acento, fuente, tamano_botones)
	b_menu.pressed.connect(_con_confirmacion.bind(b_menu, _ir_al_menu))
	col.add_child(b_menu)

	var b_salir: Button = UI.boton(texto_salir, color_acento, fuente, tamano_botones)
	b_salir.pressed.connect(_con_confirmacion.bind(b_salir, _salir))
	col.add_child(b_salir)

	panel.add_child(col)
	return panel


func _crear_opciones() -> Control:
	var panel: PanelContainer = UI.panel(Color(0.04, 0.04, 0.06, 0.92), color_acento.darkened(0.3))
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

	_boton_volver_opciones = UI.boton(texto_volver, color_acento, fuente, tamano_botones - 2)
	_boton_volver_opciones.pressed.connect(func() -> void:
		_sonar()
		_mostrar(_caja_principal))
	col.add_child(_boton_volver_opciones)

	panel.add_child(col)
	return panel


func _crear_controles() -> Control:
	var panel: PanelContainer = UI.panel(Color(0.04, 0.04, 0.06, 0.92), color_acento.darkened(0.3))
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	col.add_child(UI.etiqueta(texto_controles, 34, color_titulo, fuente))
	var texto: String = texto_lista_controles if texto_lista_controles != "" else UI.texto_controles_por_defecto()
	col.add_child(UI.etiqueta(texto, 17, Color(0.9, 0.9, 0.9), fuente, false, HORIZONTAL_ALIGNMENT_LEFT))
	_boton_volver_controles = UI.boton(texto_volver, color_acento, fuente, tamano_botones - 2)
	_boton_volver_controles.pressed.connect(func() -> void:
		_sonar()
		_mostrar(_caja_principal))
	col.add_child(_boton_volver_controles)
	panel.add_child(col)
	return panel


# ============================================================
#  PAUSAR / REANUDAR
# ============================================================
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		return
	if _pantalla_final_activa():
		return
	if not _pausado:
		if not permitir_pausa:
			return
		pausar()
	elif not _caja_principal.visible:
		_sonar()
		_mostrar(_caja_principal)
	else:
		reanudar()
	get_viewport().set_input_as_handled()


func _pantalla_final_activa() -> bool:
	var pantalla: Node = get_tree().get_first_node_in_group("pantalla_final")
	return pantalla != null and pantalla.has_method("esta_activa") and pantalla.esta_activa()


func pausar() -> void:
	if _pausado:
		return
	_pausado = true
	_mouse_previo = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_restaurar_botones()
	_raiz.visible = true
	_mostrar(_caja_principal)


func reanudar() -> void:
	if not _pausado:
		return
	_sonar()
	_pausado = false
	_restaurar_botones()
	_raiz.visible = false
	get_tree().paused = false
	if _mouse_previo == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _mostrar(caja: Control) -> void:
	_caja_principal.visible = (caja == _caja_principal)
	_caja_opciones.visible = (caja == _caja_opciones)
	_caja_controles.visible = (caja == _caja_controles)
	_restaurar_botones()
	if caja == _caja_principal:
		_boton_continuar.grab_focus()
	elif caja == _caja_opciones:
		_boton_volver_opciones.grab_focus()
	else:
		_boton_volver_controles.grab_focus()


func _sonar() -> void:
	if _click and _click.stream:
		_click.play()


# ============================================================
#  BOTONES CON CONFIRMACIÓN
# ============================================================
func _con_confirmacion(boton: Button, accion: Callable) -> void:
	_sonar()
	if _pendiente == boton:
		_restaurar_botones()
		accion.call()
		return
	_restaurar_botones()
	_pendiente = boton
	_textos_originales[boton] = boton.text
	boton.text = texto_confirmar
	var caducado: Button = boton
	await get_tree().create_timer(segundos_confirmacion).timeout
	if _pendiente == caducado:
		_restaurar_botones()


func _restaurar_botones() -> void:
	for boton in _textos_originales.keys():
		if is_instance_valid(boton):
			(boton as Button).text = _textos_originales[boton]
	_textos_originales.clear()
	_pendiente = null


# ============================================================
#  ACCIONES
# ============================================================
func _reiniciar() -> void:
	_pausado = false
	get_tree().paused = false
	_raiz.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().reload_current_scene()


func _ir_al_menu() -> void:
	_pausado = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if escena_menu_principal != "" and ResourceLoader.exists(escena_menu_principal):
		get_tree().change_scene_to_file(escena_menu_principal)
	else:
		printerr("[MenuPausa] No existe la escena del menú principal: ", escena_menu_principal)


func _salir() -> void:
	Config.guardar()
	get_tree().quit()
