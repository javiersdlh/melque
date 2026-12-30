shader_type sky;
// Las estrellas que se ven desde Melque una madrugada de octubre con luna casi llena (mapa celeste de la NASA, girado), y la luna donde está la luz
uniform sampler2D panorama : filter_linear, repeat_enable, hint_default_black;
uniform vec3 luna = vec3(0.0, 1.0, 0.0);
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}
void sky() {
	vec3 c = textureLod(panorama, vec2(atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5, acos(clamp(EYEDIR.y, -1.0, 1.0)) / PI), 0.0).rgb;
	float a = acos(clamp(dot(EYEDIR, luna), -1.0, 1.0));
	float r = 0.0058;            // radio aparente, 0,33 grados
	vec3 x = normalize(cross(vec3(0, 1, 0), luna)), y = cross(luna, x);
	vec2 q = vec2(dot(EYEDIR, x), dot(EYEDIR, y)) / r;
	float mar = ruido(q * 1.9 + 7.0) * 0.6 + ruido(q * 4.3 + 3.0) * 0.4;
	float disco = 1.0 - smoothstep(0.93, 1.0, a / r);
	c = mix(c, vec3(1.0, 0.96, 0.88) * mix(0.42, 1.0, smoothstep(0.32, 0.62, mar)) * 0.9, disco);
	c += vec3(0.75, 0.86, 1.0) * (0.035 * exp(-a * 38.0) + 0.010 * exp(-a * 7.0));
	COLOR = c;
}