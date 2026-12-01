shader_type canvas_item;

// Visión nocturna del perro: aclara la escena oscura y la tiñe de verde,
// con viñeta y un ligero grano/scanlines para que se sienta como "modo noche".

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float intensidad : hint_range(0.0, 1.0) = 1.0;
uniform float brillo : hint_range(0.0, 6.0) = 3.0;
uniform vec3 color_vision : source_color = vec3(0.35, 1.0, 0.45);

float ruido(vec2 uv, float t) {
	return fract(sin(dot(uv * t, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 escena = texture(screen_tex, SCREEN_UV).rgb;
	float luminancia = dot(escena, vec3(0.299, 0.587, 0.114));
	float realzada = clamp(luminancia * brillo, 0.0, 1.0);
	vec3 vision = color_vision * realzada;

	vec2 centro = SCREEN_UV - vec2(0.5);
	float vineta = smoothstep(0.75, 0.3, length(centro));
	vision *= mix(0.3, 1.0, vineta);

	float grano = (ruido(SCREEN_UV, TIME * 60.0) - 0.5) * 0.06;
	vision += grano;

	float linea = sin(SCREEN_UV.y * 400.0 + TIME * 4.0) * 0.02;
	vision -= linea;

	COLOR = vec4(mix(escena, vision, intensidad), 1.0);
}
