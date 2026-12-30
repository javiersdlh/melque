shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Tapas de los huecos que quedan al ocultar partes del escaneo. No son datos del escaneo.
// COLOR.rgb: color del borde vecino (sRGB). UV.x, UV.y y COLOR.a/4: luz calculada de tarde, manana y noche del borde vecino.
uniform sampler2D piedra_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedra_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int hora = 0;            // 0 tarde, 1 manana, 2 noche
uniform float fuerza_luz = 1.0;
varying vec3 wpos;
varying vec3 wnor;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnor = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 n = normalize(wnor); vec3 w = pow(abs(n), vec3(6.0)); w /= w.x + w.y + w.z;
	vec3 p = wpos * 0.6;
	vec3 t = texture(piedra_color, p.zy).rgb * w.x + texture(piedra_color, p.xz).rgb * w.y + texture(piedra_color, p.xy).rgb * w.z;
	float g = dot(t, vec3(0.333)) / max(dot(textureLod(piedra_color, vec2(0.5), 12.0).rgb, vec3(0.333)), 0.001);
	ALBEDO = clamp(pow(COLOR.rgb, vec3(2.2)) * clamp(g, 0.6, 1.5), 0.0, 0.9);
	vec2 q = (texture(piedra_normal, p.zy).xy * w.x + texture(piedra_normal, p.xz).xy * w.y + texture(piedra_normal, p.xy).xy * w.z) * 2.0 - 1.0;
	vec3 a = abs(n.y) > 0.7 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0); vec3 T = normalize(cross(a, n));
	vec3 m = normalize(n + 0.5 * (q.x * T + q.y * cross(n, T)));
	NORMAL = normalize((VIEW_MATRIX * vec4(FRONT_FACING ? m : -m, 0.0)).xyz);
	ROUGHNESS = 0.95; SPECULAR = 0.04; AO = 0.0; IRRADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	float luz = hora == 0 ? UV.x : (hora == 1 ? UV.y : COLOR.a * 0.25);
	EMISSION = ALBEDO * luz * fuerza_luz;
}
