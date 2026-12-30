shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Agua quieta de embalse, pila o canal, con rizo leve. Sin UV.
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fondo : hint_depth_texture, filter_nearest;
uniform vec3 color_hondo : source_color = vec3(0.13, 0.15, 0.10);
uniform float claridad = 1.6;   // metros hasta que deja de verse el fondo
uniform float rizo = 0.10;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 a = texture(normal_tex, wpos.xz * 0.21 + TIME * vec2(0.010, 0.006)).xy + texture(normal_tex, wpos.zx * 0.43 - TIME * vec2(0.012, 0.009)).xy - 1.0;
	float d = texture(fondo, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float g = max(0.0, VERTEX.z - v.z / v.w);
	ALBEDO = color_hondo;
	ALPHA = clamp(1.0 - exp(-g / claridad * 2.2), 0.12, 0.985);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(a.x * rizo, 1.0, a.y * rizo)), 0.0)).xyz);
	ROUGHNESS = 0.06; SPECULAR = 0.5;
}
