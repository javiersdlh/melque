shader_type spatial;
// La mesa de la leyenda: luz dorada propia, abajo, en el túnel. Solo se ve por la ventana del suelo (ventana.gdshaderinc).
// COLOR.a: 1 oro, 0 pan. UV.x: sombra de rincón calculada. UV.y: en los panes, distancia al centro (1, el canto).
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled, fog_disabled;

#include "res://secretos/ventana.gdshaderinc"
uniform float brillo = 0.21;         // de noche la exposición sube mucho: valor ajustado mirando las fotos
varying vec3 sitio;
varying float lejos;

void vertex() {
	sitio = VERTEX;
	lejos = length(MODELVIEW_MATRIX[3].xyz);
}

float azar(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float ruido(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(azar(i), azar(i + vec3(1, 0, 0)), f.x), mix(azar(i + vec3(0, 1, 0)), azar(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(azar(i + vec3(0, 0, 1)), azar(i + vec3(1, 0, 1)), f.x), mix(azar(i + vec3(0, 1, 1)), azar(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// normal con el relieve h, en metros (Mikkelsen)
vec3 relieve(vec3 n, vec3 p, float h) {
	vec3 px = dFdx(p), py = dFdy(p);
	vec3 a = cross(py, n), b = cross(n, px);
	float d = dot(px, a);
	return normalize(abs(d) * n - sign(d) * (dFdx(h) * a + dFdy(h) * b));
}

float foco(vec3 r, vec3 d, float k) { return pow(max(dot(r, normalize(d)), 0.0), k); }

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float borde = pow(1.0 - max(dot(n, v), 0.0), 2.5);
	float rincon = UV.x;
	float alto = smoothstep(0.55, 0.60, sitio.y) * step(0.5, COLOR.a);
	// las dos pilas dejan su sombra en el tablero, que no tiene vértices ahí
	rincon *= mix(1.0, smoothstep(0.125, 0.205, length(vec2(abs(sitio.x) - 0.255, sitio.z))) * 0.75 + 0.25, alto * step(sitio.y, 0.645));

	// ---- oro: chapa batida a mano, con la madera apenas marcada debajo
	float batido = ruido(sitio * vec3(26.0, 60.0, 60.0));
	float gasto = smoothstep(0.50, 0.78, ruido(sitio * 17.0 + 40.0) * 0.65 + ruido(sitio * vec3(48.0, 90.0, 90.0)) * 0.35);
	// ---- pan
	vec3 q = sitio + vec3(0.0, floor((sitio.y - 0.637) / 0.030) * 7.3, 0.0);
	float mancha = ruido(q * 30.0) * 0.65 + ruido(q * 62.0 + 9.0) * 0.35, ampolla = ruido(q * vec3(95.0, 60.0, 95.0) + 5.0), grano = ruido(q * 260.0);
	float h = mix(ampolla * 0.0060 + mancha * 0.006 + grano * 0.0007, batido * 0.0016, COLOR.a);
	vec3 nb = relieve(n, VERTEX, h);
	vec3 nm = (INV_VIEW_MATRIX * vec4(nb, 0.0)).xyz;
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-v, nb), 0.0)).xyz;

	// lo que refleja el oro: una nave a oscuras con unas cuantas luces, no un cielo liso
	float aspero = mix(1.0, 0.35, gasto);
	float luces = foco(r, vec3(0.3, 0.75, 0.55), 26.0 * aspero) * 1.5 + foco(r, vec3(-0.75, 0.35, -0.35), 20.0 * aspero) * 1.0
		+ foco(r, vec3(0.8, 0.12, -0.5), 34.0 * aspero) * 1.2 + foco(r, vec3(-0.45, 0.25, 0.85), 30.0 * aspero) * 1.1 + foco(r, vec3(0.1, 0.45, -0.9), 14.0 * aspero) * 0.75;
	float nave = 0.05 + 0.36 * smoothstep(-0.25, 0.9, r.y) + 0.14 * smoothstep(0.1, -0.7, r.y);
	vec3 oro = COLOR.rgb * vec3(1.05, 0.76, 0.22);      // el revelado del juego apaga el color: sin esto parece hueso
	vec3 c_oro = oro * (nave * mix(1.0, 0.72, gasto) + 0.05 * gasto) * mix(0.25, 1.0, rincon) + mix(oro, vec3(1.0, 0.86, 0.55), 0.35) * luces * mix(1.0, 0.45, gasto) * mix(0.35, 1.0, rincon);
	c_oro = mix(c_oro, c_oro * vec3(0.80, 0.52, 0.36), smoothstep(0.75, 0.35, rincon) * 0.7);      // en los rincones, pátina rojiza

	float tueste = smoothstep(0.38, 0.66, mancha + UV.y * UV.y * UV.y * 0.10 + (ampolla - 0.5) * 0.30 - 0.04);
	float quemado = smoothstep(0.60, 0.74, ampolla * 0.60 + mancha * 0.45);
	vec3 miga = mix(vec3(0.78, 0.42, 0.13), vec3(0.42, 0.170, 0.040), tueste);
	miga = mix(miga, vec3(0.13, 0.055, 0.02), quemado * 0.88) * (0.80 + 0.40 * grano) * mix(0.9, 1.1, step(0.65, COLOR.r));
	float luz = 0.20 + 0.75 * clamp(dot(nm, normalize(vec3(0.25, 0.85, 0.35))) * 0.7 + 0.3, 0.0, 1.0);
	vec3 c_pan = miga * luz * mix(0.18, 1.0, rincon * rincon);

	float onda = ruido(sitio * 4.0 + vec3(0.0, -TIME * 0.25, TIME * 0.08));
	vec3 c = mix(c_pan, c_oro, COLOR.a) * (0.85 + 0.30 * onda);
	float halo = borde * (0.6 + 0.8 * onda);

	ALBEDO = (c + vec3(1.0, 0.60, 0.20) * halo * 0.45) * brillo * mix(0.55, 1.0, smoothstep(0.0, 0.5, sitio.y));
	float prof = texture(fondo_prof, SCREEN_UV).r;
	float m = ventana(SCREEN_UV, prof, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	if (m < 0.004) discard;
	// está detrás del suelo: su profundidad se guarda apretada justo delante de él, en su orden, para que unas piezas tapen a otras
	DEPTH = prof * (1.003 + 0.03 * clamp((lejos + 1.2 - length(VERTEX)) / 2.4, 0.0, 1.0));
	ALPHA = smoothstep(0.25, 1.0, m);
}