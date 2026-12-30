shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Mieses, juncos, hortalizas y rastrojo: tarjetas cruzadas de un atlas de 3x3. INSTANCE_CUSTOM: rgb tono, a azar. En la instancia, y = 1 es su altura.
uniform sampler2D color_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float alcance = 60.0;
uniform float k = 1.0;
uniform float viento = 1.0;
varying vec3 tn;
varying vec3 nv;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float d = distance(o, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) / (alcance * k), e = length(MODEL_MATRIX[1].xyz);
	float q = clamp((1.25 - INSTANCE_CUSTOM.a * 0.55 - d) * 5.0, 0.0, 1.0), al = clamp(VERTEX.y, 0.0, 1.0);   // ralean al alejarse
	VERTEX *= q * smoothstep(1.0, 1.6, d * alcance * k);      // pegada a la cámara (a ras de suelo, en tercera persona) una brizna tapaba media pantalla
	// olas de viento que cruzan el sembrado
	float f = TIME * 1.7 - dot(o.xz, vec2(0.42, 0.25)), g = 0.45 + 0.55 * sin(TIME * 0.35 + dot(o.xz, vec2(0.05, -0.03)));
	vec3 w = vec3(sin(f) + 0.4 * sin(f * 2.7 + INSTANCE_CUSTOM.a * 6.0), 0.0, cos(f * 0.8) * 0.6) * 0.055 * viento * g * al * al * e;
	VERTEX = (inverse(MODEL_MATRIX) * vec4((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + w, 1.0)).xyz;
	tn = INSTANCE_CUSTOM.rgb * mix(0.55, 1.0, sqrt(al));
	nv = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + 0.35 * (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec4 c = texture(color_tex, UV); if (c.a < 0.45) discard;
	ALBEDO = c.rgb * tn; NORMAL = normalize(nv); ROUGHNESS = 1.0; BACKLIGHT = ALBEDO * 0.45;
}
