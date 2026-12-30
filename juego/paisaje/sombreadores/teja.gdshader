shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Teja curva. La forma de canal y cobija es geometria; aqui van el solape, el color de cada teja y los liquenes.
// UV: x numero de hilera, y teja a lo largo de la pendiente. COLOR: r cobija, g 1 (0 = boca), b azar de la hilera
uniform sampler2D ruido_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 claro : source_color = vec3(0.70, 0.60, 0.49);
uniform vec3 medio : source_color = vec3(0.60, 0.45, 0.35);
uniform vec3 oscuro : source_color = vec3(0.39, 0.34, 0.28);
uniform vec3 gris : source_color = vec3(0.46, 0.46, 0.40);
uniform float grises = 0.34;       // parte de tejas viejas de tono gris verdoso (foto 10)
uniform float liquen = 0.55;
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float cob = step(0.35, COLOR.r), col = floor(UV.x); float y = UV.y + h1(vec2(col, 3.0)) * 0.3 + (1.0 - cob) * 0.5, f = floor(y), q = y - f;
	float lej = 1.0 - smoothstep(0.15, 0.6, fwidth(UV.y)); vec2 id = vec2(col, f + cob * 57.0); float a = h1(id), b = h1(id + 19.7);
	vec3 r = texture(ruido_tex, UV * vec2(0.13, 0.17) + a).rgb; float g = dot(r, vec3(0.45));
	vec3 c = mix(mix(oscuro, medio, smoothstep(0.0, 0.55, a)), claro, smoothstep(0.62, 1.0, a) * 0.85);
	float e = h1(id + 41.3); c = mix(c, gris * (0.7 + 0.6 * b), smoothstep(grises + 0.06, grises - 0.06, e));
	c = mix(mix(mix(oscuro, mix(medio, claro, 0.35), 0.62), gris, grises * 0.8), c, 0.35 + 0.65 * lej);
	float li = smoothstep(0.35, 0.75, g + b * 0.35) * liquen; c = mix(c, vec3(dot(c, vec3(0.36))) * vec3(0.92, 0.92, 0.80), li);
	c *= mix(0.78, 1.12, g) * mix(0.62, 1.0, cob);
	c *= 1.0 - (0.55 * smoothstep(0.90, 1.0, q) + 0.18 * smoothstep(0.10, 0.0, q)) * lej;
	ALBEDO = COLOR.g < 0.5 ? vec3(0.10, 0.08, 0.06) : c; ROUGHNESS = 0.92; SPECULAR = 0.25;
	AO = mix(0.55, 1.0, cob); AO_LIGHT_AFFECT = 0.25;
	vec3 Y = normalize(dFdy(VERTEX) * dFdx(UV.x) - dFdx(VERTEX) * dFdy(UV.x) + 1e-9); Y *= sign(dFdx(UV.x) * dFdy(UV.y) - dFdy(UV.x) * dFdx(UV.y) + 1e-20);
	NORMAL = normalize(NORMAL - Y * (0.35 * smoothstep(0.12, 0.0, q) - 0.06) * lej);
}