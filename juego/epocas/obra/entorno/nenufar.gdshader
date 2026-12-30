shader_type spatial;
render_mode cull_disabled;
// Hojas a ras de agua con su color en los vertices. INSTANCE_CUSTOM: rgb tono
varying vec3 tn;
void vertex() { tn = COLOR.rgb * INSTANCE_CUSTOM.rgb; }
void fragment() { ALBEDO = tn; ROUGHNESS = 0.45; SPECULAR = 0.35; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
