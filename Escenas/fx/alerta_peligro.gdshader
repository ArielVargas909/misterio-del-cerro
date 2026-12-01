shader_type canvas_item;

// Aviso de peligro cercano: desenfoque suave en los bordes + viñeta roja
// que "late" (palpitaciones). Todo se controla desde el nodo AlertaPeligro
// (alerta_peligro.gd), no hace falta tocar este archivo.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float intensidad : hint_range(0.0, 1.0) = 0.0;
uniform float fase = 0.0;
uniform float desenfoque_maximo : hint_range(0.0, 12.0) = 4.0;
uniform float fuerza_vineta : hint_range(0.0, 1.0) = 0.7;
uniform float oscurecimiento : hint_range(0.0, 1.0) = 0.25;
uniform vec3 color_alerta : source_color = vec3(0.6, 0.02, 0.02);

void fragment() {
	vec2 uv = SCREEN_UV;

	// Pulso tipo latido (0..1)
	float latido = pow(0.5 + 0.5 * sin(fase), 3.0);
	float fuerza = intensidad * (0.55 + 0.45 * latido);

	// 0 en el centro, 1 en los bordes
	float borde = smoothstep(0.15, 0.85, length(uv - vec2(0.5)) * 1.35);

	// Desenfoque: más fuerte hacia los bordes, centro casi nítido
	vec2 px = SCREEN_PIXEL_SIZE * desenfoque_maximo * fuerza * (0.35 + 0.65 * borde);
	vec3 col = texture(screen_tex, uv).rgb * 0.2;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		vec2 dir = vec2(cos(a), sin(a));
		col += texture(screen_tex, uv + dir * px).rgb * 0.05;
		col += texture(screen_tex, uv + dir * px * 2.0).rgb * 0.05;
	}

	// Oscurecer un poco toda la imagen y teñir de rojo los bordes al ritmo del latido
	col *= (1.0 - oscurecimiento * fuerza);
	float vineta = borde * intensidad * fuerza_vineta * (0.4 + 0.6 * latido);
	col = mix(col, color_alerta, clamp(vineta, 0.0, 1.0));

	COLOR = vec4(col, 1.0);
}
