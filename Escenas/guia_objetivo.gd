extends Node3D
## Guía hacia un objetivo (un pozo, el Yatiri, una casa...).
##
## - Dibuja un marcador (columna de luz + etiqueta) sobre el objetivo.
## - Mientras el jugador camina, va mostrando pistas en el cuadro de texto:
##   "creo que no era por aquí...", "creo que era más a la derecha", "ya casi llego"...
## - Se enciende / apaga con eventos que emite el mapa (ver activar_con_evento).
##
## Coloca uno por cada objetivo, asigna "objetivo" en el Inspector y listo.
## Eventos que emite el mapa: inicio_juego, agua_obtenida, yatiri_alcanzado,
## perro_listo, objeto_recogido, mision_completa (puedes inventar los tuyos con
## emitir_evento("mi_evento") en el nodo raíz del mapa).

enum Seguir { HUMANO, PERRO, CUALQUIERA }
enum CondicionObjeto { DA_IGUAL, SOLO_SI_LLEVA_OBJETO, SOLO_SI_NO_LLEVA_OBJETO }

# ============================================================
#  OBJETIVO Y ACTIVACIÓN
# ============================================================
@export_group("Objetivo")
## Nodo hacia el que guía (arrastra aquí el Pozo, el Yatiri, la Casa...).
@export var objetivo: Node3D = null
## Qué personaje debe estar en juego para dar pistas.
@export var seguir_a: Seguir = Seguir.CUALQUIERA
@export var condicion_objeto: CondicionObjeto = CondicionObjeto.DA_IGUAL
## Si está marcado, la guía está encendida desde que empieza el mapa.
@export var activa_al_iniciar: bool = false
## Eventos que ENCIENDEN la guía (separados por coma en la lista).
@export var activar_con_evento: Array[String] = []
## Eventos que APAGAN la guía.
@export var desactivar_con_evento: Array[String] = []
## Distancia (m) a la que se considera "llegado": la guía se apaga sola. 0 = no se apaga sola.
@export var distancia_llegada: float = 0.0

# ============================================================
#  MARCADOR VISUAL
# ============================================================
@export_group("Marcador")
@export var mostrar_marcador: bool = true
@export var color_marcador: Color = Color(0.4, 0.9, 1.0, 1.0)
@export var altura_columna: float = 40.0
@export var radio_columna: float = 0.25
@export_range(0.0, 1.0, 0.01) var opacidad_columna: float = 0.35
@export var luz_marcador: bool = true
@export var energia_luz: float = 4.0
@export var rango_luz: float = 9.0
@export var mostrar_etiqueta: bool = true
@export var texto_etiqueta: String = "Objetivo"
## Multiplicador del tamaño del texto sobre el marcador.
@export var tamano_etiqueta: float = 1.0
## El marcador solo se ve si estás más lejos que esto (0 = siempre se ve).
@export var marcador_visible_desde: float = 0.0
## El marcador se oculta si estás más cerca que esto (0 = no se oculta).
@export var marcador_oculto_dentro_de: float = 0.0
## Pequeño desplazamiento del marcador respecto al objetivo.
@export var desplazamiento_marcador: Vector3 = Vector3.ZERO

# ============================================================
#  PISTAS EN TEXTO
# ============================================================
@export_group("Pistas")
@export var pistas_activas: bool = true
## Espera antes de la primera pista (segundos).
@export var retraso_inicial: float = 10.0
## Tiempo entre pistas (segundos).
@export var intervalo_pistas: float = 7.0
## Cuánto dura cada pista en pantalla.
@export var duracion_pista: float = 4.5
## Cuántos metros hay que acercarse/alejarse entre pistas para notar el cambio.
@export var umbral_cambio_distancia: float = 3.0
## Ángulo (grados) a partir del cual el objetivo está "claramente" a un lado.
@export var angulo_lado: float = 25.0
## Ángulo (grados) a partir del cual vas claramente mal orientado.
@export var angulo_mal_rumbo: float = 75.0
## Ángulo (grados) a partir del cual el objetivo queda a tu espalda.
@export var angulo_espalda: float = 140.0
## Distancia (m) a la que ya dice que está cerca.
@export var distancia_cerca: float = 35.0
## Cada cuántas pistas de "vas bien" se permite decir una (evita repetir siempre).
@export var frecuencia_animo: int = 2

@export_group("Textos de las pistas")
@export_multiline var textos_alejando: Array[String] = [
	"*(Creo que no era por aquí... me estoy alejando demasiado.)*",
	"*(Esto no me suena. Siento que voy en dirección contraria.)*",
	"*(Me estoy alejando... tengo que haberme equivocado.)*",
]
@export_multiline var textos_izquierda: Array[String] = [
	"*(Creo que era un poco más a la izquierda...)*",
	"*(Si mal no recuerdo, quedaba hacia la izquierda.)*",
]
@export_multiline var textos_derecha: Array[String] = [
	"*(Creo que era un poco más a la derecha...)*",
	"*(Si mal no recuerdo, quedaba hacia la derecha.)*",
]
@export_multiline var textos_atras: Array[String] = [
	"*(Me parece que quedaba por detrás... tengo que dar la vuelta.)*",
	"*(Creo que ya me pasé. Debería volver sobre mis pasos.)*",
]
@export_multiline var textos_acercando: Array[String] = [
	"*(Sí... por aquí me suena. Voy por buen camino.)*",
	"*(Creo que me estoy acercando.)*",
]
@export_multiline var textos_cerca: Array[String] = [
	"*(Ya casi llego... debe estar muy cerca.)*",
	"*(Siento que es por aquí. Ya falta poco.)*",
]

var activa: bool = false
var _marcador: Node3D = null
var _columna: MeshInstance3D = null
var _luz: OmniLight3D = null
var _etiqueta: Label3D = null
var _t_pista: float = 0.0
var _dist_anterior: float = -1.0
var _pistas_de_animo: int = 0
var _ultimo_texto: String = ""
var _id_texto: int = 0
var _t_marcador: float = 0.0


func _ready() -> void:
	add_to_group("guias_objetivo")
	_crear_marcador()
	if activa_al_iniciar:
		activar()
	else:
		_aplicar_visibilidad(false)
	set_process(true)


# ============================================================
#  ACTIVAR / DESACTIVAR
# ============================================================
func activar() -> void:
	if activa:
		return
	activa = true
	_t_pista = retraso_inicial
	_dist_anterior = -1.0
	_aplicar_visibilidad(true)


func desactivar() -> void:
	activa = false
	_aplicar_visibilidad(false)


## Lo llama el mapa (por grupo) cuando ocurre un evento del juego.
func recibir_evento(nombre: String) -> void:
	if nombre in desactivar_con_evento:
		desactivar()
	if nombre in activar_con_evento:
		activar()


# ============================================================
#  MARCADOR
# ============================================================
func _crear_marcador() -> void:
	_marcador = Node3D.new()
	_marcador.name = "Marcador"
	_marcador.top_level = true
	add_child(_marcador)

	_columna = MeshInstance3D.new()
	var malla: CylinderMesh = CylinderMesh.new()
	malla.top_radius = radio_columna
	malla.bottom_radius = radio_columna
	malla.height = altura_columna
	malla.radial_segments = 12
	malla.rings = 1
	_columna.mesh = malla
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color_marcador.r, color_marcador.g, color_marcador.b, opacidad_columna)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = false
	_columna.material_override = material
	_columna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_columna.position = Vector3(0.0, altura_columna * 0.5, 0.0)
	_marcador.add_child(_columna)

	_luz = OmniLight3D.new()
	_luz.light_color = color_marcador
	_luz.light_energy = energia_luz
	_luz.omni_range = rango_luz
	_luz.position = Vector3(0.0, 1.5, 0.0)
	_luz.shadow_enabled = false
	_marcador.add_child(_luz)

	_etiqueta = Label3D.new()
	_etiqueta.text = texto_etiqueta
	_etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiqueta.no_depth_test = true
	_etiqueta.fixed_size = true
	_etiqueta.pixel_size = 0.0012 * tamano_etiqueta
	_etiqueta.modulate = color_marcador
	_etiqueta.outline_size = 8
	_etiqueta.position = Vector3(0.0, 3.0, 0.0)
	_marcador.add_child(_etiqueta)


func _aplicar_visibilidad(valor: bool) -> void:
	if _marcador == null:
		return
	var ver: bool = valor and mostrar_marcador
	_columna.visible = ver
	_luz.visible = ver and luz_marcador
	_etiqueta.visible = ver and mostrar_etiqueta


func _posicionar_marcador() -> void:
	if objetivo == null or not is_instance_valid(objetivo):
		return
	_marcador.global_position = objetivo.global_position + desplazamiento_marcador


# ============================================================
#  PROCESO
# ============================================================
func _process(delta: float) -> void:
	if not activa:
		return
	if objetivo == null or not is_instance_valid(objetivo):
		return

	var jugador: Node3D = _jugador_actual()
	_posicionar_marcador()
	if jugador == null or not _cumple_condicion(jugador):
		_aplicar_visibilidad(false)
		return

	var dist: float = _distancia_plana(jugador.global_position, objetivo.global_position)

	# ¿Llegó? La guía se apaga sola
	if distancia_llegada > 0.0 and dist <= distancia_llegada:
		desactivar()
		return

	# Marcador: visibilidad por distancia
	_t_marcador -= delta
	if _t_marcador <= 0.0:
		_t_marcador = 0.25
		var ver: bool = mostrar_marcador
		if marcador_visible_desde > 0.0 and dist < marcador_visible_desde:
			ver = false
		if marcador_oculto_dentro_de > 0.0 and dist < marcador_oculto_dentro_de:
			ver = false
		_columna.visible = ver
		_luz.visible = ver and luz_marcador
		_etiqueta.visible = ver and mostrar_etiqueta

	# Pistas
	if not pistas_activas:
		return
	_t_pista -= delta
	if _t_pista > 0.0:
		return
	_t_pista = intervalo_pistas
	_dar_pista(jugador, dist)


func _jugador_actual() -> Node3D:
	var perro: Node = get_tree().get_first_node_in_group("perro")
	var perro_activo: bool = perro != null and perro.is_processing()
	var humano: Node = get_tree().current_scene.get_node_or_null("JugadorH")
	var humano_activo: bool = humano != null and humano.is_processing() and (humano as Node3D).visible

	match seguir_a:
		Seguir.HUMANO:
			return humano as Node3D if humano_activo else null
		Seguir.PERRO:
			return perro as Node3D if perro_activo else null
		_:
			if perro_activo:
				return perro as Node3D
			if humano_activo:
				return humano as Node3D
	return null


func _cumple_condicion(jugador: Node3D) -> bool:
	if condicion_objeto == CondicionObjeto.DA_IGUAL:
		return true
	var lleva: bool = false
	if jugador.has_method("lleva_objeto"):
		lleva = jugador.lleva_objeto()
	if condicion_objeto == CondicionObjeto.SOLO_SI_LLEVA_OBJETO:
		return lleva
	return not lleva


func _distancia_plana(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ============================================================
#  PISTAS
# ============================================================
func _dar_pista(jugador: Node3D, dist: float) -> void:
	var camara: Camera3D = get_viewport().get_camera_3d()
	var adelante: Vector3 = -jugador.global_transform.basis.z
	if camara:
		adelante = -camara.global_transform.basis.z
	adelante.y = 0.0
	var hacia: Vector3 = objetivo.global_position - jugador.global_position
	hacia.y = 0.0
	if adelante.length() < 0.01 or hacia.length() < 0.01:
		return
	adelante = adelante.normalized()
	hacia = hacia.normalized()

	# Ángulo firmado: positivo = objetivo a la IZQUIERDA, negativo = a la DERECHA
	var angulo: float = rad_to_deg(adelante.signed_angle_to(hacia, Vector3.UP))
	var abs_angulo: float = absf(angulo)

	var cambio: float = 0.0 if _dist_anterior < 0.0 else dist - _dist_anterior
	_dist_anterior = dist

	var texto: String = ""
	var alejando: bool = cambio > umbral_cambio_distancia
	var acercando: bool = cambio < -umbral_cambio_distancia

	if dist <= distancia_cerca:
		texto = _elegir(textos_cerca)
		if abs_angulo > angulo_lado:
			texto += "\n" + _texto_lado(angulo, abs_angulo)
	elif abs_angulo >= angulo_mal_rumbo or (alejando and abs_angulo > angulo_lado):
		if alejando or abs_angulo >= angulo_mal_rumbo:
			texto = _elegir(textos_alejando)
		texto += "\n" + _texto_lado(angulo, abs_angulo)
	elif abs_angulo > angulo_lado:
		texto = _texto_lado(angulo, abs_angulo)
	elif acercando:
		_pistas_de_animo += 1
		if frecuencia_animo <= 1 or _pistas_de_animo % frecuencia_animo == 0:
			texto = _elegir(textos_acercando)

	texto = texto.strip_edges()
	if texto != "":
		_mostrar(texto)


func _texto_lado(angulo: float, abs_angulo: float) -> String:
	if abs_angulo >= angulo_espalda:
		return _elegir(textos_atras)
	return _elegir(textos_izquierda if angulo > 0.0 else textos_derecha)


func _elegir(lista: Array[String]) -> String:
	if lista.is_empty():
		return ""
	return lista.pick_random()


func _mostrar(texto: String) -> void:
	var etiqueta: Label = get_tree().current_scene.get_node_or_null("CanvasLayer/Label") as Label
	if etiqueta == null:
		return
	# No pisamos diálogos ni otros mensajes que estén en pantalla
	if etiqueta.text != "" and etiqueta.text != _ultimo_texto:
		return
	etiqueta.text = texto
	_ultimo_texto = texto
	_id_texto += 1
	var id: int = _id_texto
	await get_tree().create_timer(duracion_pista).timeout
	if id == _id_texto and etiqueta.text == texto:
		etiqueta.text = ""
