shader_type spatial;
// Lo primero que se dibuja: el contorno, muy tenue, de todas las piezas, también las que quedan detrás de otras.
// Encima va el cuerpo translúcido, y por eso se adivinan las patas y las varas a través de los panes y del tablero.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform float presencia = 0.0;
uniform float brillo = 0.055;
varying float alto;

void vertex() { alto = VERTEX.y; }

void fragment() {
	float b = 1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
	float hay = smoothstep(0.0, 0.35, presencia * 1.24 - 0.2 - clamp(alto, 0.0, 0.8) * 0.8);
	ALBEDO = vec3(1.0, 0.62, 0.22) * brillo * hay * (0.06 + 0.94 * b * b) * smoothstep(0.15, 0.55, length(VERTEX));
}
