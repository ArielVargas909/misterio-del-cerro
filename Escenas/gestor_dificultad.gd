extends Node
## Aplica la dificultad elegida en el menú principal al mapa.
## Colócalo una vez en el mapa. Edita cada perfil desde el Inspector (lista "perfiles").
##
## Aplica los multiplicadores a: fantasmas, Ñaqpa, daño al alma, coste de energía
## y a ControlFantasmas (frecuencia / cantidad de apariciones).

const Config = preload("res://Escenas/config_juego.gd")

## Un perfil por dificultad, en este orden: Fácil, Normal, Difícil, Pesadilla.
@export var perfiles: Array[Resource] = []
## -1 = usar la dificultad elegida en el menú. 0..3 = forzar una (útil para probar el mapa).
@export var forzar_dificultad: int = -1


func _ready() -> void:
	Config.cargar()
	call_deferred("_aplicar")


func _aplicar() -> void:
	if perfiles.is_empty():
		printerr("[GestorDificultad] No hay perfiles asignados; se usan valores normales.")
		return

	var indice: int = forzar_dificultad if forzar_dificultad >= 0 else Config.dificultad
	indice = clampi(indice, 0, perfiles.size() - 1)
	var perfil: Resource = perfiles[indice]
	if perfil == null:
		return

	Config.mult_velocidad_enemigos = _valor(perfil, "vel_enemigos")
	Config.mult_reaccion = _valor(perfil, "reaccion")
	Config.mult_deteccion = _valor(perfil, "deteccion")
	Config.mult_dano_alma = _valor(perfil, "dano_alma")
	Config.mult_costo_energia = _valor(perfil, "costo_energia")
	Config.mult_duracion_alma = _valor(perfil, "duracion_alma")

	var frecuencia: float = _valor(perfil, "frecuencia_apariciones")
	var cantidad: float = _valor(perfil, "cantidad_fantasmas")
	var errantes: float = _valor(perfil, "cantidad_errantes")

	var control: Node = get_tree().get_first_node_in_group("control_fantasmas")
	if control:
		control.intervalo_min = control.intervalo_min / maxf(0.1, frecuencia)
		control.intervalo_max = control.intervalo_max / maxf(0.1, frecuencia)
		control.max_fantasmas_cercanos = maxi(1, roundi(control.max_fantasmas_cercanos * cantidad))
		control.errantes_max = maxi(0, roundi(control.errantes_max * errantes))
		control.errantes_cantidad_inicial = maxi(0, roundi(control.errantes_cantidad_inicial * errantes))

	print("[GestorDificultad] Dificultad aplicada: ", perfil.get("nombre"))


func _valor(perfil: Resource, campo: String) -> float:
	var v: Variant = perfil.get(campo)
	if v == null:
		return 1.0
	return float(v)
