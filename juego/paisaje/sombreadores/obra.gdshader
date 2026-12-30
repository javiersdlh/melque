shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Muros, sillares y maderas. UV en metros. COLOR: r revoco, g altura sobre el suelo / 2 m, b azar de la pieza
uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable; // a: relieve
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float rebote;       // 1 con sol; casi nada con luna
uniform float escala = 0.5;
uniform vec3 tinte = vec3(1.0);
uniform float relieve = 1.0;
uniform float variacion = 0.0;     // diferencia de tono entre piezas
uniform float manchas = 0.0;       // patina de los sillares (alfa de la textura de granito)
uniform bool alterna = false;      // mezcla la textura con su espejo para que no se repita
uniform vec3 revoco : source_color = vec3(0.80, 0.70, 0.58);
void fragment() {
	vec2 uv = UV * escala; vec4 c = texture(color_tex, uv); vec3 n = texture(normal_tex, uv).xyz;
	float m = 0.5;
	if (alterna) {
		m = texture(color_tex, UV * vec2(0.047, 0.031) + 0.21).a; float s = smoothstep(0.44, 0.56, m); vec2 u2 = vec2(0.37 - uv.x, uv.y + 0.5);
		vec3 n2 = texture(normal_tex, u2).xyz; n2.x = 1.0 - n2.x; c = mix(c, texture(color_tex, u2), s); n = mix(n, n2, s);
		c.rgb *= mix(0.86, 1.12, texture(color_tex, UV * vec2(0.083, 0.021) + 0.57).a);
	}
	vec3 a = c.rgb * tinte * (1.0 + (COLOR.b - 0.5) * variacion);
	if (manchas > 0.0) { float p = texture(color_tex, uv * 0.61 + COLOR.b * 3.7).a; a *= mix(vec3(1.0 + 0.22 * manchas), vec3(0.93, 1.0, 0.88) * (1.0 - 0.75 * manchas), p); }
	float k = COLOR.r > 0.001 ? smoothstep(0.42, 0.62, COLOR.r + (0.5 - c.a) * 0.45) : 0.0;
	a = mix(a, revoco * mix(0.86, 1.08, m) * (0.9 + 0.2 * c.a), k);
	ALBEDO = a * mix(0.74, 1.0, smoothstep(0.0, 0.22, COLOR.g + (c.a - 0.5) * 0.08));
	NORMAL_MAP = mix(n, vec3(0.5, 0.5, 1.0), k * 0.75); NORMAL_MAP_DEPTH = relieve; ROUGHNESS = 0.93; SPECULAR = 0.25;
	// luz del sol que rebota en la plaza: sin ella las fachadas en sombra quedan azules y casi negras
	EMISSION = ALBEDO * vec3(1.0, 0.92, 0.80) * 0.55 * rebote * (0.5 - 0.5 * normalize(INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
}