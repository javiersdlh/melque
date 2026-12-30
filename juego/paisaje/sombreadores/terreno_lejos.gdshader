shader_type spatial;
// Terreno a mas de 256 m: solo ortofoto (3 escalas) y variacion suave
render_mode cull_back, specular_disabled;
uniform sampler2D orto1 : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // 2 km
uniform sampler2D orto2 : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // 6 km
uniform sampler2D orto3 : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // 24 km
uniform sampler2D d_hierba : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float brillo : hint_range(0.3, 2.0) = 1.0;
uniform vec3 tinte : source_color = vec3(1.0);
varying vec3 wp;
void vertex() { wp = VERTEX; }
void fragment() {
	vec2 p = wp.xz, dx = dFdx(p), dy = dFdy(p); float r = length(p), dist = length(VERTEX); vec3 a = vec3(0.0);
	float w1 = 1.0 - smoothstep(850.0, 985.0, r), w2 = 1.0 - smoothstep(2500.0, 2950.0, r);
	if (w2 < 1.0) a = textureGrad(orto3, p / 24000.0 + 0.5, dx / 24000.0, dy / 24000.0).rgb;
	if (w2 > 0.0 && w1 < 1.0) a = mix(a, textureGrad(orto2, p / 6000.0 + 0.5, dx / 6000.0, dy / 6000.0).rgb, w2);
	if (w1 > 0.0) a = mix(a, textureGrad(orto1, p / 2000.0 + 0.5, dx / 2000.0, dy / 2000.0).rgb, w1);
	float va = 1.0 - smoothstep(120.0, 450.0, dist);
	if (va > 0.01) { mat2 m = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)); a *= 1.0 + (textureGrad(d_hierba, m * p * 0.047, m * dx * 0.047, m * dy * 0.047).a - 0.5) * 0.4 * va; }
	ALBEDO = a * brillo * tinte; ROUGHNESS = 0.95;
}