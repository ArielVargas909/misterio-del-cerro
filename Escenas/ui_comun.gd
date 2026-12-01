extends RefCounted
## Utilidades para construir menús con estilo (las usan el menú principal, la pausa y las pantallas de fin).

static func estilo(fondo: Color, borde: Color, grosor: int = 2, radio: int = 8) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(grosor)
	s.set_corner_radius_all(radio)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


static func aplicar_fuente(control: Control, fuente: Font) -> void:
	if fuente != null:
		control.add_theme_font_override("font", fuente)


static func estilizar_boton(boton: Button, acento: Color, fuente: Font, tam: int = 22) -> void:
	boton.add_theme_stylebox_override("normal", estilo(Color(0.05, 0.05, 0.07, 0.78), acento.darkened(0.45)))
	boton.add_theme_stylebox_override("hover", estilo(acento.darkened(0.6), acento))
	boton.add_theme_stylebox_override("pressed", estilo(acento.darkened(0.35), acento.lightened(0.2)))
	boton.add_theme_stylebox_override("focus", estilo(acento.darkened(0.6), acento.lightened(0.3)))
	boton.add_theme_stylebox_override("disabled", estilo(Color(0.1, 0.1, 0.1, 0.5), Color(0.3, 0.3, 0.3, 0.5)))
	boton.add_theme_color_override("font_color", Color(0.92, 0.92, 0.92))
	boton.add_theme_color_override("font_hover_color", Color.WHITE)
	boton.add_theme_color_override("font_pressed_color", Color.WHITE)
	boton.add_theme_color_override("font_focus_color", Color.WHITE)
	boton.add_theme_font_size_override("font_size", tam)
	aplicar_fuente(boton, fuente)
	boton.focus_mode = Control.FOCUS_ALL
	boton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func boton(texto: String, acento: Color, fuente: Font, tam: int = 22, ancho: float = 340.0) -> Button:
	var b: Button = Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(ancho, 52)
	estilizar_boton(b, acento, fuente, tam)
	return b


static func etiqueta(texto: String, tam: int, color: Color, fuente: Font, ajustar: bool = false,
		alineacion: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: Label = Label.new()
	l.text = texto
	l.horizontal_alignment = alineacion
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", maxi(2, int(tam / 8.0)))
	if ajustar:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aplicar_fuente(l, fuente)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func panel(fondo: Color, borde: Color) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var s: StyleBoxFlat = estilo(fondo, borde, 2, 12)
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 22
	s.content_margin_bottom = 22
	p.add_theme_stylebox_override("panel", s)
	return p


## Fila "título + deslizador + valor". Devuelve [contenedor, slider, etiqueta_valor].
static func fila_slider(titulo: String, minimo: float, maximo: float, paso: float, valor: float,
		fuente: Font, acento: Color) -> Array:
	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 4)
	var cabecera: HBoxContainer = HBoxContainer.new()
	var nombre: Label = etiqueta(titulo, 18, Color(0.9, 0.9, 0.9), fuente, false, HORIZONTAL_ALIGNMENT_LEFT)
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var numero: Label = etiqueta("", 18, acento.lightened(0.3), fuente, false, HORIZONTAL_ALIGNMENT_RIGHT)
	cabecera.add_child(nombre)
	cabecera.add_child(numero)
	var slider: HSlider = HSlider.new()
	slider.min_value = minimo
	slider.max_value = maximo
	slider.step = paso
	slider.value = valor
	slider.custom_minimum_size = Vector2(340, 24)
	slider.focus_mode = Control.FOCUS_ALL
	caja.add_child(cabecera)
	caja.add_child(slider)
	return [caja, slider, numero]


static func texto_controles_por_defecto() -> String:
	return "PERRO\n" \
		+ "  W A S D ........ moverse\n" \
		+ "  Shift .......... correr (hace ruido)\n" \
		+ "  Ctrl ........... caminar agachado (sigilo)\n" \
		+ "  Espacio ........ saltar\n" \
		+ "  Clic izquierdo . ladrar (espanta fantasmas; dos seguidos, al Ñaqpa)\n" \
		+ "  Clic derecho ... aullar (espanta a todos, gasta mucha energía)\n" \
		+ "  E / Q .......... tomar / soltar objeto (solo uno en el hocico)\n" \
		+ "  R .............. volver al último punto seguro\n\n" \
		+ "HUMANO\n" \
		+ "  W A S D ........ moverse\n" \
		+ "  F .............. linterna\n" \
		+ "  E / Q .......... tomar / soltar objeto\n" \
		+ "  1 - 9 .......... elegir objeto del inventario\n" \
		+ "  R .............. volver al último punto seguro\n\n" \
		+ "GENERAL\n" \
		+ "  Esc ............ pausa"
