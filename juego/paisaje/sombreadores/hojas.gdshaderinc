// Copas de encina y matas. VERTEX: centro de la tarjeta; NORMAL: direccion media por la que le llega luz (calculada con rayos);
// UV2: esquina de la tarjeta en metros; COLOR: r oclusion, g azar, b rango (0-1), a tono del ramillete.
// INSTANCE_CUSTOM: x brillo, y azar del arbol, z radio de copa / 2,5 m.
// Al alejarse se quitan tarjetas por orden de rango y las demas crecen: el cambio de nivel no se nota.
render_mode cull_disabled;
#include "res://paisaje/sombreadores/luz_hojas.gdshaderinc"
uniform sampler2D color_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D normal_tex : filter_linear_mipmap, repeat_disable;
uniform float k = 1.0;            // calidad: escala las distancias
uniform float viento = 1.0;
uniform vec3 tinte : source_color = vec3(1.0);
varying vec3 nv;
varying vec3 co;
varying flat float fu;
varying flat float ji;               // cambia en cada fotograma sin usar TIME (que obligaria a la pasada de movimiento)
void vertex() {
	mat3 B = mat3(MODEL_MATRIX); float esc = max(INSTANCE_CUSTOM.z, 0.1);
	vec3 o = MODEL_MATRIX[3].xyz, ojo = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	float dn = distance(o, ojo) / (esc * k);                          // distancia en "copas de 2,5 m"
	float f = clamp(13.0 / dn, 0.10, 1.0);
	float q = clamp((f - COLOR.b) / (0.14 * f), 0.0, 1.0);             // las que van a desaparecer encogen antes
	vec3 p = VERTEX;
#ifdef VIENTO
	float t = TIME * 1.3 + dot(o.xz, vec2(0.13, 0.09)) + p.y, va = viento * (1.0 - smoothstep(38.0, 48.0, dn));
	p += (vec3(sin(t), 0.3 * sin(t * 1.7), cos(t * 0.8)) * 0.012 * max(p.y - 0.6, 0.0) + vec3(sin(t * 3.7 + COLOR.g * 40.0)) * 0.006) * va;
#endif
	vec3 c = o + B * p, n = normalize(B * NORMAL), v = ojo - c; float d = length(v); v /= max(d, 0.01);
	// las tarjetas del lado contrario de la copa no se ven: se quitan desde fuera
	q *= mix(1.0, smoothstep(-0.62, -0.30, dot(n, v)), smoothstep(3.6, 5.5, dn));
	fu = smoothstep(88.0, 98.0, dn); ji = fract((PROJECTION_MATRIX[2].x + PROJECTION_MATRIX[2].y * 1.618) * 9000.0);
	if (q <= 0.0 || dn > 98.0) VERTEX = vec3(0.0);
	else {
		float a = COLOR.g * 251.3; vec3 az = vec3(sin(a), sin(a * 1.7 + 1.0) * 0.8, cos(a * 2.3));
		// cada tarjeta tiene su sesgo y se vuelve algo hacia la camara (de cerca, poco). Las que quedarian de canto encogen
		float lj = smoothstep(4.0, 12.0, d); vec3 fr = normalize(v * mix(0.72, 1.0, lj) + az * mix(0.70, 0.58, lj));
		vec3 u = normalize(vec3(0.0, 1.0, 0.0) + 0.7 * vec3(cos(a * 3.1), 0.0, sin(a * 2.7))); vec3 r = normalize(cross(u, fr)); u = cross(fr, r);
		vec3 l = r * UV2.x + u * UV2.y; float s = length(B[0]) * q * min(pow(f, -0.47), 2.9) * smoothstep(0.25, 1.1, d) * smoothstep(0.12, 0.45, abs(dot(fr, v)));
		VERTEX = (inverse(MODEL_MATRIX) * vec4(c + l * s, 1.0)).xyz; n += l * 0.55;
	}
	nv = (VIEW_MATRIX * vec4(normalize(n), 0.0)).xyz; oc = COLOR.r;
	// tono: cada arbol tira a oliva o a verde gris, cada ramillete algo mas claro u oscuro, y los brotes de fuera mas amarillos
	float ol = clamp(INSTANCE_CUSTOM.y * 0.8 + (COLOR.a - 0.5) * 0.9 + 0.1, 0.0, 1.0);
	co = mix(vec3(0.88, 1.0, 0.92), vec3(1.14, 1.04, 0.72), ol) * INSTANCE_CUSTOM.x * (0.76 + 0.48 * COLOR.a) * mix(0.86, 1.10, oc) * tinte;
}
void fragment() {
	vec4 c = texture(color_tex, UV); if (c.a < 0.5) discard;
	if (fu > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))) + ji) < fu) discard;
	vec2 t = texture(normal_tex, UV).xy * 2.0 - 1.0;
	vec3 n = normalize(nv) + vec3(t, 0.0) * 0.95; n.z = max(n.z, 0.12);
	NORMAL = normalize(n); ALBEDO = c.rgb * co;
	AO = mix(0.52, 1.0, oc); AO_LIGHT_AFFECT = 0.0; ROUGHNESS = 0.8; SPECULAR = 0.12;
}
