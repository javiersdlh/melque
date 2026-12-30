shader_type spatial;
// Un túnel de tierra y roca, sin labrar, alumbrado solo por la mesa. Su aspecto es cosa del juego: ninguna versión lo describe.
// VERTEX en metros; el origen, en el suelo del túnel, bajo la mesa; X, a lo largo.
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_back, shadows_disabled, fog_disabled;
#include "res://secretos/ventana.gdshaderinc"

uniform sampler2D piedra_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedra_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float brillo = 0.36;
varying vec3 sitio;
varying vec3 cara;
varying float cerca;      // hacia el lado de quien mira, 0 en el eje

void vertex() {
	sitio = VERTEX;
	cara = NORMAL;
	float ojo = dot(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz, normalize(MODEL_MATRIX[2].xyz));
	cerca = VERTEX.z * clamp(ojo / 1.2, -1.0, 1.0);
}

vec3 tres(sampler2D t, vec3 p, vec3 w) { return texture(t, p.zy).rgb * w.x + texture(t, p.xz).rgb * w.y + texture(t, p.xy).rgb * w.z; }

void fragment() {
	float m = ventana(SCREEN_UV, texture(fondo_prof, SCREEN_UV).r, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec3 n = normalize(cara);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 r = tres(piedra_normal, sitio * 0.8, w) * 2.0 - 1.0;
	n = normalize(n + 0.9 * (r.x * normalize(cross(n, vec3(0.31, 0.2, 0.93))) + r.y * normalize(cross(n, vec3(0.9, 0.3, -0.2)))));
	vec3 c = tres(piedra_color, sitio * 0.8, w);
	float suelo = smoothstep(0.5, 0.9, cara.y);
	c = mix(mix(vec3(dot(c, vec3(0.333))), c, 0.5) * vec3(0.86, 0.80, 0.74), vec3(dot(c, vec3(0.333))) * vec3(0.74, 0.60, 0.47), suelo);
	// la luz sale de la mesa, a la altura del tablero
	vec3 l = vec3(clamp(sitio.x, -0.35, 0.35), 0.85, 0.0) - sitio;
	float d2 = dot(l, l);
	float luz = (0.12 + 0.88 * max(dot(n, normalize(l)), 0.0)) / (0.35 + d2);
	// el tablero hace sombra debajo, y cada pata se asienta en la suya
	vec2 bajo = max(abs(sitio.xz) - vec2(0.30, 0.10), 0.0);
	vec2 pata = abs(sitio.xz) - vec2(0.40, 0.18);
	float sombra = 1.0 - 0.72 * exp(-dot(bajo, bajo) * 9.0) * smoothstep(0.35, 0.0, sitio.y);
	sombra *= 1.0 - 0.75 * exp(-dot(pata, pata) * 260.0) * smoothstep(0.12, 0.0, sitio.y);
	luz *= sombra * (1.0 + 0.05 * sin(TIME * 1.3) + 0.03 * sin(TIME * 2.9));
	luz *= 1.0 - smoothstep(2.0, 5.5, abs(sitio.x));      // a los lados se pierde en lo oscuro
	// la pared del lado de quien mira no se pinta: donde el túnel se corta, se va a lo oscuro
	luz *= (1.0 - smoothstep(0.30, 0.95, cerca)) * smoothstep(-0.05, 0.25, dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = c * vec3(1.0, 0.76, 0.44) * luz * brillo + vec3(0.0003);
	ALPHA = smoothstep(0.25, 1.0, m);      // el borde queda a oscuras: así se lee como algo hondo
}