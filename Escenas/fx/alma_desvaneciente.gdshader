shader_type canvas_item;

// Viñeta oscura y fría que se cierra desde los bordes cuando el ajayu del perro se desvanece.
// No lee la pantalla (no hace falta BackBufferCopy). Lo controla perro.gd desde el Inspector.

uniform float intensidad : hint_range(0.0, 1.0) = 0.0;
uniform float tiempo = 0.0;
uniform float parpadeo : hint_range(0.0, 1.0) = 0.5;
uniform vec3 color_vineta : source_color = vec3(0.02, 0.04, 0.07);

void fragment() {
	float d = length(UV - vec2(0.5)) * 1.41421;
	float borde = smoothstep(0.3, 1.0, d);

	// Latido irregular: la visión "flaquea"
	float flaqueo = 0.5 + 0.5 * sin(tiempo * 5.0) * sin(tiempo * 1.7 + 1.3);
	float fuerza = intensidad * (1.0 - parpadeo * 0.35 * flaqueo);

	float alfa = clamp(borde * fuerza * 1.1 + fuerza * 0.14, 0.0, 0.96);
	COLOR = vec4(color_vineta, alfa);
}
