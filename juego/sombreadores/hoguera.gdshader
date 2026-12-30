shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never;
// Fuego de hogar u hoguera: lenguas de llama que suben y se deshacen. Plano vertical con UV 0-1 (V = 0 arriba) que mira a la cámara.
float azar(vec2 p) {      // sin senos: con el reloj avanzado, el de antes perdía precisión y la llama salía a cuadros
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}
uniform float fuerza = 1.7;
void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x - 0.5;
	float t = mod(TIME, 600.0);
	float n = ruido(vec2(x * 7.0, y * 3.2 - t * 2.6)) * 0.62 + ruido(vec2(x * 15.0 + 7.0, y * 7.0 - t * 4.3)) * 0.38;
	x += (0.055 * sin(y * 5.0 - t * 5.3) + 0.04 * sin(y * 9.0 - t * 8.9 + 1.3)) * y;
	// tres lenguas que suben y bajan cada una a su aire; la del centro, más alta
	float cuerpo = 0.0;
	for (int i = -1; i < 2; i++) {
		float f = float(i);
		float alto = i == 0 ? 0.80 + 0.15 * sin(t * 2.3) : 0.42 + 0.25 * sin(t * (2.3 + f * 0.7) + f * 2.1);
		float ancho = (i == 0 ? 0.24 : 0.17) * pow(max(1.0 - y / alto, 0.0), 0.65) * smoothstep(-0.06, 0.14, y);
		cuerpo = max(cuerpo, 1.0 - smoothstep(0.0, max(ancho, 0.001), abs(x - f * (0.15 - 0.10 * y))));
	}
	float a = smoothstep(0.26 + 0.30 * y, 0.88, cuerpo * 0.85 + n * 0.75 - 0.14);
	a *= smoothstep(0.0, 0.05, y) * smoothstep(1.0, 0.8, y);
	// solo sumando luz, sobre una pared clara salía un cono blanco y liso: la llama tapa en parte lo que tiene detrás y conserva su naranja
	float q = clamp(a * (0.55 + 0.75 * n) * (1.0 - 0.55 * y), 0.0, 1.0);
	vec3 c = mix(vec3(0.75, 0.05, 0.002), vec3(1.0, 0.16, 0.008), smoothstep(0.03, 0.35, q));
	c = mix(c, vec3(1.0, 0.37, 0.047), smoothstep(0.38, 0.85, q));
	ALBEDO = c * a * (0.35 + q) * 0.85 * sqrt(fuerza);
	ALPHA = a * (0.92 - 0.35 * y);
}
