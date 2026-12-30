shader_type spatial;
// Terreno cercano (hasta 256 m): ortofoto de 0,25 m como color base y, a menos de alcance_detalle, dos materiales de detalle a la vez.
render_mode cull_back, diffuse_burley, specular_disabled;
uniform sampler2D orto0 : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // 512 m
uniform sampler2D orto1 : source_color, filter_linear_mipmap_anisotropic, repeat_disable; // 2 km
uniform sampler2D suelos : filter_linear, repeat_disable; // R hierba, G tierra, B grava, A roca, resto liso
uniform sampler2D d_hierba : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D d_tierra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D d_grava : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D d_roca : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n_hierba : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n_tierra : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n_grava : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n_roca : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D losa : filter_linear_mipmap_anisotropic, repeat_enable;   // pavimento impreso: rg normal, b sombra
uniform sampler2D plaza_m : filter_linear_mipmap, repeat_disable;             // donde esta el pavimento (128 m)
uniform float detalle : hint_range(0.0, 1.0) = 0.85;       // fuerza del color de detalle
uniform float relieve : hint_range(0.0, 2.0) = 1.0;        // fuerza de las normales
uniform float alcance_detalle = 70.0;                      // metros
uniform float brillo : hint_range(0.3, 2.0) = 1.0;         // multiplicador del color base
uniform vec3 tinte : source_color = vec3(1.0);
uniform float alcance_relieve = 34.0;                      // metros con normales y oclusion
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; }                // la escena va en el origen, sin girar
vec3 razon(vec3 c, vec3 m) { return mix(vec3(dot(c, vec3(0.333)) / dot(m, vec3(0.333))), c / m, 0.45); }
void fragment() {
	vec2 p = wp.xz, dx = dFdx(p), dy = dFdy(p); float dist = length(VERTEX), cm = max(abs(p.x), abs(p.y));
	vec3 n = normalize(wn), col = texture(orto0, p / 512.0 + 0.5).rgb; vec4 w = texture(suelos, p / 512.0 + 0.5);
	if (cm > 225.0) col = mix(col, textureGrad(orto1, p / 2000.0 + 0.5, dx / 2000.0, dy / 2000.0).rgb, smoothstep(225.0, 250.0, cm));
	w = mix(w, vec4(0.0, 0.0, 0.0, 1.0), smoothstep(0.30, 0.55, 1.0 - n.y));
	float pz = cm < 63.0 ? textureLod(plaza_m, p / 128.0 + 0.5, 0.0).r : 0.0;
	// variacion media (hasta unos 400 m) para que la ortofoto no quede lisa
	float va = (1.0 - smoothstep(120.0, 450.0, dist)) * (w.x + w.y * 0.5 + w.w);
	if (va > 0.01) { mat2 m = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)); col *= 1.0 + (textureGrad(d_hierba, m * p * 0.047, m * dx * 0.047, m * dy * 0.047).a - 0.5) * 0.45 * va; }
	float cerca = 1.0 - smoothstep(alcance_detalle * 0.45, alcance_detalle, dist);
	if (cerca > 0.0) {
		float rel = 1.0 - smoothstep(alcance_relieve * 0.55, alcance_relieve, dist); bool cn = rel > 0.0;
		vec4 c = vec4(0.0); vec3 nn = vec3(0.0); float t = 0.0;
		if (pz < 0.99) {
			// solo los dos materiales de mas peso: se resta el tercero, asi el cambio de pareja no se ve
			float s0 = w.x + w.y + w.z + w.w; vec2 A = vec2(max(w.x, w.y), min(w.x, w.y)), B = vec2(max(w.z, w.w), min(w.z, w.w)); bool q = A.x >= B.x;
			float L = min(A.x, B.x), K = q ? A.y : B.y, O = q ? B.y : A.y; vec4 v = max(w - max(min(L, K), O), 0.0); v *= s0 / max(v.x + v.y + v.z + v.w, 1e-4);
			if (v.x > 0.01) { vec4 s = textureGrad(d_hierba, p * 0.45, dx * 0.45, dy * 0.45); float k = v.x * (0.25 + s.a); c += vec4(razon(s.rgb, vec3(0.4375, 0.3147, 0.2083)), s.a) * k; if (cn) nn += (textureGrad(n_hierba, p * 0.45, dx * 0.45, dy * 0.45).xyz * 2.0 - 1.0) * k; t += k; }
			if (v.y > 0.01) { vec4 s = textureGrad(d_tierra, p * 0.4, dx * 0.4, dy * 0.4); float k = v.y * (0.25 + s.a); c += vec4(razon(s.rgb, vec3(0.3278, 0.1921, 0.0876)), s.a) * k; if (cn) nn += (textureGrad(n_tierra, p * 0.4, dx * 0.4, dy * 0.4).xyz * 2.0 - 1.0) * k; t += k; }
			if (v.z > 0.01) { vec4 s = textureGrad(d_grava, p * 0.5, dx * 0.5, dy * 0.5); float k = v.z * (0.25 + s.a); c += vec4(razon(s.rgb, vec3(0.2998, 0.165, 0.0753)), s.a) * k; if (cn) nn += (textureGrad(n_grava, p * 0.5, dx * 0.5, dy * 0.5).xyz * 2.0 - 1.0) * k; t += k; }
			if (v.w > 0.01) { vec4 s = textureGrad(d_roca, p * 0.3, dx * 0.3, dy * 0.3); float k = v.w * (0.25 + s.a); c += vec4(razon(s.rgb, vec3(0.4085, 0.3466, 0.2785)), s.a) * k; if (cn) nn += (textureGrad(n_roca, p * 0.3, dx * 0.3, dy * 0.3).xyz * 2.0 - 1.0) * k; t += k; }
			float liso = clamp(1.0 - s0, 0.0, 1.0);
			if (liso > 0.02) { vec4 s = textureGrad(d_grava, p * 0.8, dx * 0.8, dy * 0.8); float k = liso * 0.7; c += vec4(mix(vec3(1.0), vec3(dot(s.rgb, vec3(1.9))), 0.35), 0.7) * k; nn += vec3(0.0, 0.0, 1.0) * k; t += k; }
		}
		if (pz > 0.01) {
			vec3 l = textureGrad(losa, p * 0.25, dx * 0.25, dy * 0.25).rgb; float l2 = textureGrad(losa, p.yx * 0.031 + 0.3, dx.yx * 0.031, dy.yx * 0.031).b; float h = max(t, 0.001);
			c = mix(c, vec4(vec3(l.b * 2.0 * (0.72 + 0.56 * l2)), 0.9) * h, pz); nn = mix(nn, vec3((l.rg * 2.0 - 1.0) * 0.9, 1.0) * h, pz); t = h;
		}
		c /= max(t, 0.001); nn /= max(t, 0.001);
		col = mix(col, col * clamp(c.rgb, 0.0, 3.0), detalle * cerca);
		n = normalize(n + (vec3(1.0, 0.0, 0.0) * nn.x - vec3(0.0, 0.0, 1.0) * nn.y) * relieve * rel);
		AO = mix(1.0, 0.55 + 0.45 * c.a, cerca * 0.8); AO_LIGHT_AFFECT = 0.25;
	}
	ALBEDO = col * brillo * tinte; ROUGHNESS = 0.95; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}