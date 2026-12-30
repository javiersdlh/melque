shader_type spatial;
// Unas pocas motas de polvo que flotan alrededor de la mesa y cogen su luz.
// VERTEX: su sitio en la mesa. UV: esquina del cuadradito. COLOR: azar de cada una.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://secretos/ventana.gdshaderinc"

uniform float brillo = 0.30;
varying float fuerza;

void vertex() {
	float w = TIME * (0.20 + 0.25 * COLOR.b) + COLOR.g * TAU;
	vec3 p = vec3(VERTEX.x * 1.25 + 0.12 * sin(w), mix(VERTEX.y, 0.75, 0.4) + 0.20 * sin(w * 0.7 + COLOR.r * 9.0), VERTEX.z * 2.0 + 0.12 * cos(w * 1.1));
	fuerza = COLOR.a < 0.07 ? 0.55 * (0.55 + 0.45 * sin(w * 2.0)) : 0.0;
	vec4 c = MODELVIEW_MATRIX * vec4(p, 1.0);
	c.xy += UV * (0.0055 + 0.0055 * COLOR.b * COLOR.b) * step(0.002, fuerza);
	POSITION = PROJECTION_MATRIX * c;
}

void fragment() {
	float d = dot(UV, UV);
	float m = ventana(SCREEN_UV, texture(fondo_prof, SCREEN_UV).r, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	ALBEDO = vec3(1.0, 0.66, 0.26) * brillo * fuerza * m * (exp(-d * 9.0) + 0.25 * exp(-d * 2.5) * (1.0 - smoothstep(0.6, 1.0, d)));
}