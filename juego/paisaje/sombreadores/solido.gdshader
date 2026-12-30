shader_type spatial;
// Troncos y piedras. INSTANCE_CUSTOM: x tinte, y azar, z radio de copa / 2,5 m (troncos)
uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float k = 1.0;
uniform float fin = 98.0;          // en radios de copa (troncos) o metros (piedras)
uniform bool copa = true;
uniform vec3 tinte = vec3(1.0);
uniform float relieve = 1.0;
varying flat float ti;
varying flat float fu;
varying flat float ji;               // cambia en cada fotograma sin usar TIME (que obligaria a la pasada de movimiento)
varying float oc;
void vertex() {
	float d = distance(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) / (k * (copa ? max(INSTANCE_CUSTOM.z, 0.1) : 1.0));
	ji = fract((PROJECTION_MATRIX[2].x + PROJECTION_MATRIX[2].y * 1.618) * 9000.0);
	fu = copa ? smoothstep(fin - 10.0, fin, d) : 0.0;
	if (!copa) VERTEX *= 1.0 - smoothstep(fin * 0.85, fin, d);
	if (d >= fin) VERTEX = vec3(0.0);
	ti = INSTANCE_CUSTOM.x; oc = copa ? COLOR.r : 1.0;
}
void fragment() {
	if (fu > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))) + ji) < fu) discard;
	ALBEDO = texture(color_tex, UV).rgb * ti * tinte * oc;
	vec3 n = texture(normal_tex, UV).xyz * 2.0 - 1.0;
	// base tangente a partir de derivadas: las mallas no llevan tangentes
	vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); vec2 du1 = dFdx(UV), du2 = dFdy(UV);
	vec3 p2 = cross(dp2, NORMAL), p1 = cross(NORMAL, dp1);
	vec3 T = p2 * du1.x + p1 * du2.x, B = p2 * du1.y + p1 * du2.y;
	float im = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	NORMAL = normalize(NORMAL + (T * n.x - B * n.y) * im * relieve);
	AO = oc; AO_LIGHT_AFFECT = 0.2; ROUGHNESS = 0.93; SPECULAR = 0.25;
}