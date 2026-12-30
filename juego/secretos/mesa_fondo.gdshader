shader_type spatial;
// Se dibuja antes que mesa.gdshader y solo deja la profundidad: así no se ven unas piezas a través de otras en el borde de la ventana
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled, fog_disabled;
#include "res://secretos/ventana.gdshaderinc"

varying float lejos;

void vertex() { lejos = length(MODELVIEW_MATRIX[3].xyz); }

void fragment() {
	float prof = texture(fondo_prof, SCREEN_UV).r;
	if (ventana(SCREEN_UV, prof, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX) < 0.004) discard;
	DEPTH = prof * (1.003 + 0.03 * clamp((lejos + 1.2 - length(VERTEX)) / 2.4, 0.0, 1.0));
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}