shader_type spatial;
render_mode cull_disabled, unshaded;
// Solo para el mapa de sombras: pocas tarjetas grandes, vueltas hacia el sol. No dependen de la camara, asi la sombra no baila.
uniform sampler2D color_tex : source_color, filter_linear_mipmap, repeat_disable;
void vertex() {
	mat3 B = mat3(MODEL_MATRIX); float e = length(B[0]), a = COLOR.g * 251.3;
	vec3 s = INV_VIEW_MATRIX[2].xyz, f = normalize(s + 0.45 * vec3(sin(a), sin(a * 1.7 + 1.0) * 0.8, cos(a * 2.3)));
	vec3 r = normalize(cross(vec3(0.02, 1.0, 0.03), f)), u = cross(f, r); float g = a * 0.37; vec3 r2 = r * cos(g) + u * sin(g); u = cross(f, r2);
	// la copa de sombra se aleja del sol: las hojas de fuera quedan iluminadas
	VERTEX = (inverse(MODEL_MATRIX) * vec4(MODEL_MATRIX[3].xyz + B * VERTEX + (r2 * UV2.x + u * UV2.y) * e - s * 0.50 * e, 1.0)).xyz;
}
void fragment() { if (texture(color_tex, UV).a < 0.5) discard; ALBEDO = vec3(0.0); }