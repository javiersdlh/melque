shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Tejado lejano (faldón liso de dos triángulos): hileras y bocas dibujadas según la pendiente. Sin UV. COLOR.rgb = tinte.
uniform vec3 tinte : source_color = vec3(0.60, 0.43, 0.33);
uniform sampler2D ruido_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 lpos;
varying vec3 lnor;
varying vec3 semilla;
void vertex() { lpos = VERTEX * vec3(length(MODEL_MATRIX[0].xyz)); lnor = NORMAL; semilla = MODEL_MATRIX[3].xyz; }
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec3 n = normalize(lnor);
	vec2 d = length(n.xz) > 0.05 ? normalize(n.xz) : vec2(1.0, 0.0);
	float s = dot(lpos.xz, vec2(-d.y, d.x)) / 0.23, t = dot(lpos.xz, d) / 0.30;
	float col = floor(s), x = fract(s);
	float cob = step(abs(x - 0.5), 0.29);
	t += h(vec2(col, 3.0)) * 0.4 + 0.5 * (1.0 - cob);
	float lej = 1.0 - smoothstep(0.35, 1.0, max(fwidth(s), fwidth(t)));
	float a = h(vec2(col + cob * 31.0, floor(t)) + floor(semilla.xz));
	vec3 c = tinte * COLOR.rgb * mix(1.0, mix(0.72, 1.25, a), lej);
	c *= mix(0.80, mix(0.42, 1.05, cob), lej) * mix(1.0, 1.0 - 0.5 * smoothstep(0.86, 1.0, fract(t)), lej);
	c *= 0.6 + 1.3 * dot(texture(ruido_tex, (lpos.xz + semilla.xz) * 0.23).rgb, vec3(0.333));
	ALBEDO = c;
	vec3 T = vec3(-d.y, 0.0, d.x);
	float k = cob > 0.5 ? (x - 0.5) * 2.6 : (x < 0.5 ? -0.7 : 0.7) * -1.0;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(n + T * k * lej), 0.0)).xyz);
	ROUGHNESS = 0.93; SPECULAR = 0.2;
}
