// Obra de otras épocas: proyección triplanar en coordenadas de mundo (metros). No necesita UV.
// Si la malla trae UV (en metros, V a lo largo de la fibra o de la caída) se usan: vigas, tablas y telas.
// COLOR.rgb = tinte de cada pieza (blanco = neutro). La luz calculada irá en UV2: luz_tex y con_luz = 1.
uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;  // media lineal 0,30
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grano_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_white; // media 0,30
uniform sampler2D mancha_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D briznas_tex : hint_default_black, filter_linear_mipmap, repeat_enable;
global uniform float rebote;
uniform sampler2D luz_tex : hint_default_black, filter_linear;
uniform float con_luz_uv = 0.0;
uniform float fuerza_luz = 1.0;
uniform vec3 tinte : source_color = vec3(0.5);
uniform float escala = 0.5;        // repeticiones por metro
uniform float escala_normal = 0.5;
uniform float relieve = 1.0;
uniform float contraste = 1.0;     // fuerza de la textura de color
uniform float croma = 1.0;         // 0 = solo su claridad
uniform float grano = 0.0;         // cuarzo y mica del granito
uniform float escala_grano = 2.3;
uniform float manchas = 0.0;       // líquenes, chorretones y pátina
uniform vec3 color_mancha : source_color = vec3(0.30, 0.28, 0.23);
uniform float briznas = 0.0;       // paja suelta o mezclada
uniform vec3 color_brizna : source_color = vec3(0.66, 0.55, 0.33);
uniform float rugosidad = 0.92;
uniform float brillo = 0.1;
uniform float metal = 0.0;
uniform float traslucido = 0.0;
varying vec3 wpos;
varying vec3 wnor;
// --- LUZ-EPOCAS: luz calculada por vértice. UV2 = columna y fila dentro del bloque de su archivo; luz_fila = dónde empieza el bloque
// (-1 sin luz calculada; -2 además está al aire libre y recibe el rebote del suelo)
instance uniform float luz_fila = -1.0;
uniform sampler2D luz_obra : hint_default_black, filter_nearest, repeat_disable;
uniform sampler2D llamas_obra : hint_default_black, filter_nearest, repeat_disable;
uniform float fuerza_llamas = 1.0;
varying vec4 luz_v;
vec4 luz_vertice(vec2 d) {
	if (luz_fila < -0.5 || d.y <= 0.0) return vec4(0.0);
	ivec2 q = ivec2(int(d.x * 2048.0), int(d.y * 1025.0) - 1 + int(luz_fila + 0.5));
	return vec4(texelFetch(luz_obra, q, 0).rgb + texelFetch(llamas_obra, q, 0).rgb * fuerza_llamas, 1.0);
}
void vertex() {
	luz_v = luz_vertice(UV2);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
const float MEDIA = 0.30;
vec3 tri(sampler2D t, vec3 p, vec3 w) {
	vec3 c = vec3(0.0);
	if (w.x > 0.01) c += texture(t, p.zy).rgb * w.x;
	if (w.y > 0.01) c += texture(t, p.xz + 0.37).rgb * w.y;
	if (w.z > 0.01) c += texture(t, p.xy + 0.71).rgb * w.z;
	return c;
}
// la misma, para las texturas de ruido, que van sin filtro anisotrópico (Godot no deja mezclar filtros en una función)
vec3 trir(sampler2D t, vec3 p, vec3 w) {
	vec3 c = vec3(0.0);
	if (w.x > 0.01) c += texture(t, p.zy).rgb * w.x;
	if (w.y > 0.01) c += texture(t, p.xz + 0.37).rgb * w.y;
	if (w.z > 0.01) c += texture(t, p.xy + 0.71).rgb * w.z;
	return c;
}
vec3 tri_normal(sampler2D t, vec3 p, vec3 w, vec3 n, float k) {
	vec3 a = vec3(0.0, 0.0, 1.0), b = a, c = a;      // la cara que apenas cuenta no se lee
	if (w.x > 0.01) a = texture(t, p.zy).xyz * 2.0 - 1.0;
	if (w.y > 0.01) b = texture(t, p.xz + 0.37).xyz * 2.0 - 1.0;
	if (w.z > 0.01) c = texture(t, p.xy + 0.71).xyz * 2.0 - 1.0;
	b.y = -b.y;
	a = vec3(a.xy * k + n.zy, abs(n.x)); b = vec3(b.xy * k + n.xz, abs(n.y)); c = vec3(c.xy * k + n.xy, abs(n.z));
	return normalize(vec3(a.z * sign(n.x), a.y, a.x) * w.x + vec3(b.x, b.z * sign(n.y), b.y) * w.y + vec3(c.x, c.y, c.z * sign(n.z)) * w.z);
}
void fragment() {
	float con_luz = max(con_luz_uv, luz_v.a);
	vec3 n = normalize(wnor);
#ifdef DOS_CARAS
	if (!FRONT_FACING) n = -n;
#endif
	vec3 w = pow(abs(COLOR.a < 0.5 ? normalize(cross(dFdy(wpos), dFdx(wpos))) : n), vec3(6.0));      // alfa 0 (muralla de b820): según la cara, para que no se estire en los cantos redondeados
	w /= w.x + w.y + w.z;
	vec3 dp1 = dFdx(wpos), dp2 = dFdy(wpos);
	vec2 du1 = dFdx(UV), du2 = dFdy(UV);
	float dist = length(VERTEX);
	vec3 c, nw;
	if (dot(du1, du1) + dot(du2, du2) > 1e-14) {
		vec2 uv = UV * escala;
		c = texture(color_tex, uv).rgb;
		vec3 r2 = cross(dp2, n), r1 = cross(n, dp1);
		float s = dot(cross(dp1, dp2), n) < 0.0 ? -1.0 : 1.0;
		vec3 T = r2 * du1.x + r1 * du2.x, B = r2 * du1.y + r1 * du2.y;
		float im = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20));
		vec3 tn = texture(normal_tex, UV * escala_normal).xyz * 2.0 - 1.0;
		nw = normalize(s * im * (T * tn.x - B * tn.y) * relieve + n);
	} else {
		c = tri(color_tex, wpos * escala, w);
		nw = tri_normal(normal_tex, wpos * escala_normal, w, n, relieve);
	}
	c = mix(vec3(dot(c, vec3(0.333))), c, croma) / MEDIA;
	c = mix(vec3(1.0), c, contraste);
	vec3 col = c * tinte * COLOR.rgb;
	if (grano > 0.0 && dist < 16.0) {
		float g = dot(trir(grano_tex, wpos * escala_grano, w), vec3(0.333)) / MEDIA;
		col *= mix(1.0, clamp(g, 0.45, 1.8), grano * (1.0 - smoothstep(3.0, 16.0, dist)));
	}
	if (manchas > 0.0) {
		vec3 q = wpos * vec3(0.21, 0.085, 0.21) + 0.13;
		float m = dot(trir(mancha_tex, q, w), vec3(0.333)) / MEDIA;
		float f = dot(trir(mancha_tex, wpos * 0.9, w), vec3(0.333)) / MEDIA;
		float k = smoothstep(0.98, 0.60, m * 0.7 + f * 0.3) * (0.55 + 0.45 * clamp(n.y + 0.4, 0.0, 1.0));
		col = mix(col, color_mancha * dot(col, vec3(0.45)) * 1.9, k * manchas);
		// óxido claro del granito viejo
		col *= mix(vec3(1.0), vec3(1.10, 1.0, 0.86), smoothstep(1.02, 1.30, m) * manchas);
	}
	float rug = rugosidad;
	if (briznas > 0.0) {
		float b = trir(briznas_tex, wpos * 0.9, w).r;
		b = max(b, trir(briznas_tex, wpos.zyx * 1.27 + 0.4, w.zyx).r * 0.8) * smoothstep(0.0, 0.35, briznas - 0.5 + dot(trir(mancha_tex, wpos * 0.35, w), vec3(0.333)));
		col = mix(col, color_brizna * (0.55 + 0.75 * b), smoothstep(0.15, 0.6, b) * min(briznas * 1.4, 1.0));
	}
	ALBEDO = clamp(col, vec3(0.0), vec3(0.9));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ROUGHNESS = clamp(rug + (1.0 - dot(c, vec3(0.333))) * 0.12, 0.05, 1.0);
	SPECULAR = brillo;
	METALLIC = metal;
#ifdef DOS_CARAS
	BACKLIGHT = ALBEDO * traslucido;
#endif
	if (con_luz > 0.5) {
		IRRADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
		AO = 0.0;
		vec3 luz = con_luz_uv > 0.5 ? texture(luz_tex, UV2).rgb * fuerza_luz : luz_v.rgb;
		RADIANCE = vec4(luz * 0.3, 1.0);
		EMISSION = ALBEDO * luz;
	}
	if (luz_fila < -1.5) EMISSION += ALBEDO * (rebote > 0.5 ? vec3(0.90, 0.68, 0.46) : vec3(1.25, 1.22, 1.15)) * 0.8 * rebote * (0.5 - 0.5 * nw.y);
}
