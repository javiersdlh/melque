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

// --- 1911. Generado por obra/e1911/gen/sombreador.py a partir de melque.gdshader; no editar a mano
uniform sampler2D corte_tex : hint_default_white, filter_nearest, repeat_disable;  // cota hasta la que queda en pie: (R*256+G)/65535*40-5; x -11..11, z -14.5..12.5
uniform sampler2D marcas_tex : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable; // R cal pintada, G hueco oscuro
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

vec2 marca(vec3 p, vec3 n) {
	vec3 a = abs(n); vec2 u; float k = -1.0;
	if (a.x > 0.6) {
		if (p.y > 7.9 && abs(p.z) < 4.0 && abs(p.x) < 4.4) { k = n.x < 0.0 ? 0.0 : 2.0; u = vec2(p.z + 4.2, p.y - 7.9); }
		else if (n.x > 0.0 && p.z > 3.5 && p.x > 3.6 && p.y > 4.2) { k = 3.0; u = vec2(p.z - 3.4, p.y - 4.2); }
	} else if (a.z > 0.6) {
		if (n.z < 0.0 && p.y > 7.9 && p.z > -4.3) { k = 1.0; u = vec2(p.x + 4.4, p.y - 7.9); }
		else if (n.z > 0.0 && p.z > 10.9 && p.y > 2.4) { k = 4.0; u = vec2(p.x + 3.4, p.y - 2.4); }
		else if (n.z < 0.0 && p.z < -13.0) { k = 5.0; u = vec2(p.x + 4.6, p.y - 0.2); }
	}
	u /= vec2(8.5, 6.0);
	if (k < 0.0 || any(lessThan(u, vec2(0.004))) || any(greaterThan(u, vec2(0.996)))) return vec2(0.0);
	u.y = 1.0 - u.y;
	return textureLod(marcas_tex, (u + vec2(mod(k, 3.0), floor(k / 3.0))) / vec2(3.0, 2.0), 0.0).rg;
}
float caja(vec2 p, vec2 a, vec2 b) { vec2 d = max(a - p, p - b); return 1.0 - smoothstep(0.0, 0.12, max(d.x, d.y)); }
// 1 dentro de la iglesia, 0 fuera
float interior(vec3 p) {
	vec2 q = p.xz; float x = 0.035 * (p.z - 7.5);
	float k = max(caja(q, vec2(-2.3 + x, 1.5), vec2(2.75 + x, 10.2)), caja(q, vec2(-8.95, -2.3), vec2(8.45, 2.75)));
	k = max(k, caja(q, vec2(-2.95, -8.9), vec2(2.35, 0.0)));
	k = max(k, 1.0 - smoothstep(2.65, 2.75, length(q - vec2(-0.45, -9.95))));
	return max(k, caja(q, vec2(-7.3, -8.2), vec2(-4.2, -2.0)));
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
	{
		vec2 q = (wpos.xz - vec2(-11.0, -14.5)) / vec2(22.0, 27.0);
		if (all(greaterThan(q, vec2(0.0))) && all(lessThan(q, vec2(1.0)))) {
			vec2 h = floor(textureLod(corte_tex, q, 0.0).rg * 255.0 + 0.5);
			if (wpos.y > (h.x * 256.0 + h.y) / 65535.0 * 40.0 - 5.0) discard;
		}
	}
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

	{
		float grande = tri_gris(piedra_color, wpos * 0.17 + 0.3, w) / 0.30, medio = tri_gris(piedra_color, wpos * 0.71, w) / 0.30;
		float r = grande * 0.6 + medio * 0.4;
		float den = interior(wpos);
		if (wpos.y > 7.55 && max(abs(wpos.x + 0.1), abs(wpos.z)) > 3.0) den = 0.0;
		if (den > 0.0) {
			// revoco viejo a manchas: casi entero en el muro sur de la nave y en las pilas, suelto en lo demas
			float sur = smoothstep(1.5, 2.5, wpos.x) * smoothstep(2.6, 3.6, wpos.z);
			col *= 1.0 + 0.25 * den * (1.0 - smoothstep(3.0, 4.6, wpos.y));      // los muros bajos, mas claros que las bovedas (lam. VI)
			float llega = 1.0 - smoothstep(mix(3.4, 5.4, sur), mix(4.3, 7.2, sur), wpos.y);
			float rv = smoothstep(mix(0.97, 0.84, sur), mix(1.10, 0.97, sur), r) * llega * step(-0.4, n.y) * den;
			vec3 cal = vec3(0.56, 0.50, 0.41) * (0.72 + 0.35 * medio);
			col = mix(col, cal, rv * 0.85);
			nw = normalize(mix(nw, n, rv * 0.55));
			// humo de lumbres y candiles: sube a las bovedas; chorretones en los arcos
			float hu = smoothstep(2.7, 5.6, wpos.y + (r - 1.0) * 2.4) * mix(1.0, 0.45, sur) * den;
			col = mix(col, vec3(dot(col, vec3(0.333))) * vec3(0.24, 0.21, 0.18), hu * 0.93);
			// roce del ganado y estiercol abajo
			float ba = (1.0 - smoothstep(0.15, 0.95, wpos.y + (r - 1.0) * 0.8)) * den;
			col *= mix(vec3(1.0), vec3(0.62, 0.52, 0.40), ba * 0.8);
		}
		vec2 mk = marca(wpos, n) * (1.0 - den);
		col = mix(col, vec3(0.62, 0.59, 0.52) * (0.85 + 0.15 * medio), mk.r * 0.92);
		col *= 1.0 - 0.95 * mk.g;
	}
	ALBEDO = clamp(col, vec3(0.0), vec3(0.9));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ROUGHNESS = rug;
	// el granito apenas refleja; con más, los muros cogían el azul del cielo donde no llega ninguna sonda
	SPECULAR = mix(mix(0.04, 0.3, pesos.g), 0.45, madera);
	// La luz calculada va como emisión: las sondas de reflejo sustituyen a IRRADIANCE por su ambiente plano.
	// Con AO = 0 no se suma ese ambiente ni la oclusión en pantalla (Cycles ya la incluye); la tarima guarda algo de reflejo.
	vec3 luz = mix(texture(luz_tex, UV).rgb + texture(llamas_tex, UV).rgb * fuerza_llamas, luz_v.rgb / max(luz_v.a, 0.001), luz_v.a) * fuerza_luz;
	IRRADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	AO = 0.4 * madera;
	// bajo techo, donde acaba una sonda, la tarima refleja la luz de la sala y no el cielo
	RADIANCE = vec4(luz * 0.3, madera);
	EMISSION = vec3(1.0, 0.90, 0.74) * texture(lampara_tex, UV).r * luminarias + ALBEDO * luz;
}
