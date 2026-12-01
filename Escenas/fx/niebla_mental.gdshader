shader_type canvas_item;

// La visión del humano se va "nublando" (desenfoque + oscurecimiento + viñeta roja)
// mientras el Ñaqpa está cerca. intensidad va de 0 (normal) a 1 (casi ciego de miedo).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float intensidad : hint_range(0.0, 1.0) = 0.0;
uniform vec3 color_niebla : source_color = vec3(0.05, 0.02, 0.02);

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 pixel = SCREEN_PIXEL_SIZE * mix(0.0, 6.0, intensidad);

	vec3 muestra = vec3(0.0);
	float total = 0.0;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			vec2 desplazamiento = vec2(float(x), float(y)) * pixel;
			muestra += texture(screen_tex, uv + desplazamiento).rgb;
			total += 1.0;
		}
	}
	muestra /= total;

	float gris = dot(muestra, vec3(0.299, 0.587, 0.114));
	vec3 desaturado = mix(muestra, vec3(gris), intensidad * 0.7);
	vec3 final_color = mix(desaturado, color_niebla, intensidad * 0.55);

	vec2 centro = uv - vec2(0.5);
	float vineta = smoothstep(0.15, 0.75, length(centro)) * intensidad;
	final_color = mix(final_color, color_niebla, vineta);

	float latido = 1.0 + sin(TIME * 6.0) * 0.03 * intensidad;
	final_color *= latido;

	COLOR = vec4(final_color, 1.0);
}
