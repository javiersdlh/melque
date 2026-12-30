shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, shadows_disabled;
// Agua quieta de embalse: fondo que se pierde con la hondura, rizo leve por zonas y reflejo de la orilla buscado en la propia imagen.
// Donde la imagen no da reflejo queda el del cielo, que pone el motor.
uniform sampler2D ondas : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fondo : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D imagen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec3 color_hondo : source_color = vec3(0.20, 0.21, 0.13);
uniform float claridad = 0.75;   // metros a los que casi no se ve el fondo
uniform float rizo = 0.055;
uniform bool reflejo = true;
uniform sampler2D noche : filter_linear_mipmap, repeat_enable, hint_default_black;   // el cielo de noche: lo que da el motor de noche es casi nada y el agua quedaba negra
uniform float turbia = 0.16;     // de noche, parte de la claridad del cielo que devuelve el agua turbia aunque se mire desde arriba
global uniform float rebote;     // 1 de día, 0,0156 de noche
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hondo(vec2 uv, mat4 ip) { vec4 v = ip * vec4(uv * 2.0 - 1.0, textureLod(fondo, uv, 0.0).r, 1.0); return v.z / v.w; }
void fragment() {
	vec2 t = vec2(TIME * 0.011, TIME * 0.007);
	float zona = 0.35 + 0.9 * smoothstep(0.42, 0.62, texture(ondas, wp.xz * 0.006 + t * 0.12).x);   // rachas
	vec2 a = (texture(ondas, wp.xz * 0.16 + t).xy + texture(ondas, wp.zx * 0.37 - t.yx * 1.6).xy - 1.0) * zona;
	a *= 1.0 / (1.0 + length(VERTEX) * 0.006);
	vec3 n = normalize((VIEW_MATRIX * vec4(normalize(vec3(a.x * rizo, 1.0, a.y * rizo)), 0.0)).xyz);
	float g = max(0.0, VERTEX.z - hondo(SCREEN_UV, INV_PROJECTION_MATRIX));
	float hv = g * abs(normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz).y);
	float op = 1.0 - exp(-(g * 0.45 + hv) / claridad * 1.6);
	float f = 0.02 + 0.98 * pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 5.0);
	float hay = 0.0; vec3 re = vec3(0.0);
	if (reflejo) {
		vec3 d = reflect(-VIEW, n); float s = 0.25 + length(VERTEX) * 0.012, paso = s; vec3 p = VERTEX;
		float az = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))); p += d * paso * az;
		for (int i = 0; i < 26; i++) {
			p += d * paso; vec4 c = PROJECTION_MATRIX * vec4(p, 1.0); if (c.w <= 0.0) break;
			vec2 uv = c.xy / c.w * 0.5 + 0.5; if (uv.y < 0.0 || uv.y > 1.0) break;
			if (uv.x < 0.0 || uv.x > 1.0) {      // sale por un lado: sigue la ladera del borde de la imagen; con el cielo quedaban manchas claras de lado a lado
				uv.x = clamp(uv.x, 0.006, 0.994); if (hondo(uv, INV_PROJECTION_MATRIX) > -500.0) { hay = smoothstep(0.0, 0.08, uv.y) * (1.0 - smoothstep(0.92, 1.0, uv.y)); re = textureLod(imagen, uv, 3.0).rgb; } break;
			}
			float z = hondo(uv, INV_PROJECTION_MATRIX);
			if (p.z < z && z - p.z < paso * 2.2 + 0.6) {
				vec3 a0 = p - d * paso, a1 = p;   // afinar por mitades
				for (int j = 0; j < 4; j++) { vec3 m = (a0 + a1) * 0.5; vec4 q = PROJECTION_MATRIX * vec4(m, 1.0); vec2 u = q.xy / q.w * 0.5 + 0.5; if (m.z < hondo(u, INV_PROJECTION_MATRIX)) { a1 = m; uv = u; } else a0 = m; }
				vec2 e = smoothstep(vec2(0.0), vec2(0.08), uv) * (1.0 - smoothstep(vec2(0.92), vec2(1.0), uv)); hay = e.y; re = textureLod(imagen, uv, mix(2.5, 0.8, e.x)).rgb; break;
			}
			paso *= 1.17;
		}
		vec4 ul = PROJECTION_MATRIX * vec4(p, 1.0);      // y por encima de la ladera, el cielo
		if (abs(ul.x) > ul.w) hay *= 1.0 - smoothstep(0.10, 0.30, (INV_VIEW_MATRIX * vec4(d, 0.0)).y);
	}
	ALBEDO = color_hondo * (1.0 - f); EMISSION = re * f * hay;
	if (rebote < 0.5) {
		vec3 q = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz; q.y = abs(q.y) + 0.02; q = normalize(q);
		vec3 cielo = textureLod(noche, vec2(atan(q.x, -q.z) / TAU + 0.5, acos(clamp(q.y, -1.0, 1.0)) / PI), 5.0).rgb;      // borroso: con las estrellas nítidas el agua se llenaba de puntos
		EMISSION += cielo * (f * (1.0 - hay) + turbia * (1.0 - f));
	}
	ALPHA = clamp(max(op, f * max(hay, 0.6)), 0.0, 1.0) * smoothstep(0.0, 0.03, g);
	NORMAL = n; ROUGHNESS = 0.05; SPECULAR = 0.5 * (1.0 - hay);
}
