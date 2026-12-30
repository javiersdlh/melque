class_name E1911Epoca
extends Node
## Lo que el equipo «1911» cambia al montar la época. Uso, después de escaneo.poner(...) y de HuecosEpoca.montar(...):
##   var u := E1911Epoca.new(); raiz.add_child(u)
##   u.montar(escaneo, mats_melque, "res://.../e1911/", nodo_de_huecos)
## - Pone en los cinco materiales del escaneo el sombreador melque_1911: recorta la torre (etiqueta 1) y la habitación de los
##   arcos (10) por donde estaban rotas, y añade cruces de cal, revoco a manchas y bóvedas ennegrecidas.
## - Por eso las etiquetas 1 y 10 se QUEDAN a la vista en esta época: son las piedras de verdad.
## - Apaga las cubiertas provisionales de huecos: las de aquí las sustituyen.
## - Da a la obra nueva (materiales de comun) la misma luz que el escaneo: dentro, la calculada en Cycles promediada por celdas
##   (luz_dentro.hdr); fuera, el rebote del sol en el suelo, sin el cual lo que está en sombra se ve azul junto al escaneo.
## Al salir del árbol, o con retirar(), todos los materiales vuelven a como estaban.

const SE_QUEDAN := [1, 10]
const OCULTAR := [2, 3, 4, 5, 6, 7, 8, 9, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22]
const REBOTE_SUELO := 0.8
## Añadido al sombreador de obra_epoca. Si la biblioteca cambia y no se encuentran las marcas, se queda el suyo tal cual.
const FUNCIONES := "
// LUZ-EPOCAS: «rebote» lo declara ya la biblioteca
uniform sampler2D luz_dentro : hint_default_black, filter_linear, repeat_disable;
uniform float hora = 0.0;
float caja_1911(vec2 p, vec2 a, vec2 b) { vec2 d = max(a - p, p - b); return 1.0 - smoothstep(0.0, 0.12, max(d.x, d.y)); }
float dentro_1911(vec3 p) {
	vec2 q = p.xz; float x = 0.035 * (p.z - 7.5);
	float k = max(caja_1911(q, vec2(-2.45 + x, 1.5), vec2(2.95 + x, 10.75)), caja_1911(q, vec2(-8.95, -2.4), vec2(8.5, 2.85)));
	k = max(k, caja_1911(q, vec2(-3.4, -8.9), vec2(3.45, 0.0)));
	k = max(k, 1.0 - smoothstep(2.75, 2.85, length(q - vec2(-0.45, -9.95))));
	k = max(k, caja_1911(q, vec2(-7.3, -8.2), vec2(-4.2, -2.0)));
	return k * (1.0 - smoothstep(6.0, 6.2, p.y));
}
vec3 luz_1911(vec3 p) {
	vec2 q = clamp((p.xz - vec2(-10.0, -15.0)) / vec2(20.0, 27.0), vec2(0.01), vec2(0.99));
	vec2 a = vec2((q.x + hora) / 3.0, q.y * 0.5);
	return mix(textureLod(luz_dentro, a, 0.0).rgb, textureLod(luz_dentro, a + vec2(0.0, 0.5), 0.0).rgb, smoothstep(1.0, 3.0, p.y));
}
"
const BLOQUE := "	{
		float den = dentro_1911(wpos);
		if (den > 0.0) {
			// suciedad que sube del suelo y manchas grandes, como en los muros de al lado
			float mu = dot(trir(mancha_tex, wpos * 0.8, w), vec3(0.333)) / MEDIA;
			float ba = (1.0 - smoothstep(0.1, 0.95, wpos.y + (mu - 1.0) * 0.9)) * (1.0 - abs(n.y)) * den;
			ALBEDO *= mix(vec3(1.0), vec3(0.60, 0.51, 0.40), ba * 0.85) * mix(1.0, clamp(mu, 0.7, 1.15), 0.5 * den);
			if (con_luz < 0.5) {
			vec3 li = luz_1911(wpos) * (0.85 + 0.15 * nw.y);
			// las sondas sustituyen a IRRADIANCE por su ambiente plano: con AO = 0 no cuentan, igual que en el escaneo
			IRRADIANCE = vec4(0.0, 0.0, 0.0, den);
			AO = 1.0 - den;
			RADIANCE = vec4(li * 0.3, den);
			EMISSION += ALBEDO * li * den;
			}
		}
		if (con_luz < 0.5) EMISSION += ALBEDO * (rebote > 0.5 ? vec3(0.90, 0.68, 0.46) : vec3(1.25, 1.22, 1.15)) * REBOTE_SUELO * rebote * (0.5 - 0.5 * nw.y) * (1.0 - den);
	}
"
static var _sh := {}
var _mats: Array = []
var _antes: Array = []
var _obra: Array[ShaderMaterial] = []

func montar(escaneo: Node3D, mats: Array, carpeta: String, huecos: Node = null) -> void:
	add_to_group("epoca_hora")
	for m: ShaderMaterial in mats:
		_cambiar(m, load(carpeta + "sombreador/melque_1911.gdshader"))
		m.set_shader_parameter("corte_tex", load(carpeta + "sombreador/corte_1911.png"))
		m.set_shader_parameter("marcas_tex", load(carpeta + "sombreador/marcas_1911.png"))
	for n in SE_QUEDAN:
		for g in escaneo.mallas.get(n, []): g.visible = true
		if escaneo.formas.has(n): escaneo.formas[n].set_deferred("disabled", false)
	for t in ["t01", "t10"]:
		for g in escaneo.tapas.get(t, []): g.visible = false
		for f in escaneo.formas_tapa.get(t, []): f.set_deferred("disabled", true)
	if huecos and huecos.has_node("cubiertas"): huecos.get_node("cubiertas").visible = false
	_luz_de_obra(carpeta)

func _cambiar(m: ShaderMaterial, sh: Shader) -> void:
	_mats.append(m)
	_antes.append(m.shader)
	m.shader = sh

func _luz_de_obra(carpeta: String) -> void:
	var comun := carpeta.trim_suffix("/").get_base_dir() + "/comun/"
	if not ResourceLoader.exists(comun + "materiales_epoca.gd"): return
	var bib: GDScript = load(comun + "materiales_epoca.gd")
	var luz: Texture2D = load(carpeta + "sombreador/luz_dentro.hdr")
	for k: String in bib.TABLA:
		var m := bib.material(k) as ShaderMaterial
		if m == null: continue
		var sh := _sombreador(comun, m.shader.resource_path.ends_with("dos_caras.gdshader"))
		if sh == null: return
		_cambiar(m, sh)
		m.set_shader_parameter("luz_dentro", luz)
		_obra.append(m)

static func _sombreador(comun: String, dos: bool) -> Shader:
	if _sh.has(dos): return _sh[dos]
	var c: String = (load(comun + "obra_epoca.gdshaderinc") as ShaderInclude).code
	var a := "void fragment() {"
	var b := "\tif (con_luz > 0.5) {"
	if c.count(a) != 1 or c.count(b) != 1:
		push_warning("e1911: la biblioteca de materiales ha cambiado; se usa sin la luz de 1911")
		return null
	c = c.replace(a, FUNCIONES + a).replace(b, BLOQUE.replace("REBOTE_SUELO", "%.3f" % REBOTE_SUELO) + b)
	var s := Shader.new()
	s.code = "shader_type spatial;\nrender_mode %s, diffuse_burley, specular_schlick_ggx;\n%s%s" % ["cull_disabled" if dos else "cull_back", "#define DOS_CARAS\n" if dos else "", c]
	_sh[dos] = s
	return s

## 0 tarde, 1 mañana, 2 noche. epocas.gd lo llama por el grupo «epoca_hora».
func poner_hora(i: int) -> void:
	for m in _obra: m.set_shader_parameter("hora", float(i))

func retirar() -> void:
	for i in range(_mats.size() - 1, -1, -1): _mats[i].shader = _antes[i]
	_mats.clear()
	_antes.clear()
	_obra.clear()

func _exit_tree() -> void: retirar()
