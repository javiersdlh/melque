shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
// Llama pequeña de candil: siempre de cara a la cámara, derecha, con la punta que ondea.
uniform float fuerza = 1.0;
uniform vec2 inclina = vec2(0.0);

void vertex() {
	vec3 lado = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 o = MODEL_MATRIX[3].xyz;
	float h = UV.y;
	float a = clamp(1.0 - h, 0.0, 1.0);
	float onda = sin(TIME * 11.0 + a * 4.0) * 0.0016 + sin(TIME * 23.0) * 0.0008;
	vec3 p = o + lado * (VERTEX.x + onda * a * a) + vec3(inclina.x * a * a, VERTEX.y * (0.93 + 0.07 * fuerza), inclina.y * a * a);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = abs(UV.x - 0.5) * 2.0;
	// gota: ancha abajo, afilada arriba
	float w = sqrt(clamp(y * 6.0, 0.0, 1.0)) * pow(clamp(1.0 - y, 0.0, 1.0), 0.75) * 0.62;
	float d = 1.0 - smoothstep(w * 0.35, w + 0.02, x);
	vec3 c = mix(vec3(1.0, 0.36, 0.06), vec3(1.0, 0.78, 0.38), smoothstep(0.1, 0.8, d));
	c = mix(vec3(0.12, 0.2, 0.7) * 0.5, c, smoothstep(0.02, 0.2, y));
	ALBEDO = c * d * 3.2 * fuerza;
	ALPHA = d;
}
