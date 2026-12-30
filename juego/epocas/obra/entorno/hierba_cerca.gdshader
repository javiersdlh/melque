shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Matojos cercanos de las epocas: el sombreador hierba.gdshader del paisaje, mas una condicion: los que quedan pegados a la camara no se dibujan
uniform sampler2D color_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float lod_ini = 0.0;
uniform float lod_fin = 14.0;
uniform float k = 1.0;              // 1 = 60 m de alcance
uniform float viento = 1.0;
varying vec3 tn;
varying vec3 nv;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float real = distance(o, MAIN_CAM_INV_VIEW_MATRIX[3].xyz), d = real + (INSTANCE_CUSTOM.a - 0.5) * 2.0;
	float dens = 1.0 - smoothstep(0.22, 1.0, d / (60.0 * k)), al = clamp(VERTEX.y / 0.2, 0.0, 1.0);
	if (d < lod_ini || d >= lod_fin || INSTANCE_CUSTOM.a > dens) VERTEX = vec3(0.0);
	else {
		VERTEX *= clamp((dens - INSTANCE_CUSTOM.a) * 5.0, 0.0, 1.0) * smoothstep(1.0, 1.6, real);
		float f = TIME * 2.1 + dot(o.xz, vec2(0.35, 0.21)); VERTEX.xz += vec2(sin(f), cos(f * 0.7)) * 0.05 * viento * al * VERTEX.y / 0.25;
	}
	tn = INSTANCE_CUSTOM.rgb * mix(0.5, 1.0, al) * vec3(1.02, 0.98, 0.80);
	nv = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + 0.35 * (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec4 c = texture(color_tex, UV); if (c.a < 0.5) discard;
	ALBEDO = mix(vec3(dot(c.rgb, vec3(0.333))), c.rgb, 0.55) * tn; NORMAL = normalize(nv); ROUGHNESS = 1.0; BACKLIGHT = ALBEDO * 0.35;
}
