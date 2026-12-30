shader_type spatial;
render_mode cull_disabled, shadows_disabled;
#define LEJANO
#include "res://paisaje/sombreadores/luz_hojas.gdshaderinc"
// Arbol lejano: una tarjeta con 8 vistas. INSTANCE_CUSTOM: x tinte, y azar, z giro (0-1), w fila del atlas. Escala de la matriz = ancho.
// normal_tex: rg normal, b oclusion. Sin mapa de sombras: la sombra propia de la copa se aproxima con la oclusion.
uniform sampler2D color_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D normal_tex : filter_linear_mipmap, repeat_disable;
uniform float k = 1.0;
uniform bool cerca = false;        // los de alrededor sustituyen a la malla; los lejanos se ven siempre
uniform vec2 filas = vec2(8.0, 10.0);
uniform float brillo = 1.0;
varying vec3 co;
varying vec2 uvv;
varying flat float fu;
varying flat float ji;               // cambia en cada fotograma sin usar TIME (que obligaria a la pasada de movimiento)
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, cam = MAIN_CAM_INV_VIEW_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz), fila = floor(INSTANCE_CUSTOM.w + 0.5);
	vec3 f = cam - o; f.y = clamp(f.y, -0.35 * length(f.xz), 0.35 * length(f.xz)); f = normalize(f);
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), f)), u = cross(f, r);
	fu = 1.0; ji = fract((PROJECTION_MATRIX[2].x + PROJECTION_MATRIX[2].y * 1.618) * 9000.0);
	if (cerca) fu = smoothstep(88.0, 98.0, distance(o, cam) / (k * s / 6.6 * (fila > 6.5 ? 0.88 : 1.0)));
	vec3 w = fu <= 0.0 ? o : o + r * VERTEX.x * s + u * VERTEX.y * length(MODEL_MATRIX[1].xyz);
	float a = atan(f.x, f.z) - INSTANCE_CUSTOM.z * TAU;
	uvv = (vec2(mod(floor(a / TAU * 8.0 + 0.5), 8.0), fila) + UV) / filas;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * f);
	float ol = clamp(INSTANCE_CUSTOM.y * 0.8 + 0.1, 0.0, 1.0);
	co = mix(vec3(0.88, 1.0, 0.92), vec3(1.14, 1.04, 0.72), ol) * INSTANCE_CUSTOM.x * brillo;
}
void fragment() {
	vec4 c = texture(color_tex, uvv); if (c.a < 0.5) discard;
	if (fu < 1.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))) + ji) >= fu) discard;
	vec3 t = texture(normal_tex, uvv).xyz; vec2 n = t.xy * 2.0 - 1.0;
	NORMAL = normalize(vec3(n, sqrt(max(1.0 - dot(n, n), 0.02)))); ALBEDO = c.rgb * co; ROUGHNESS = 0.8; SPECULAR = 0.12;
	oc = t.z; AO = mix(0.52, 1.0, oc); AO_LIGHT_AFFECT = 0.0;
}
