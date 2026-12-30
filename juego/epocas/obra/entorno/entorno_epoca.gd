extends Node3D
## Suelo, agua, presas, cerca y vegetación de cada época. Añadirlo al árbol en el origen y llamar a
##   poner(epoca, paisaje)   "a770", "b820", "c950", "d1200" o "e1911"; con "hoy" deja el paisaje como estaba
##   altura(x, z)            cota del suelo exterior (NAN a más de 256 m)
##   normal(x, z)   tipo_suelo(punto)   "hierba", "tierra", "grava", "piedra" o "agua"
##   LIMITE                  contorno transitable de la época puesta (x, z); dentro_de_limites(punto)
## No usa más que sus archivos, los del paisaje de hoy y, para los muros, la biblioteca de materiales de obra/comun.

const EPOCAS := ["a770", "b820", "c950", "d1200", "e1911"]
const PA := "res://paisaje/"
const TIPOS := ["hierba", "tierra", "grava", "piedra", "agua"]
const NUEVOS := {"alamo": "r_ancha", "olmo": "r_ancha", "frutal": "r_ancha", "higuera": "r_ancha", "vid": "r_ancha", "sauce": "r_fina", "olivo": "r_fina", "retama0": "r_retama", "retama1": "r_retama", "alcornoque": ""}
const PLANTAS := {"cebada": 120.0, "junco": 156.0, "huerta": 96.0, "rastrojo": 60.0}

var epoca := "hoy"
var LIMITE := PackedVector2Array()
var paisaje: Node3D
var _base := ""
var _alt: PackedFloat32Array
var _par: PackedFloat32Array
var _tip: PackedByteArray
var _antes := []                    # [objeto, propiedad, valor] para volver atrás
var _mat := {}
var _mallas := {}
var _con_k := {}                    # materiales propios cuyo alcance depende de la calidad: material -> "h" o "a"
var _q := Vector3(-1, -1, -1)       # calidad aplicada: hierba, árboles, suelo
var _nodos: Array[MultiMeshInstance3D] = []
var _suelo: ShaderMaterial
var _t := 0.0

func _init() -> void:
	_base = (get_script() as Script).resource_path.get_base_dir() + "/"

func poner(e: String, p: Node3D) -> void:
	if epoca != "hoy": _quitar()
	paisaje = p
	if not e in EPOCAS: return
	var d: Resource = load(_base + "epoca_%s.res" % e)
	if d == null: push_error("falta epoca_%s.res" % e); return
	epoca = e
	_alt = d.get_meta("alturas"); _par = d.get_meta("parcela"); _tip = d.get_meta("tipos"); LIMITE = d.get_meta("limite")
	if paisaje: _apagar_hoy()
	_materiales(e)
	_poner_mallas(d)
	_poner_vegetacion(d)
	_poner_colision(d)
	_q = Vector3(-1, -1, -1); _calidad()

func _exit_tree() -> void:
	if epoca != "hoy": _quitar()

func _process(dt: float) -> void:
	_t += dt
	if _t > 0.5: _t = 0.0; _calidad()

# ---------------------------------------------------------------- consultas

static func _bil(a: PackedFloat32Array, n: int, u: float, v: float) -> float:
	var i := mini(int(u), n - 2); var j := mini(int(v), n - 2); var s := u - i; var t := v - j; var k := j * n + i
	return lerpf(lerpf(a[k], a[k + 1], s), lerpf(a[k + n], a[k + n + 1], s), t)

func altura(x: float, z: float) -> float:
	if _alt.is_empty() or absf(x) >= 256.0 or absf(z) >= 256.0: return NAN
	if maxf(absf(x), absf(z)) < 31.9: return _bil(_par, 641, (x + 32.0) * 10.0, (z + 32.0) * 10.0)
	return _bil(_alt, 1025, (x + 256.0) * 2.0, (z + 256.0) * 2.0)

func normal(x: float, z: float) -> Vector3:
	return Vector3(altura(x - 0.4, z) - altura(x + 0.4, z), 0.8, altura(x, z - 0.4) - altura(x, z + 0.4)).normalized()

func tipo_suelo(p: Vector3) -> String:
	var i := int((p.x + 256.0) * 2.0); var j := int((p.z + 256.0) * 2.0)
	if _tip.is_empty() or i < 0 or j < 0 or i > 1023 or j > 1023: return "hierba"
	return TIPOS[_tip[j * 1024 + i]]

func dentro_de_limites(p: Vector3) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), LIMITE)

# ---------------------------------------------------------------- el paisaje de hoy

func _cambia(o: Object, k: String, v: Variant) -> void:
	_antes.append([o, k, o.get(k)]); o.set(k, v)

func _apagar_hoy() -> void:
	if "limite_activo" in paisaje: _cambia(paisaje, "limite_activo", false)
	for n in ["Edificios", "Vegetacion"]:
		if paisaje.has_node(n): _cambia(paisaje.get_node(n), "visible", false)
	for c in paisaje.get_node("Colision").get_children():
		_cambia(c, "process_mode", Node.PROCESS_MODE_DISABLED)
		if c is CollisionObject3D: _cambia(c, "collision_layer", 0)
	for t in paisaje.get_node("Terreno").get_children():
		if String(t.name).begins_with("t0_") or String(t.name).begins_with("t1_"): _cambia(t, "visible", false)
		else: _cambia(t, "material_override", _lejos(epoca))

func _quitar() -> void:
	_antes.reverse()
	for a in _antes:
		if is_instance_valid(a[0]): a[0].set(a[1], a[2])
	_antes.clear(); _nodos.clear(); _mat.clear(); _mallas.clear(); _con_k.clear(); _suelo = null
	_alt = PackedFloat32Array(); _par = PackedFloat32Array(); _tip = PackedByteArray(); LIMITE = PackedVector2Array()
	for n in get_children(): remove_child(n); n.queue_free()
	epoca = "hoy"

# ---------------------------------------------------------------- materiales

func _tx(n: String) -> Texture2D: return load(_base + "texturas/" + n)
func _pa(n: String) -> Texture2D: return load(PA + "texturas/" + n)

func _nuevo(sh: Shader, d: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = sh
	for k in d: m.set_shader_parameter(k, d[k])
	return m

func _lejos(e: String) -> ShaderMaterial:
	if not _mat.has("lejos"):
		var v := "1911" if e == "e1911" else "med"
		_mat.lejos = _nuevo(load(PA + "sombreadores/terreno_lejos.gdshader"), {"orto1": _tx("s1_%s.jpg" % e), "orto2": _tx("s2_%s.jpg" % v), "orto3": _tx("s3_%s.jpg" % v), "d_hierba": _pa("det_hierba.png"), "brillo": 1.0, "tinte": Color.WHITE})
	return _mat.lejos

func _materiales(e: String) -> void:
	_lejos(e)
	_suelo = _nuevo(load(_base + "terreno_epoca.gdshader"), {"orto0": _tx("s0_%s.jpg" % e), "orto1": _tx("s1_%s.jpg" % e), "suelos": _tx("s0p_%s.png" % e), "fino": _tx("c0_%s.jpg" % e), "fino_p": _tx("c0p_%s.png" % e), "detalle": 0.85, "relieve": 1.0, "brillo": 1.0, "tinte": Color.WHITE})
	for t in ["hierba", "tierra", "grava", "roca"]:
		_suelo.set_shader_parameter("d_" + t, _pa("det_%s.png" % t)); _suelo.set_shader_parameter("n_" + t, _pa("det_%s_n.png" % t))
	_mat.agua = _nuevo(load(_base + "agua_embalse.gdshader"), {"ondas": _tx("agua_n.png"), "noche": load("res://texturas/cielo/noche.hdr")})
	_suelo.shader = _suelo_calido(_suelo.shader, e)
	for a in ["r_ancha", "r_fina", "r_retama"]:
		var c := _tx(a + ".png"); var n := _tx(a + "_n.png")
		_mat[a + "0"] = _nuevo(load(PA + "sombreadores/hojas.gdshader"), {"color_tex": c, "normal_tex": n, "k": 1.0, "viento": 1.0, "tinte": Color.WHITE})
		_mat[a + "1"] = _mat[a + "0"]
		_mat[a + "2"] = _nuevo(load(PA + "sombreadores/hojas_lejos.gdshader"), {"color_tex": c, "normal_tex": n, "k": 1.0, "viento": 1.0, "tinte": Color.WHITE})
		_mat[a + "9"] = _nuevo(load(PA + "sombreadores/hojas_sombra.gdshader"), {"color_tex": c})
		_con_k[_mat[a + "0"]] = "a"; _con_k[_mat[a + "2"]] = "a"
	_mat["0"] = load(PA + "mallas/mat_hojas.tres"); _mat["1"] = _mat["0"]; _mat["2"] = load(PA + "mallas/mat_hojas_lejos.tres"); _mat["9"] = load(PA + "mallas/mat_hojas_sombra.tres")
	for c in PLANTAS:
		_mat[c] = _nuevo(load(_base + "planta.gdshader"), {"color_tex": _tx("matas.png"), "alcance": PLANTAS[c] * 0.8}); _con_k[_mat[c]] = "h"
	_mat.nenufar = _nuevo(load(_base + "nenufar.gdshader"), {})
	var im := {"color_tex": _tx("impostor.png"), "normal_tex": _tx("impostor_n.png"), "k": 1.0, "filas": Vector2(8, 10), "brillo": 1.0}
	_mat.imn_lejos = _nuevo(load(PA + "sombreadores/impostor.gdshader"), im); im.cerca = true
	_mat.imn_cerca = _nuevo(load(PA + "sombreadores/impostor.gdshader"), im); _con_k[_mat.imn_cerca] = "a"

func _muro(n: String) -> Material:
	if not _mat.has(n):
		var r := _base.path_join("../comun/materiales_epoca.gd").simplify_path()
		_mat[n] = load(r).material(n) if ResourceLoader.exists(r) else load(PA + "mallas/mat_muro.tres")
	return _mat[n]

func _malla(n: String) -> Mesh:
	if _mallas.has(n): return _mallas[n]
	var m: Mesh
	if n.begins_with("imp_"): m = load(PA + "mallas/impostor_%s.res" % n.substr(4))
	elif n.begins_with("imn_"):
		m = (load(PA + "mallas/impostor_%s.res" % n.substr(4)) as Mesh).duplicate(); m.surface_set_material(0, _mat[n])
	elif PLANTAS.has(n) or n == "nenufar":
		m = load(_base + "mallas/%s.res" % n); m.surface_set_material(0, _mat[n])
	elif NUEVOS.has(n.get_slice("_", 0)):
		m = load(_base + "mallas/%s.res" % n)
		for s in m.get_surface_count():
			m.surface_set_material(s, load(PA + "mallas/mat_tronco.tres") if m.surface_get_name(s) == "tronco" else _mat[NUEVOS[n.get_slice("_", 0)] + n.right(1)])
	elif epoca in ["a770", "b820", "d1200"] and (n == "piedra" or n.begins_with("bolo")):
		# las piedras de hoy, algo más pardas: entre la tierra removida del foso se veían blancas y azuladas
		m = (load(PA + "mallas/%s.res" % n) as Mesh).duplicate()
		for s in m.get_surface_count():
			var q: ShaderMaterial = m.surface_get_material(s).duplicate()
			q.set_shader_parameter("tinte", (Vector3(0.80, 0.68, 0.53) if epoca == "d1200" else Vector3(0.92, 0.80, 0.64)) if n == "piedra" else Color(0.90, 0.83, 0.73))
			_con_k[q] = "a"
			m.surface_set_material(s, q)
	elif n.begins_with("hierba") and n.ends_with("_0"):      # los matojos cercanos no se dibujan pegados a la cámara
		m = (load(PA + "mallas/%s.res" % n) as Mesh).duplicate(); var a: ShaderMaterial = m.surface_get_material(0).duplicate()
		a.shader = load(_base + "hierba_cerca.gdshader"); m.surface_set_material(0, a); _con_k[a] = "h"
	else: m = load(PA + "mallas/%s.res" % n)
	if epoca in ["b820", "c950"] and n.begins_with("hierba") and not n.ends_with("_2"): m = _sin_pegadas(m)
	_mallas[n] = m
	return m

## La misma hierba, pero sin las matas pegadas a la camara: en tercera persona sus briznas cruzaban la pantalla entera
func _sin_pegadas(m: Mesh) -> Mesh:
	m = m.duplicate()
	for s in m.get_surface_count():
		var a := m.surface_get_material(s) as ShaderMaterial
		if a == null or not "d < lod_ini ||" in a.shader.code: continue
		var b: ShaderMaterial = a.duplicate(); b.shader = Shader.new()
		b.shader.code = a.shader.code.replace("d < lod_ini ||", "distance(o, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) < 1.15 || d < lod_ini ||")
		_con_k[b] = "h"; m.surface_set_material(s, b)
	return m

## Junto a la iglesia y las casas, el suelo en sombra recibe también la luz que devuelven los muros de barro y piedra; solo con la del cielo salía
## azulado, como asfalto. Se tiñe lo que llega del ambiente; la luz del sol y la de las llamas quedan como estaban
func _suelo_calido(s: Shader, e: String) -> Shader:
	var c := Shader.new()
	# un pico del terreno asomaba 8 cm por la cara encalada de la presa IV: se hunde ese par de vértices, que quedan dentro del muro
	c.code = s.code.replace("void vertex() {", "void vertex() { if (distance(VERTEX.xz, vec2(-66.8, -8.4)) < 0.1) VERTEX.y -= 0.42; if (distance(VERTEX.xz, vec2(-66.0, -8.4)) < 0.1) VERTEX.y -= 0.15;").replace("varying vec3 wn;", """varying vec3 wn;
varying vec3 devuelto;
global uniform float rebote;     // 1 de día, 0,0156 de noche: con la luna, el tinte volvía granate la sombra
void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0), nv = max(dot(NORMAL, VIEW), 1e-4), lh = max(dot(LIGHT, normalize(LIGHT + VIEW)), 0.0);
	float k = 2.0 * lh * lh * ROUGHNESS - 0.5;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION / PI * nl * (1.0 + k * pow(1.0 - nv, 5.0)) * (1.0 + k * pow(1.0 - nl, 5.0)) / devuelto;
}""").replace("	ALBEDO = col * brillo * tinte;", "	devuelto = mix(vec3(1.0), rebote > 0.5 ? vec3(1.22, 1.0, 0.70) : vec3(1.0, 1.0, 0.8), 1.0 - smoothstep(24.0, 40.0, cm));\n	ALBEDO = col * brillo * tinte * devuelto;")\
		.replace("vec3(1.22, 1.0, 0.70)", "vec3(1.04, 1.0, 0.78)" if e == "a770" else "vec3(1.22, 1.0, 0.70)")\
		.replace("smoothstep(24.0, 40.0, cm)", "smoothstep(75.0, 105.0, cm)" if e in ["a770", "b820"] else "smoothstep(24.0, 40.0, cm)")\
		.replace("if (distance(VERTEX.xz, vec2(-66.", "if (%sdistance(VERTEX.xz, vec2(-66." % ("" if e == "c950" else "false && "))      # en a770 y b820, hasta el monasterio; los vértices que se hunden junto a la presa IV son solo de c950
	return c

# ---------------------------------------------------------------- montaje

func _grupo(n: String) -> Node3D:
	var g := Node3D.new(); g.name = n; add_child(g)
	return g

func _poner_mallas(d: Resource) -> void:
	var g := {"suelo": _grupo("Suelo"), "sombra": _grupo("SombraSuelo"), "agua": _grupo("Agua"), "muro": _grupo("Muros")}
	for e: Dictionary in d.get_meta("mallas"):
		var n := MeshInstance3D.new(); n.mesh = e.malla; n.name = e.nombre; n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		match e.tipo:
			"suelo":
				n.material_override = _suelo if e.nivel == 0 else _lejos(epoca)
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"sombra": n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY      # una malla ligera, algo por debajo del suelo visible
			"agua": n.material_override = _mat.agua; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"muro": n.material_override = _muro(e.material)
		g[e.tipo].add_child(n)

func _poner_vegetacion(d: Resource) -> void:
	var b: PackedFloat32Array = d.get_meta("bufer"); var g := {"a": _grupo("Arboles"), "l": _grupo("Lejanos"), "r": _grupo("Rocas"), "h": _grupo("Hierba")}
	for e: Dictionary in d.get_meta("nodos"):
		var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = _malla(e.m); m.instance_count = int(e.n)
		m.buffer = b.slice(int(e.p), int(e.p) + int(e.n) * 16) if epoca != "b820" or e.g != "h" else _sin_tapadas(b.slice(int(e.p), int(e.p) + int(e.n) * 16), e)
		var q: Array = e.b; var a := Vector3(q[0], q[1], q[2]); var c := (a + Vector3(q[3], q[4], q[5])) * 0.5
		# las instancias van en coordenadas del mundo; el alcance se mide desde el centro de la caja
		m.custom_aabb = AABB(a, Vector3(q[3], q[4], q[5]) - a)
		var n := MultiMeshInstance3D.new(); n.multimesh = m; n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		n.cast_shadow = [GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY][int(e.s)]
		n.set_meta("r", PackedFloat32Array(e.r)); n.set_meta("g", e.g); g[e.g].add_child(n)
		if e.g != "l": _nodos.append(n)

## b820: las matas que nacen justo debajo de una losa del cementerio o del brocal de la pileta no se dibujan; sus briznas atravesaban la piedra
const TAPADAS: Array[Vector2] = [Vector2(-8.86, 13.32), Vector2(-8.74, 12.29), Vector2(-8.68, 13.99), Vector2(-8.59, 13.47), Vector2(-8.53, 12.67), Vector2(-8.51, 13.79), Vector2(-7.82, 17.4), Vector2(-7.71, 17.61), Vector2(-7.64, 14), Vector2(-7.64, 18.28), Vector2(-7.63, 19), Vector2(-7.58, 17.96), Vector2(-7.55, 12.94), Vector2(-7.53, 14.28), Vector2(-7.51, 17.42), Vector2(-7.34, 14.14), Vector2(-6, 14.12), Vector2(-5.77, 21.41), Vector2(-5.65, 14.06), Vector2(-5.11, 17.06), Vector2(-5.11, 18.41), Vector2(-5.02, 14.11), Vector2(-4.88, 18.62), Vector2(-4.66, 13.74), Vector2(-4.49, 16.82), Vector2(-4.44, 17.12), Vector2(-4.24, 16.23), Vector2(-3.95, 21.36), Vector2(-3.69, 20.44), Vector2(-3.58, 15.56), Vector2(-3.58, 19.98), Vector2(-3.43, 21.48), Vector2(-3.19, 20.33), Vector2(11.71, 0.9), Vector2(14.25, 0.34), Vector2(15.14, 3.72)]
func _sin_tapadas(b: PackedFloat32Array, e: Dictionary) -> PackedFloat32Array:
	for p in TAPADAS:
		if p.x < e.b[0] - 1.0 or p.x > e.b[3] + 1.0 or p.y < e.b[2] - 1.0 or p.y > e.b[5] + 1.0: continue
		for i in int(e.n):
			if absf(b[i * 16 + 3] - p.x) < 0.02 and absf(b[i * 16 + 11] - p.y) < 0.02:
				for k in [0, 1, 2, 4, 5, 6, 8, 9, 10]: b[i * 16 + k] = 0.0
	return b

## Sigue los ajustes del paisaje (los cambia el menú de calidad)
func _calidad() -> void:
	if epoca == "hoy" or not is_instance_valid(paisaje) or not "distancia_hierba" in paisaje: return
	var q := Vector3(paisaje.distancia_hierba, paisaje.calidad_arboles, paisaje.detalle_suelo)
	if q == _q: return
	_q = q
	get_node("Hierba").visible = q.x > 0.0
	_suelo.set_shader_parameter("alcance_detalle", 70.0 * q.z); _suelo.set_shader_parameter("alcance_relieve", 26.0 * q.z)
	_mat.agua.set_shader_parameter("reflejo", q.y > 0.6)
	for m: ShaderMaterial in _con_k: m.set_shader_parameter("k", q.x if _con_k[m] == "h" else q.y)
	for n in _nodos:
		var r: PackedFloat32Array = n.get_meta("r"); var k := q.x if n.get_meta("g") == "h" else q.y
		n.visibility_range_begin = maxf(r[0] * k + r[1], 0.0); n.visibility_range_end = r[2] * k + r[3] if r[2] > 0.0 else 0.0

func _cuerpo(n: String) -> StaticBody3D:
	var b := StaticBody3D.new(); b.name = n; add_child(b)
	return b

func _forma(b: StaticBody3D, s: Shape3D, t := Transform3D.IDENTITY) -> void:
	var c := CollisionShape3D.new(); c.shape = s; c.transform = t; b.add_child(c)

func _poner_colision(d: Resource) -> void:
	var b := _cuerpo("ColisionSuelo")
	for c: PackedVector3Array in d.get_meta("colision"):
		var s := ConcavePolygonShape3D.new(); s.set_faces(c); s.backface_collision = true; _forma(b, s)
	b = _cuerpo("ColisionMuros")
	for e: Dictionary in d.get_meta("mallas"):
		if e.tipo != "muro" or not e.colision: continue
		var s := ConcavePolygonShape3D.new(); s.set_faces(e.malla.get_faces()); s.backface_collision = true; _forma(b, s)
	b = _cuerpo("ColisionTroncos")
	var t: PackedFloat32Array = d.get_meta("troncos")
	for i in t.size() / 4:
		var s := CylinderShape3D.new(); s.radius = t[i * 4 + 3]; s.height = 2.6; _forma(b, s, Transform3D(Basis(), Vector3(t[i * 4], t[i * 4 + 1] + 0.9, t[i * 4 + 2])))
	b = _cuerpo("ColisionRocas")
	for p: PackedVector3Array in d.get_meta("bolos"):
		var c := Vector3.ZERO
		for v in p: c += v / p.size()
		var q := PackedVector3Array()
		for v in p: q.append(v - c)
		var s := ConvexPolygonShape3D.new(); s.points = q; _forma(b, s, Transform3D(Basis(), c))
		if epoca == "c950" and Vector2(c.x, c.z).distance_to(Vector2(-60.13, -134.5)) < 0.4:      # peña pegada al límite: su labio bajo hacía temblar al que empujaba; costados a plomo
			for v in p: q.append(Vector3(v.x - c.x, 1.0, v.z - c.z)); q.append(Vector3(v.x - c.x, -1.0, v.z - c.z))
			s.points = q
		if epoca == "c950" and normal(c.x, c.z).y < 0.77:      # peñas en cuesta de más de 40 grados: corriendo cuesta abajo se pasaba por encima y se salía volando (2,6 m de caída). Lo que asoma, con costados a plomo: se rodean
			q.clear()
			for v in p:
				if v.y > altura(v.x, v.z) - 0.15: q.append(Vector3(v.x - c.x, 2.0, v.z - c.z)); q.append(Vector3(v.x - c.x, -2.0, v.z - c.z))
			s.points = q
	b = _cuerpo("Limite")
	for i in LIMITE.size():
		var A := LIMITE[i]; var B := LIMITE[(i + 1) % LIMITE.size()]; var s := BoxShape3D.new(); s.size = Vector3(A.distance_to(B) + 0.3, 70, 0.3); var c := (A + B) / 2.0
		_forma(b, s, Transform3D(Basis(Vector3.UP, -(B - A).angle()), Vector3(c.x, 0, c.y)))
