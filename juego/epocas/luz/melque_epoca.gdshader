shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Color real del escaneo (sin luz fijada, ya con su tinte final), relieve fino y luz rebotada calculada en Cycles.
uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_default_white, filter_linear_mipmap_anisotropic;
// Pesos continuos de material: R tarima, G liso (chapa, madera, tejas; sin grano), B suelo de tierra; el resto es granito
uniform sampler2D datos_tex : hint_default_black, filter_linear;
uniform sampler2D lampara_tex : hint_default_black, filter_linear_mipmap_anisotropic;
uniform sampler2D granito_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D luz_tex : hint_default_black, filter_linear;
uniform sampler2D piedra_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedra_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D madera_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float detalle = 1.0;
uniform float fuerza_luz = 1.0;
uniform float luminarias = 0.6;
uniform float relieve = 0.75;
// Quien visita: dónde está y cuánta sombra hace a su alrededor; y cada talón, con el rumbo del pie
uniform vec4 sombra_cuerpo = vec4(0.0, -1000.0, 0.0, 0.0);
uniform vec4 sombra_pie0 = vec4(0.0, -1000.0, 0.0, 0.0);
uniform vec4 sombra_pie1 = vec4(0.0, -1000.0, 0.0, 0.0);

float bajo_el_pie(vec4 q, vec3 p) {
	vec2 f = vec2(sin(q.w), cos(q.w));
	vec2 d = p.xz - q.xz - f * 0.09;
	vec2 e = vec2(dot(d, f) / 0.21, dot(d, vec2(f.y, -f.x)) / 0.10);
	return exp(-dot(e, e) * 1.3) * (1.0 - smoothstep(0.02, 0.22, abs(p.y - q.y)));
}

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
uniform sampler2D llamas_tex : hint_default_black, filter_linear;
void vertex() {
	luz_v = luz_vertice(UV2);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float tri_gris(sampler2D t, vec3 p, vec3 w) {
	vec3 c = texture(t, p.zy).rgb * w.x + texture(t, p.xz + 0.37).rgb * w.y + texture(t, p.xy + 0.71).rgb * w.z;
	return dot(c, vec3(0.333));
}

// Mezcla triplanar de normales (whiteout) en espacio de mundo
vec3 tri_normal(sampler2D t, vec3 p, vec3 w, vec3 n, float k) {
	vec3 a = texture(t, p.zy).xyz * 2.0 - 1.0;
	vec3 b = texture(t, p.xz).xyz * 2.0 - 1.0;
	vec3 c = texture(t, p.xy).xyz * 2.0 - 1.0;
	a = vec3(a.xy * k + n.zy, abs(n.x)); b = vec3(b.xy * k + n.xz, abs(n.y)); c = vec3(c.xy * k + n.xy, abs(n.z));
	return normalize(vec3(a.z * sign(n.x), a.y, a.x) * w.x + vec3(b.x, b.z * sign(n.y), b.y) * w.y + vec3(c.x, c.y, c.z * sign(n.z)) * w.z);
}

void fragment() {
	vec3 pesos = texture(datos_tex, UV).rgb;
	vec3 n = normalize(wnor);

	// relieve propio de la textura; la base tangente sale de las derivadas y s corrige su orientación
	vec3 dp1 = dFdx(wpos), dp2 = dFdy(wpos);
	vec2 du1 = dFdx(UV), du2 = dFdy(UV);
	vec3 r2 = cross(dp2, n), r1 = cross(n, dp1);
	float s = dot(cross(dp1, dp2), n) < 0.0 ? -1.0 : 1.0;
	vec3 T = r2 * du1.x + r1 * du2.x;
	vec3 B = r2 * du1.y + r1 * du2.y;
	float tt = dot(T, T), bb = dot(B, B);
	float im = inversesqrt(max(max(tt, bb), 1e-20));
	// cara de canto respecto al eje de su carta: la textura se estira, se usa su media local
	float canto = 1.0 - smoothstep(0.14, 0.42, sqrt(min(tt, bb)) * im);
	vec3 col = mix(texture(color_tex, UV).rgb, texture(color_tex, UV, 3.0).rgb, canto);
	vec3 tn = texture(normal_tex, UV).xyz * 2.0 - 1.0;
	tn.xy *= relieve * (1.0 - canto);
	tn.z = sqrt(max(0.0, 1.0 - dot(tn.xy, tn.xy)));
	// en el atlas V crece hacia abajo de la imagen
	vec3 nw = normalize(s * im * (T * tn.x - B * tn.y) + n * max(tn.z, 0.2));

	vec3 w = pow(abs(n), vec3(6.0));
	w /= w.x + w.y + w.z;
	float dist = length(VERTEX);
	float cerca = detalle * (1.0 - smoothstep(4.0, 16.0, dist));
	float madera = pesos.r;
	float piedra = (1.0 - madera) * (1.0 - pesos.g);

	if (piedra > 0.004) {
		// grano de granito: cuarzo y mica de pocos milímetros, y una variación amplia muy leve
		float gr = tri_gris(granito_color, wpos * 2.3, w) / max(dot(textureLod(granito_color, vec2(0.5), 12.0).rgb, vec3(0.333)), 0.001);
		float am = tri_gris(piedra_color, wpos * 0.43, w) / max(dot(textureLod(piedra_color, vec2(0.5), 12.0).rgb, vec3(0.333)), 0.001);
		float k = piedra * detalle * (1.0 - smoothstep(3.0, 14.0, dist)) * mix(1.0, 0.85, pesos.b);
		col *= mix(1.0, clamp(gr, 0.45, 1.8), 0.5 * k) * mix(1.0, clamp(am, 0.7, 1.35), 0.28 * k);
		nw = tri_normal(piedra_normal, wpos * 1.9, w, nw, 0.42 * k);
	}
	float rug = mix(0.9, 0.62, pesos.g);
	if (madera > 0.004) {
		// tarima: solo la veta fina, a lo largo de las tablas (eje X), sin marcas reconocibles
		vec2 q = wpos.zx * vec2(1.13, 0.71);
		float l = dot(texture(madera_color, q).rgb, vec3(0.333)) / max(dot(textureLod(madera_color, vec2(0.5), 12.0).rgb, vec3(0.333)), 0.01);
		l = clamp(l, 0.6, 1.4);
		col *= mix(1.0, l, 0.32 * cerca * madera);
		rug = mix(rug, 0.42 + 0.15 * (1.0 - l), madera);
	}

	ALBEDO = clamp(col, vec3(0.0), vec3(0.9));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ROUGHNESS = rug;
	// el granito apenas refleja; con más, los muros cogían el azul del cielo donde no llega ninguna sonda
	SPECULAR = mix(mix(0.04, 0.3, pesos.g), 0.45, madera);
	// La luz calculada va como emisión: las sondas de reflejo sustituyen a IRRADIANCE por su ambiente plano.
	// Con AO = 0 no se suma ese ambiente ni la oclusión en pantalla (Cycles ya la incluye); la tarima guarda algo de reflejo.
	vec3 luz = mix(texture(luz_tex, UV).rgb + texture(llamas_tex, UV).rgb * fuerza_llamas, luz_v.rgb / max(luz_v.a, 0.001), luz_v.a) * fuerza_luz;
	if (sombra_cuerpo.w > 0.0) {
		vec2 dc = wpos.xz - sombra_cuerpo.xz;
		if (dot(dc, dc) < 1.4) {
			float arriba = smoothstep(0.3, 0.8, n.y);
			float c = 0.74 * exp(-dot(dc, dc) * 4.2) * (1.0 - smoothstep(0.15, 0.6, abs(wpos.y - sombra_cuerpo.y)));
			float pie = 0.93 * max(bajo_el_pie(sombra_pie0, wpos), bajo_el_pie(sombra_pie1, wpos));
			luz *= 1.0 - arriba * sombra_cuerpo.w * (1.0 - (1.0 - c) * (1.0 - pie));
		}
	}
	IRRADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	AO = 0.4 * madera;
	// bajo techo, donde acaba una sonda, la tarima refleja la luz de la sala y no el cielo
	RADIANCE = vec4(luz * 0.3, madera);
	EMISSION = vec3(1.0, 0.90, 0.74) * texture(lampara_tex, UV).r * luminarias + ALBEDO * luz;
}
