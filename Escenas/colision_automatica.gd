extends StaticBody3D

# Genera colisión real (trimesh, no una caja que bloquea todo) a partir de cada
# MeshInstance3D que cuelgue de este StaticBody3D, para poder ENTRAR a la
# construcción y no solo chocar contra un bloque cerrado.
# También ajusta la altura (Y) al terreno automáticamente usando Terrain3D,
# así no hace falta adivinar la altura exacta al colocar la casa/ruina en el mapa.
#
# Si ya tienes tus propios CollisionShape3D hechos a mano y quieres conservarlos,
# quita este script o pon @export var generar_automaticamente = false.

@export var generar_automaticamente: bool = true
@export var ajustar_altura_al_terreno: bool = true
@export var offset_altura: float = 0.0

func _ready() -> void:
	if ajustar_altura_al_terreno:
		_ajustar_altura()
	if generar_automaticamente:
		_generar_colision(self)

func _ajustar_altura() -> void:
	var escena_actual = get_tree().current_scene
	if not escena_actual or not escena_actual.has_node("Terrain3D"):
		return
	var terreno = escena_actual.get_node("Terrain3D")
	if terreno and terreno.has_method("get_height"):
		var altura = terreno.get_height(global_position)
		if not is_nan(altura):
			global_position.y = altura + offset_altura

func _generar_colision(nodo: Node) -> void:
	for hijo in nodo.get_children():
		if hijo is MeshInstance3D and hijo.mesh:
			var forma = hijo.mesh.create_trimesh_shape()
			if forma:
				var colision = CollisionShape3D.new()
				colision.name = hijo.name + "_ColisionAuto"
				colision.shape = forma
				colision.transform = hijo.transform
				hijo.get_parent().add_child(colision)
		_generar_colision(hijo)
