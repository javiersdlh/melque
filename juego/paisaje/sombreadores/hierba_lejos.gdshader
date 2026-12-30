shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Matojos lejanos: tres tarjetas cruzadas con la imagen del matojo cercano. Sin viento: a esta distancia no llega al pixel
uniform sampler2D color_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float lod_ini = 14.0;
uniform float k = 1.0;              // 1 = 60 m de alcance
varying vec3 tn;
varying vec3 nv;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float d = distance(o, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) + (INSTANCE_CUSTOM.a - 0.5) * 2.0;
	float dens = 1.0 - smoothstep(0.22, 1.0, d / (60.0 * k));
	if (d < lod_ini || INSTANCE_CUSTOM.a > dens) VERTEX = vec3(0.0);
	else VERTEX *= clamp((dens - INSTANCE_CUSTOM.a) * 5.0, 0.0, 1.0);
	tn = INSTANCE_CUSTOM.rgb; nv = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}
void fragment() {
	vec4 c = texture(color_tex, UV); if (c.a < 0.5) discard;
	ALBEDO = c.rgb * tn; NORMAL = normalize(nv); ROUGHNESS = 1.0; BACKLIGHT = ALBEDO * 0.35;
}