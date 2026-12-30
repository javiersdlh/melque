shader_type spatial;
// Bolos de granito: textura triplanar en metros de mundo. INSTANCE_CUSTOM: x tinte, y azar
uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float lod_ini = 0.0;
uniform float lod_fin = 50.0;
uniform float k = 1.0;
uniform vec3 tinte : source_color = vec3(1.0);
varying flat vec2 cu;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	float d = distance(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) / k + (INSTANCE_CUSTOM.y - 0.5) * 6.0;
	if (d < lod_ini || d >= lod_fin) VERTEX = vec3(0.0);
	cu = INSTANCE_CUSTOM.xy; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment() {
	vec3 n = normalize(wn), w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z; vec3 p = wp * 0.55;
	vec4 c = texture(color_tex, p.zy) * w.x + texture(color_tex, p.xz) * w.y + texture(color_tex, p.xy) * w.z;
	float g = dot(texture(color_tex, wp.xz * 0.11 + wp.y * 0.07 + cu.y).rgb, vec3(0.333));
	vec3 a = texture(normal_tex, p.zy).xyz * 2.0 - 1.0, b = texture(normal_tex, p.xz).xyz * 2.0 - 1.0, e = texture(normal_tex, p.xy).xyz * 2.0 - 1.0;
	vec3 m = vec3(0.0, a.y, a.x) * w.x + vec3(b.x, 0.0, -b.y) * w.y + vec3(e.x, e.y, 0.0) * w.z;
	vec3 gris = vec3(dot(c.rgb, vec3(0.333)));
	ALBEDO = mix(gris * vec3(1.05, 1.0, 0.92), c.rgb, 0.45) * mix(0.62, 1.25, smoothstep(0.2, 0.5, g)) * cu.x * tinte * 0.8;
	NORMAL = normalize((VIEW_MATRIX * vec4(n + m * 1.3, 0.0)).xyz);
	ROUGHNESS = 0.92; SPECULAR = 0.25; AO = 0.6 + 0.4 * c.a; AO_LIGHT_AFFECT = 0.2;
}
