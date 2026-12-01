extends VBoxContainer

var slots_visuales: Array = []

func _ready() -> void:
	slots_visuales = get_children()
	var jugador = get_tree().get_first_node_in_group("jugador")
	if jugador and "inventario" in jugador:
		actualizar_inventario_visual(jugador.inventario, jugador.slot_seleccionado)

func actualizar_inventario_visual(inventario_datos: Array, slot_activo: int) -> void:
	for i in range(slots_visuales.size()):
		if i < inventario_datos.size():
			var slot_panel = slots_visuales[i] as Panel
			if slot_panel:
				var estilo = StyleBoxFlat.new()
				if inventario_datos[i] != "":
					estilo.bg_color = Color(0.3, 0.3, 0.3, 0.9) if i != slot_activo else Color(0.9, 0.8, 0.2, 0.9)
				else:
					estilo.bg_color = Color(0.15, 0.15, 0.15, 0.7) if i != slot_activo else Color(0.7, 0.6, 0.1, 0.9)
				
				estilo.border_width_left = 3
				estilo.border_width_right = 3
				estilo.border_width_top = 3
				estilo.border_width_bottom = 3
				estilo.border_color = Color.WHITE if i == slot_activo else Color.BLACK
				slot_panel.add_theme_stylebox_override("panel", estilo)
