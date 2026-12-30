// Por dónde se ve lo de abajo: un redondel de bordes suaves en el suelo de verdad. Se mira qué hay pintado en cada punto de la pantalla;
// si no es ese suelo (un muro, las piernas de quien visita), no se toca. No se guarda ni se cambia nada del suelo.
uniform sampler2D fondo_prof : hint_depth_texture, filter_nearest, repeat_disable;
uniform float presencia = 0.0;        // 0 el suelo, cerrado; 1 transparente del todo
uniform vec3 centro = vec3(0.0);      // del redondel, en el mundo, a la altura del suelo
uniform float radio = 2.4;
uniform vec3 pies = vec3(0.0, -1000.0, 0.0);      // en tercera persona el suelo sigue bajo los pies

float ventana(vec2 uv, float prof, mat4 inv_proy, mat4 inv_vista) {
	vec4 v = inv_proy * vec4(uv * 2.0 - 1.0, prof, 1.0);
	vec3 w = (inv_vista * vec4(v.xyz / v.w, 1.0)).xyz;
	vec2 d = w.xz - centro.xz;
	float a = atan(d.y, d.x);
	float r = length(d) + 0.05 * sin(a * 3.0 + 1.0) + 0.035 * sin(a * 5.0 + 4.0);
	float abre = smoothstep(0.0, 1.0, presencia);
	float m = 1.0 - smoothstep(0.72, 1.0, r / (radio * mix(0.75, 1.0, abre)));
	m *= 1.0 - smoothstep(0.12, 0.20, abs(w.y - centro.y));      // los focos del suelo levantan unos centímetros
	if (pies.y > -500.0) m *= smoothstep(0.22, 0.60, distance(w.xz, pies.xz));
	return m * abre;
}