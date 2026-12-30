shader_type spatial;
// Lo oscuro de debajo del suelo, donde no se llega a ver el túnel. Una hoja plana a ras de suelo.
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "res://secretos/ventana.gdshaderinc"

void fragment() {
	ALBEDO = vec3(0.0003, 0.0003, 0.0003);
	ALPHA = ventana(SCREEN_UV, texture(fondo_prof, SCREEN_UV).r, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
}