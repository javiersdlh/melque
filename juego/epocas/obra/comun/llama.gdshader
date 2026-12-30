shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Llama de lámpara, vela u hogar: plano vertical con UV 0-1 (V=0 arriba) que mira a la cámara. Sin UV sirve un volumen pequeño.
uniform float fuerza = 5.0;
void vertex() {
	float az = 0.0;
	vec3 c = MODEL_MATRIX[3].xyz;
	float t = TIME * 7.0 + c.x * 13.0 + c.z * 7.0 + VERTEX.x * 3.0;
	VERTEX.x += (sin(t) + sin(t * 1.73)) * 0.05 * (1.0 - UV.y) * 0.1;
	VERTEX.y += 0.004 * sin(t * 1.31) * (1.0 - UV.y);   // en metros: los vertices van en coordenadas del juego
}
void fragment() {
	vec2 u = UV;
	float a = 1.0;
	if (dot(dFdx(u), dFdx(u)) + dot(dFdy(u), dFdy(u)) > 1e-12) {
		float y = 1.0 - u.y;
		float an = 0.36 * sqrt(clamp(y * 5.0, 0.0, 1.0)) * pow(clamp(1.0 - y, 0.0, 1.0), 0.75) * 1.25;
		a = smoothstep(an, an * 0.25, abs(u.x - 0.5)) * smoothstep(0.0, 0.10, y);
	} else {
		a = pow(abs(dot(NORMAL, VIEW)), 1.5) * 0.4;   // varios volumenes juntos se sumaban hasta el blanco
	}
	vec3 c = mix(vec3(1.0, 0.36, 0.06), vec3(1.0, 0.82, 0.48), a);
	ALBEDO = c * fuerza * a;
}
