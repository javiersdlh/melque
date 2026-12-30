class_name Epocas
extends Node
## Lleva de una época a otra. Cada una está descrita en epocas/<id>/epoca.json, puntos.json y escenas.json, que rehace
## un guion de montaje que no va en el repositorio con lo que entrega cada equipo. «hoy» es el juego de siempre: melque.glb y su paisaje.

signal cambiada(id: String)

const ORDEN := ["hoy", "a770", "b820", "c950", "d1200", "e1911"]
const POR_TIEMPO := ["a770", "b820", "c950", "d1200", "e1911", "hoy"]      # el orden en que se enseñan; ORDEN es el de los números guardados en los ajustes
const RAIZ := "res://epocas/"
const HOY := {"id": "hoy", "anio": "Hoy", "nombre": "La iglesia que ha llegado hasta aquí",
	"resumen": "Santa María de Melque tal como está: el edificio escaneado, lo que dejaron las excavaciones y las restauraciones, y su paisaje. La iglesia es la real, escaneada en 2018; el terreno sale de mapas y fotografías aéreas del Instituto Geográfico Nacional."}
const HORAS := ["tarde", "manana", "noche"]
## tipo de luz: energía, alcance, color, altura de la llama, sombra
const LUCES := {
	"vela": [0.32, 4.5, Color(1.0, 0.72, 0.44), 0.045, false], "candil": [0.42, 5.5, Color(1.0, 0.70, 0.41), 0.05, false],
	"hogar": [1.1, 7.0, Color(1.0, 0.61, 0.33), 0.42, true], "hoguera": [1.6, 9.0, Color(1.0, 0.61, 0.33), 0.6, true]}

const LEJOS_PIEZA := 0.6             # con cuánto detalle se dibuja de lejos la obra en los niveles normales

var mundo
var actual := "hoy"
var datos := {}
var ocupada := false
var raiz: Node3D                     # todo lo que es de la época; al irse se suelta entero
var escaneo
var entorno_guion                    # guion del equipo de entorno: pone y quita su suelo, su agua y su vegetación
var gente: Array[Figurante] = []
var luces: Array[Dictionary] = []
var sondas: Array[ReflectionProbe] = []
var personas := {}
var avisos: Array[String] = []       # lo que no se ha podido montar; lo leen las pruebas
var tiempos := {}
var _empuje := 0.0
var _oscuro := 0.0                   # 1 = la vista ya hecha a la oscuridad de dentro
var _t := 0.0

func _ready() -> void:
	name = "Epocas"
	if FileAccess.file_exists(RAIZ + "personas.json"): personas = lee(RAIZ + "personas.json")

static func lee(r: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(r)) if FileAccess.file_exists(r) else {}

static func hay(id: String) -> bool:
	return id == "hoy" or FileAccess.file_exists(RAIZ + id + "/epoca.json")

static func ficha(id: String) -> Dictionary:
	return HOY if id == "hoy" else lee(RAIZ + id + "/epoca.json")

# ---------------------------------------------------------------- el viaje

## Fundido con el rótulo, carga en segundo plano, cambio de mundo y vuelta. despues: qué hacer al llegar
func viajar(id: String, despues := Callable()) -> bool:
	if ocupada or not id in ORDEN or not hay(id): return false
	if id == actual:
		if despues.is_valid(): despues.call()
		return true
	ocupada = true
	Ajustes.en_viaje(true)
	avisos.clear()
	var t0 := Time.get_ticks_msec()
	var f := ficha(id)
	var j: Jugador = mundo.jugador
	j.controlable = false
	mundo.linterna.visible = false
	await mundo.interfaz.bajar_telon(f)
	j.set_physics_process(false)
	j.colocar(j.global_position, j.guinada, j.cabeceo)      # quieto: si venía andando, los pies seguían pisando tras el telón
	desmontar()
	await get_tree().process_frame
	await get_tree().process_frame
	actual = id
	datos = {} if id == "hoy" else f
	if id == "hoy" and _materiales:      # la biblioteca de materiales se queda con lo cargado: hoy no hace falta
		_materiales._hechos.clear()
		_materiales._tex.clear()
	var guion: Dictionary = {} if id == "hoy" else lee(RAIZ + id + "/escenas.json")
	await cargar(id, guion)
	tiempos.carga = Time.get_ticks_msec() - t0
	if id == "hoy":
		mundo.montar_hoy()
	else: await montar(guion)
	mundo.preparar_epoca(datos)
	_cargados = {}      # hasta aquí nadie más sujetaba las texturas de luz: soltadas antes, se leían dos veces
	# dos pasos de física para que los rayos encuentren ya el suelo nuevo
	for i in 3: await get_tree().physics_frame
	var ini: Array = datos.get("inicio", [mundo.INICIO.x, mundo.INICIO.z, 0.0])
	var p: Vector3 = mundo.INICIO if id == "hoy" else libre(ini[0], ini[1])
	mundo.inicio = p
	mundo.guinada_inicio = deg_to_rad(ini[2])
	for g in gente: g.colocar()
	if id != "hoy": poner_hora(Ajustes.v.hora)
	j.colocar(p, mundo.guinada_inicio)
	j.set_physics_process(true)
	Ajustes.poner("epoca", ORDEN.find(id))
	# mientras tapa el telón se compilan los sombreadores y se adapta la vista
	var vel: float = mundo.atributos.auto_exposure_speed
	mundo.atributos.auto_exposure_speed = 40.0
	for i in 30: await get_tree().process_frame
	mundo.atributos.auto_exposure_speed = vel
	tiempos.total = Time.get_ticks_msec() - t0
	ocupada = false
	Ajustes.en_viaje(false)
	await mundo.interfaz.subir_telon()
	cambiada.emit(id)
	if despues.is_valid(): despues.call()
	return true

## Pide todos los recursos a la vez y espera sin parar el juego
func cargar(id: String, guion: Dictionary) -> void:
	var l := {}
	if id == "hoy":
		l["res://modelos/melque.glb"] = true
		l["res://modelos/melque_colision.glb"] = true
	else:
		for n in ["melque_epocas.glb", "colision_epocas.glb", "tapas.glb"]: l[RAIZ + "escaneo/" + n] = true
		for o in datos.obra:
			l[o.archivo] = true
			if o.colision is String and o.colision != "misma": l[o.colision] = true
		for e in guion.get("escenas", []):
			for g in e.gente:
				var r := ruta_persona(g.p)
				if r == "": continue
				l[r] = true
				var fi: Dictionary = personas[String(r).get_file().get_basename()]
				if fi.get("lod", "") != "": l[fi.lod] = true
		if datos.get("entorno", "") != "":
			var suelo: String = String(datos.entorno).get_base_dir() + "/epoca_%s.res" % id
			if ResourceLoader.exists(suelo): l[suelo] = true
	for t in luces_de_hora(int(Ajustes.v.hora)): l[t] = true
	var piden := []
	for r in l:
		if not ResourceLoader.exists(r):
			avisos.append("falta " + r)
			continue
		piden.append(r)
	var hechos := {}
	var pedido := ""                 # CARGA-DE-UNO: pedidos todos a la vez, Godot se queda bloqueado a menudo
	while hechos.size() < piden.size():
		var hasta := Time.get_ticks_usec() + 8000      # en cada fotograma se espera este rato: si no, cada archivo costaba uno entero
		for r in piden:
			if hechos.has(r): continue
			if pedido != r:
				ResourceLoader.load_threaded_request(r, "", false)
				pedido = r
			var e := ResourceLoader.load_threaded_get_status(r)
			while e == ResourceLoader.THREAD_LOAD_IN_PROGRESS and Time.get_ticks_usec() < hasta:
				OS.delay_usec(200)
				e = ResourceLoader.load_threaded_get_status(r)
			if e == ResourceLoader.THREAD_LOAD_IN_PROGRESS: break
			hechos[r] = ResourceLoader.load_threaded_get(r) if e == ResourceLoader.THREAD_LOAD_LOADED else null
			if hechos[r] == null: avisos.append("no se puede cargar " + r)
		mundo.interfaz.avance_telon(float(hechos.size()) / maxf(piden.size(), 1.0))
		await get_tree().process_frame
	_cargados = hechos

var _cargados := {}                  # solo mientras se monta

func recurso(r: String) -> Resource:
	if _cargados.has(r): return _cargados[r]
	return load(r) if ResourceLoader.exists(r) else null

func desmontar() -> void:
	for g in gente: g.queue_free()
	gente.clear()
	luces.clear()
	sondas.clear()
	solo_sombra.clear()
	mundo.sonido.poner_epoca([])
	mundo.jugador.estorbos = Callable()
	for r in mundo.sondas: r.ambient_color = Color(1.0, 0.88, 0.72)      # el de siempre, por si la epoca lo ha cambiado
	if actual == "hoy": mundo.quitar_hoy()
	else:
		if entorno_guion: llamar_entorno("hoy")
		entorno_guion = null
		if is_instance_valid(raiz):
			# fuera del árbol ya mismo: su colisión no puede convivir con la nueva
			remove_child_de(raiz)
			raiz.queue_free()
		raiz = null
		escaneo = null
		# después de soltar la época: su guion, al irse, devuelve los sombreadores que encontró
		if datos.has("sombreador"):
			for m: ShaderMaterial in mundo.materiales:
				m.shader = load("res://sombreadores/melque.gdshader")
				for k in ["luz_obra", "llamas_obra", "llamas_tex"]: m.set_shader_parameter(k, null)
				for k in datos.sombreador: if k != "shader": m.set_shader_parameter(k, null)
			_soltar_luz()
	mundo.cuerpo_iglesia = null
	mundo.get_viewport().use_occlusion_culling = false
	mundo.sol.shadow_caster_mask = 0xFFFFFFFF

## En las épocas hay mucha más obra que hoy: la sombra del sol se lee una vez por punto y no dos, y con el filtro medio, o el bajo con la luna: el alto cuesta hasta 1 ms más y dejaba vistas por debajo de 90 fotogramas. Hoy no cambia
func sol_ligero() -> void:
	mundo.sol.directional_shadow_blend_splits = actual == "hoy"
	mundo.sol.shadow_normal_bias = 2.0 if actual == "c950" else 1.0      # con 1, bajo la cornisa del pórtico la sombra salía en dientes de sierra; no cuesta nada
	# De fábrica hay sitios de tres tamaños para las sombras de las llamas: con varias cerca se quitaban los grandes unas a otras y se rehacían
	# todas en cada fotograma, aunque nada se moviera. En las épocas, 32 sitios iguales, tan finos como el mayor de antes
	var vp: Viewport = mundo.get_viewport()
	vp.positional_shadow_atlas_size = ([4096, 4096, 8192, 16384, 16384] if actual != "hoy" else [4096, 4096, 4096, 8192, 16384])[Ajustes.v.sombras]
	vp.positional_shadow_atlas_16_bits = Ajustes.v.sombras < 4
	# Con varias llamas y la luz de mano, el borde suave de sus sombras costaba casi 1 ms: un grado menos no se distingue a simple vista
	var de_llamas: int = RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW if actual != "hoy" else RenderingServer.SHADOW_QUALITY_SOFT_LOW
	for i in 4: vp.set("positional_shadow_atlas_quad_%d" % i, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16 if actual != "hoy" else [Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_64][i])
	if Ajustes.v.sombras == 4: de_llamas = RenderingServer.SHADOW_QUALITY_SOFT_ULTRA      # Ultra: sin ahorros
	var del_sol: int = [1, 3, 4, 4, 5][Ajustes.v.sombras]
	if actual != "hoy" and Ajustes.v.sombras == 3 and HORAS[Ajustes.v.hora] == "noche": del_sol = RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM
	if actual != "hoy" and Ajustes.v.sombras == 2: del_sol = RenderingServer.SHADOW_QUALITY_SOFT_LOW if HORAS[Ajustes.v.hora] == "noche" else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM
	# Godot rehace todos los sombreadores cada vez que se le pide un filtro, aunque sea el que ya tiene: cada paso de cualquier ajuste, también
	# el volumen, era un tirón (35 ms hoy, 80 y más en las épocas). Solo se le pide si cambia
	if _filtros != [de_llamas, del_sol]:
		_filtros = [de_llamas, del_sol]
		RenderingServer.positional_soft_shadow_filter_set_quality(de_llamas)
		RenderingServer.directional_soft_shadow_filter_set_quality(del_sol)

## Detalle de las piezas: 0, de lejos se dibujan con menos triángulos; 1, enteras a cualquier distancia y las texturas de gente y objetos nítidas también de refilón; 2, además su sombra con la malla entera
var _detalle := []                  # lo puesto: [época montada, detalle]
var _enteras: Array[GeometryInstance3D] = []
var _de_refilon: Array[BaseMaterial3D] = []

func detallar() -> void:
	var d: int = Ajustes.v.detalle
	var q := [raiz.get_instance_id() if is_instance_valid(raiz) else 0, d]
	if _detalle == q: return
	if _detalle.is_empty() or _detalle[0] != q[0]:
		# al irse de una época, sus materiales pueden seguir en memoria: se dejan como estaban
		for m in _de_refilon: m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_enteras.clear()
		_de_refilon.clear()
		var vistos := {}
		for g: MeshInstance3D in mundo.find_children("*", "MeshInstance3D", true, false):
			if is_equal_approx(g.lod_bias, LEJOS_PIEZA): _enteras.append(g)
			if g.mesh == null: continue
			for i in g.mesh.get_surface_count():
				var m := g.get_active_material(i) as BaseMaterial3D
				if m and not vistos.has(m) and m.albedo_texture and m.texture_filter == BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
					vistos[m] = true
					_de_refilon.append(m)
	_detalle = q
	for g in _enteras: if is_instance_valid(g): g.lod_bias = LEJOS_PIEZA if d == 0 else 128.0
	for m in _de_refilon: m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if d == 0 else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for g in solo_sombra: if is_instance_valid(g): g.lod_bias = sesgo_sombra if d < 2 else 1.0

var _filtros := []                   # los dos de la sombra que tiene puestos el motor

func remove_child_de(n: Node) -> void:
	if n.get_parent(): n.get_parent().remove_child(n)

# ---------------------------------------------------------------- montaje

func montar(guion: Dictionary) -> void:
	raiz = Node3D.new()
	raiz.name = "Epoca"
	mundo.add_child(raiz)
	escaneo = load(RAIZ + "escaneo/escaneo_epocas.gd").new()
	escaneo.name = "Escaneo"
	raiz.add_child(escaneo)
	escaneo.montar(mundo.materiales, RAIZ + "escaneo/")
	var oc: Array = datos.ocultar.map(func(x: float) -> int: return int(x))
	escaneo.poner(oc)
	for t in datos.get("sin_tapas", []):
		for g in escaneo.tapas.get(t, []): g.visible = false
		for f in escaneo.formas_tapa.get(t, []): f.set_deferred("disabled", true)
	remiendos()
	mundo.cuerpo_iglesia = escaneo.get_node("ColisionIglesia")
	# lo que pide el equipo de 1911: torre y arcos a la vista, y la luz de dentro para la obra que no la trae calculada.
	# Lo de huecos_epoca.gd ya lo hacen remiendos() y pieza(), que además conocen las canales, la luz de cada época y las fichas.
	var suyo := RAIZ + "obra/%s/%s_epoca.gd" % [actual, actual]
	if ResourceLoader.exists(suyo):
		var u = load(suyo).new()
		u.name = "Propio"
		raiz.add_child(u)
		u.montar(escaneo, mundo.materiales, suyo.get_base_dir() + "/")
	await get_tree().process_frame
	if datos.get("entorno", "") != "":
		var s: GDScript = load(datos.entorno)
		if s and s.can_instantiate():
			entorno_guion = s.new()
			if entorno_guion is Node:
				entorno_guion.name = "Entorno"
				raiz.add_child(entorno_guion)
			llamar_entorno(actual)
		else: avisos.append("entorno_epoca.gd no se puede usar")
		await get_tree().process_frame
	fichas_entorno()
	var n := 0
	for o in datos.obra:
		pieza(o)
		n += 1
		if n % 4 == 0: await get_tree().process_frame
	for d in datos.get("sondas", []):
		var r: ReflectionProbe = mundo.sonda(Vector3(d[0], d[1], d[2]), Vector3(d[3], d[4], d[5]), raiz)
		if d.size() > 6: r.rotation.y = deg_to_rad(d[6])      # girada
		if d.size() > 7: r.set_meta("ambiente", d[7])         # bajo un pórtico: más clara que una habitación
		if d.size() > 10: r.ambient_color = Color(d[8], d[9], d[10])      # al aire libre, la sombra es del color del cielo y no de la piedra
		sondas.append(r)
	# el suelo de cada época llega hasta el pie de los muros, más allá de las sondas de hoy: otras más anchas lo cubren entero
	var anchas := [[Vector3(0, 1.8, -1.3), Vector3(6.6, 5.6, 24.0)], [Vector3(0.3, 1.8, 0), Vector3(19.4, 5.6, 6.8)], [Vector3(-5.3, 1.8, -5.3), Vector3(4.8, 5.2, 6.8)], [Vector3(5.1, 1.8, -5.3), Vector3(3.0, 4.4, 6.6)]]
	# con esas medidas asoman a la calle: en 770, de noche, quedaba una raya roja al pie del ábside. Estas acaban dentro del grueso de los muros, y la de la habitación sur llega a la nave por su paso
	if actual == "a770": anchas = [[Vector3(-0.1, 1.8, -1.15), Vector3(6.1, 5.6, 23.7)], [Vector3(0.175, 1.8, 0), Vector3(19.15, 5.6, 6.7)], [Vector3(-5.3, 1.8, -5.25), Vector3(4.8, 5.2, 6.7)], [Vector3(4.65, 1.8, -5.3), Vector3(3.9, 4.4, 6.6)]]
	for d: Array in anchas:
		var r: ReflectionProbe = mundo.sonda(d[0], d[1], raiz)
		r.blend_distance = 0.1
		r.set_meta("ancha", true)
		sondas.append(r)
	if datos.has("salas"):
		await get_tree().physics_frame
		await get_tree().physics_frame
		for d in datos.salas: sala(Vector3(d[0], d[1], d[2]), Vector3(d[3], 0, d[4]).normalized())
	await poblar(guion)
	gente_aparte()
	retoques_luz()
	if actual == "a770":
		var ojos: Node = load("res://guiones/vista_a770.gd").new()
		ojos.mundo = mundo
		raiz.add_child(ojos)
	paredes_de_hogar()
	mundo.jugador.estorbos = estorbos
	if actual == "b820":
		var ver: Node = load("res://guiones/vista_b820.gd").new()
		ver.mundo = mundo
		raiz.add_child(ver)

## Luz propia de una habitación cerrada, que si no se ve alumbrada por el cielo. Basta un punto de dentro y la dirección de una pared:
## las medidas se toman con rayos hasta los muros
func sala(p: Vector3, u: Vector3) -> void:
	var esp: PhysicsDirectSpaceState3D = mundo.get_world_3d().direct_space_state
	var w := Vector3(-u.z, 0, u.x)
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = 1
	var tiro := func(a: Vector3, b: Vector3) -> float:
		q.from = a
		q.to = b
		var r := esp.intersect_ray(q)
		return a.distance_to(r.position) if r else INF
	var bajo: float = tiro.call(p + Vector3.UP * 1.5, p + Vector3.DOWN * 3.0)
	if bajo < INF: p.y += 1.5 - bajo
	var m: Array[float] = []
	for eje: Vector3 in [u, -u, w, -w]:
		var l: Array[float] = []
		var lado := Vector3(-eje.z, 0, eje.x)
		for a in [-0.8, -0.4, 0.0, 0.4, 0.8]:
			for h in [1.2, 2.0]:
				var d: float = tiro.call(p + Vector3.UP * h + lado * a, p + Vector3.UP * h + lado * a + eje * 14.0)
				if d < INF: l.append(d)
		if l.size() < 4:
			avisos.append("sala en %.1f, %.1f: sin pared" % [p.x, p.z])
			return
		l.sort()
		m.append(l[int(l.size() * 0.3)])      # las puertas y ventanas dan de más
	var alto: float = tiro.call(p + Vector3.UP * 1.5, p + Vector3.UP * 9.0)
	alto = clampf(alto + 1.8, 2.4, 6.5) if alto < INF else 3.6
	var c := p + u * (m[0] - m[1]) * 0.5 + w * (m[2] - m[3]) * 0.5 + Vector3.UP * (alto * 0.5 - 0.35)
	var r: ReflectionProbe = mundo.sonda(c, Vector3(m[0] + m[1] + 0.5, alto + 0.9, m[2] + m[3] + 0.5), raiz)
	r.basis = Basis(u, Vector3.UP, u.cross(Vector3.UP))
	r.origin_offset = Vector3(0, 1.95 - alto * 0.5, 0)
	r.blend_distance = 0.25
	sondas.append(r)

## Trozos del escaneo que otro equipo entrega ya recortados, y el sombreador propio de la época
func remiendos() -> void:
	var fuera := {}
	for n in datos.get("mallas_fuera", []): fuera[n] = true
	if fuera:
		for k in escaneo.mallas:
			for g in escaneo.mallas[k]: if fuera.has(String(g.name)): g.visible = false
	for k in escaneo.tapas:
		for i in escaneo.tapas[k].size():
			var n := String(escaneo.tapas[k][i].name)
			for t: String in datos.get("sin_tapas", []):
				if not n.begins_with(t): continue
				escaneo.tapas[k][i].visible = false
				escaneo.formas_tapa[k][i].set_deferred("disabled", true)
	if datos.get("sin_c00", false): escaneo.formas[0].set_deferred("disabled", true)
	if datos.has("sombreador"):
		for m: ShaderMaterial in mundo.materiales:
			m.shader = load(datos.sombreador.shader)
			for k in datos.sombreador: if k != "shader": m.set_shader_parameter(k, load(datos.sombreador[k]))

func llamar_entorno(id: String) -> void:
	if entorno_guion == null: return
	if entorno_guion.has_method("poner"): entorno_guion.poner(id, mundo.paisaje)

const MATERIALES := RAIZ + "obra/comun/materiales_epoca.gd"
var _materiales                      # guion de la biblioteca, si ha llegado

func vestir(n: Node) -> void:
	if _materiales == null and ResourceLoader.exists(MATERIALES): _materiales = load(MATERIALES)
	if _materiales:
		for r in _materiales.aplicar(n):
			if r.begins_with("melque_"): continue
			var a := "material desconocido: %s" % r
			if r != "" and not a in avisos: avisos.append(a)

## Piedra del propio escaneo: sus cinco páginas de textura
func de_escaneo(n: Node) -> void:
	for g: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for s in g.mesh.get_surface_count():
			var m := g.mesh.surface_get_material(s)
			if m and m.resource_name.begins_with("melque_"): g.set_surface_override_material(s, mundo.materiales[int(m.resource_name.get_slice(".", 0).get_slice("_", 1))])
		g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED

func pieza(o: Dictionary) -> void:
	var ps := recurso(o.archivo) as PackedScene
	if ps == null:
		avisos.append("no se monta " + String(o.archivo))
		return
	var n: Node3D = ps.instantiate()
	n.name = "%s_%s" % [o.equipo, String(o.archivo).get_file().get_basename()]
	poner_bloque(n, o)
	vestir(n)
	de_escaneo(n)
	if String(o.archivo).ends_with("/r1c_zanja.glb") and entorno_guion and entorno_guion.get("_suelo"):      # tierra al pie del pórtico: el mismo suelo que el terreno, sin borde a la vista
		for g: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): g.material_override = entorno_guion._suelo
	var lejos := float(o.get("lejos", 0.0)) if o.get("lejos") != null else 0.0
	var formas: Array[Shape3D] = []
	if o.colision == "misma": formas = solidos(n)
	elif o.colision is String:
		var c := recurso(o.colision) as PackedScene
		if c:
			var cn: Node3D = c.instantiate()
			formas = solidos(cn)
			cn.free()
	var sitios: Array[Transform3D] = [Transform3D.IDENTITY]
	if o.repite != null:
		var l = lee(o.repite) if o.repite is String else o.repite
		if l is Dictionary: l = l.get(actual, l.get("instancias", []))
		sitios.clear()
		for q in l:
			var e := float(q[4]) if q.size() > 4 else 1.0
			sitios.append(Transform3D(Basis(Vector3.UP, deg_to_rad(float(q[3]) if q.size() > 3 else 0.0)).scaled(Vector3.ONE * e), Vector3(q[0], q[1], q[2])))
	if o.repite == null:
		raiz.add_child(n)
		for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false) + ([n] if n is GeometryInstance3D else []):
			if lejos > 0.0: g.visibility_range_end = lejos
			g.lod_bias = LEJOS_PIEZA
			# la luz va en los vértices: simplificar el enlucido de dentro lo manchaba de rayos
			if String(o.archivo).contains("monasterio/edificio_") and (String(g.name).contains("_cal_") or String(g.name).contains("_revoco_")): g.lod_bias = 128.0
			if String(o.archivo).contains("monasterio/torre_abside") and String(g.name).contains("_m1_m1"): g.lod_bias = 128.0      # hace de pared de la habitación con tumba
			g.ignore_occlusion_culling = o.equipo in ["huecos", "piezas", "juntas"] or o.get("nombre", "") == "Interior"
			sombra_ligera(g, o)
			# el suelo y los estucos no dan sombra que se vea y tienen medio millón de triángulos
			if o.get("sombra_doble", false): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			if o.get("sin_sombra", false) or String(n.name).contains("suelos_") or String(n.name).contains("estucos"): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for m in n.find_children("luz_*", "", true, false):
			if not m is GeometryInstance3D: marca_de_luz(m)
	else:
		repetir(n, sitios, lejos, o)
		n.free()
	if o.has("horas"): (n if o.repite == null else raiz.get_child(-1)).set_meta("horas", o.horas)
	if formas.is_empty(): return
	if o.get("sombra_doble", false): tapar(formas)
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "Obra_" + String(o.archivo).get_file().get_basename()
	cuerpo.set_meta("obra", o)
	for s in sitios:
		for f in formas:
			var cs := CollisionShape3D.new()
			cs.shape = f
			cs.transform = s
			cuerpo.add_child(cs)
	raiz.add_child(cuerpo)

const CAPA_GENTE := 1 << 4            # figurantes
const CAPA_PAREDES := 1 << 5          # mallas de colisión que hacen de pared para la luz de los hogares; no las ve nadie más
var sesgo_sombra := 0.05              # detalle de las mallas de sombra; 1 = el de siempre
var solo_sombra: Array[GeometryInstance3D] = []

## Las tejas y los sillares se dibujan enteros, pero su sombra la da la misma malla con muchos menos triángulos.
## La sillería, que cierra la luz de dentro de la iglesia, conserva la suya
func sombra_ligera(g: GeometryInstance3D, o: Dictionary) -> void:
	if String(o.archivo).ends_with("e1911/establo.glb") and g is MeshInstance3D and String(g.mesh.surface_get_material(0).resource_name).get_slice(".", 0) == "cal": g.visible = false      # el remate liso y blanco: lo sustituye remiendos2_cordon
	if String(o.archivo).ends_with("e1911/establo.glb"): return      # la simplificada atraviesa el muro y lo mancha de sombra
	if actual == "c950" and "habitacion_arcos" in String(o.archivo) and (String(g.name).begins_with("teja") or "tejas_" in String(o.archivo)):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # el sol roza la cornisa y la sombra de cada teja salia en dientes de sierra; la del alero la da la tablazon
		return
	if sesgo_sombra >= 0.6 or not g is MeshInstance3D or o.get("sin_sombra", false) or o.get("sombra_doble", false): return
	if String(o.archivo).ends_with("monasterio/soportal.glb"):      # la sombra de sus tejas, de una sola cara, dejaba mordiscos de luz sobre el muro; la pieza es pequeña
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		return
	if actual == "b820" and String(o.archivo).contains("habitacion_arcos"): return      # la sombra de la malla simplificada mordía el muro en dientes, bajo el alero
	if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or String(o.archivo).contains("suelos_") or String(o.archivo).contains("estucos"): return
	var s: MeshInstance3D = g.duplicate(0)
	for c in s.get_children(): c.free()
	s.name = "Sombra_" + g.name
	s.lod_bias = sesgo_sombra
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_sibling(s)
	solo_sombra.append(s)

## La luz de un hogar no atraviesa las paredes de su casa. Para eso basta la malla de colisión, que tiene cien veces menos triángulos
func paredes_de_hogar() -> void:
	mundo.sol.shadow_caster_mask = 0xFFFFFFFF & ~CAPA_PAREDES
	var cajas: Array[AABB] = []          # lo que alcanza cada llama que necesita paredes
	var todas := AABB()
	var hogares: Array[Vector3] = []
	for l in luces:
		if not is_instance_valid(l.nodo): continue
		if l.energia == LUCES.hogar[0]: hogares.append(l.nodo.global_position)
		elif not l.get("cerrada", false) and not l.has("en_casa"): continue
		cajas.append(AABB(l.nodo.global_position, Vector3.ZERO).grow(l.luz.omni_range))
		todas = cajas[0] if cajas.size() == 1 else todas.merge(cajas[-1])
	if cajas.is_empty(): return
	for c: Array in datos.get("pared_fina", []):      # y en su lugar, la sombra de las tablas y los palos de verdad
		var t := MeshInstance3D.new()
		t.name = "ParedFina"
		t.mesh = BoxMesh.new()
		t.mesh.size = Vector3(c[3] - c[0], c[4] - c[1], c[5] - c[2])
		if actual == "d1200":      # una puerta entera, muy cerca del candil: de dos triángulos, su sombra saldría combada
			t.mesh.subdivide_width = 9
			t.mesh.subdivide_height = 15
		t.position = Vector3(c[0] + c[3], c[1] + c[4], c[2] + c[5]) * 0.5
		t.layers = CAPA_PAREDES
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		raiz.add_child(t)
	var sin_caja: bool = datos.get("hogar_sin_caja", false)
	var focos := []                      # las llamas que solo miran paredes: sitio, alcance y caja
	for l in luces:                      # b820, refectorio y casa del abad: la junta entre las dos mitades de la sombra, tumbada a la altura de la llama; de pie pintaba rayas de luz en el suelo
		if actual == "b820" and l.luz.shadow_enabled and l.luz.shadow_caster_mask == CAPA_PAREDES and Rect2(-32.0, -45.0, 16.0, 20.0).has_point(Vector2(l.luz.global_position.x, l.luz.global_position.z)): l.luz.rotation.x = PI / 2.0
	for l in luces:
		if not l.luz.shadow_enabled or l.luz.shadow_caster_mask != CAPA_PAREDES: continue
		if actual == "a770": continue      # aquí, las seis caras de fábrica: por la junta de las dos medias esferas se colaba una raya de luz, bajo las mesas y en la calle. Estas sombras se guardan de un fotograma a otro: dentro no cuesta más
		l.luz.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		if actual == "d1200" and l.has("en_casa"): l.luz.rotation.x = PI / 2.0      # la junta entre las dos mitades de la sombra, tumbada a la altura del candil: de pie dejaba una raya de luz en la calle
		focos.append([l.luz.global_position, l.luz.omni_range, AABB(l.luz.global_position, Vector3.ZERO).grow(l.luz.omni_range)])
	for c in raiz.get_children():
		if not c is StaticBody3D or not c.has_meta("obra"): continue
		for s: CollisionShape3D in c.get_children():
			if not s.shape is ConcavePolygonShape3D: continue
			var v: PackedVector3Array = s.transform * s.shape.get_faces()
			var cerca := {}                  # número de la llama: sus triángulos; cada uno va con la primera que lo alcanza
			for i in range(0, v.size(), 3):
				var q := AABB(v[i], Vector3.ZERO).expand(v[i + 1]).expand(v[i + 2]).grow(0.01)
				if not todas.intersects(q): continue
				var cual := -1
				for k in cajas.size():
					if cajas[k].intersects(q):
						cual = k
						break
				if cual < 0: continue
				if datos.get("sin_pared", []).any(func(c: Array) -> bool: return AABB(Vector3(c[0], c[1], c[2]), Vector3(c[3] - c[0], c[4] - c[1], c[5] - c[2])).encloses(q)): continue      # cacharros: su colisión tosca los cortaba con una sombra recta
				if sin_caja and maxf(q.size.x, q.size.z) < 1.3:      # la caja del propio hogar daba un cuadro de sombra a su alrededor
					var m := q.get_center()
					var suya := false
					for h in hogares: if q.end.y < h.y + 0.5 and Vector2(m.x - h.x, m.z - h.z).length() < 0.9: suya = true
					if suya: continue
				if not cerca.has(cual): cerca[cual] = PackedVector3Array()
				cerca[cual].append_array(v.slice(i, i + 3))      # todas las caras: con el suelo, el zócalo y el techo fuera, la luz salía a la calle
			for k in cerca:
				var d := []
				d.resize(Mesh.ARRAY_MAX)
				d[Mesh.ARRAY_VERTEX] = trocear(cerca[k], focos)
				var m := ArrayMesh.new()
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
				var g := MeshInstance3D.new()
				g.name = "Pared"
				g.mesh = m
				g.layers = CAPA_PAREDES
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				raiz.add_child(g)

## Las llamas que solo miran paredes hacen su sombra en dos medias esferas y no en seis caras: es la tercera parte de trabajo. A cambio, una pared
## de dos triángulos saldría torcida y dejaría pasar luz: se parte en trozos menudos junto a la llama y mayores lejos. Quién se parte lo decide
## cada arista por su cuenta, así dos triángulos vecinos la parten igual y no se abren rendijas
func trocear(v: PackedVector3Array, focos: Array) -> PackedVector3Array:
	var s := PackedVector3Array()
	for i in range(0, v.size(), 3):
		var q := AABB(v[i], Vector3.ZERO).expand(v[i + 1]).expand(v[i + 2]).grow(0.01)
		var cerca: Array = focos.filter(func(f: Array) -> bool: return q.intersects(f[2]))
		if cerca.is_empty():
			s.append_array(v.slice(i, i + 3))
			continue
		var cola: Array[Vector3] = [v[i], v[i + 1], v[i + 2]]
		while not cola.is_empty():
			var c: Vector3 = cola.pop_back()
			var b: Vector3 = cola.pop_back()
			var a: Vector3 = cola.pop_back()
			var x := sobra(a, b, cerca)
			var y := sobra(b, c, cerca)
			var z := sobra(c, a, cerca)
			if x <= 0.0 and y <= 0.0 and z <= 0.0: s.append_array([a, b, c])
			elif x >= y and x >= z:
				var m := (a + b) * 0.5
				cola.append_array([a, m, c, m, b, c])
			elif y >= z:
				var m := (b + c) * 0.5
				cola.append_array([a, b, m, a, m, c])
			else:
				var m := (c + a) * 0.5
				cola.append_array([a, b, m, m, b, c])
	return s

## Largo de la arista si es demasiado para lo cerca que está de alguna llama; si no, cero
func sobra(a: Vector3, b: Vector3, focos: Array) -> float:
	var l := a.distance_to(b)
	if l < 0.12: return 0.0
	for f in focos:
		var d: float = Geometry3D.get_closest_point_to_segment(f[0], a, b).distance_to(f[0])
		if d < f[1] and l > maxf(d * 0.35, 0.12): return l
	return 0.0

## Los muros de la iglesia tapan lo que hay detrás: desde dentro no se dibujan las casas ni el campo que no asoman por una puerta
func tapar(formas: Array[Shape3D]) -> void:
	for f: ConcavePolygonShape3D in formas:
		# solo las paredes: el suelo de la colisión va a ras del que se ve y lo escondería
		var t := f.get_faces()
		var c := PackedVector3Array()
		for i in range(0, t.size(), 3):
			var no := (t[i + 1] - t[i]).cross(t[i + 2] - t[i])
			if absf(no.y) < 0.6 * no.length(): c.append_array(t.slice(i, i + 3))
		var ind := PackedInt32Array()
		ind.resize(c.size())
		for i in c.size(): ind[i] = i
		var a := ArrayOccluder3D.new()
		a.set_arrays(c, ind)
		var n := OccluderInstance3D.new()
		n.name = "Tapa"
		n.occluder = a
		raiz.add_child(n)
	# lo que forma la propia iglesia, y el suelo, no se esconden nunca
	for g: GeometryInstance3D in escaneo.find_children("*", "GeometryInstance3D", true, false): g.ignore_occlusion_culling = true
	if entorno_guion is Node and entorno_guion.has_node("Suelo"): for g in entorno_guion.get_node("Suelo").get_children(): g.ignore_occlusion_culling = true
	mundo.get_viewport().use_occlusion_culling = true

const BLANDOS := ["agua", "llama", "tela_cruda", "tela_color", "ramaje"]
func solidos(n: Node3D) -> Array[Shape3D]:
	var l: Array[Shape3D] = []
	for g: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var caras := PackedVector3Array()
		var t := g.transform
		var q := g.get_parent()
		while q and q != n and q is Node3D:
			t = q.transform * t
			q = q.get_parent()
		for s in g.mesh.get_surface_count():
			var m := g.mesh.surface_get_material(s)
			if m and m.resource_name.get_slice(".", 0) in BLANDOS: continue
			var a := g.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if a[Mesh.ARRAY_INDEX]:
				for i: int in a[Mesh.ARRAY_INDEX]: caras.append(t * v[i])
			else: caras.append_array(t * v)
		if caras.is_empty(): continue
		var f := ConcavePolygonShape3D.new()
		f.set_faces(caras)
		f.backface_collision = true
		l.append(f)
	return l

## Las piezas repetidas van en MultiMesh, por zonas de 30 m para no dibujar lo que queda a la espalda
func repetir(n: Node3D, sitios: Array[Transform3D], lejos: float, o: Dictionary) -> void:
	var g := Node3D.new()
	g.name = "Repite_" + n.name
	raiz.add_child(g)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var malla: Mesh = m.mesh.duplicate()
		for s in malla.get_surface_count(): malla.surface_set_material(s, m.get_active_material(s))
		var local := m.transform
		var q := m.get_parent()
		while q and q != n and q is Node3D:
			local = q.transform * local
			q = q.get_parent()
		var zonas := {}
		for t in sitios:
			var k := Vector2i(int(floorf(t.origin.x / 30.0)), int(floorf(t.origin.z / 30.0)))
			if not zonas.has(k): zonas[k] = []
			zonas[k].append(t * local)
		for k in zonas:
			var centro := Vector3.ZERO
			for t: Transform3D in zonas[k]: centro += t.origin / zonas[k].size()
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = malla
			mm.instance_count = zonas[k].size()
			for i in zonas[k].size(): mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, -centro) * zonas[k][i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.position = centro
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			if lejos > 0.0: mi.visibility_range_end = lejos + 20.0
			if o.get("sin_sombra", false): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if datos.has("luz") and actual != "e1911": mi.set_instance_shader_parameter("luz_fila", -2.0)
			g.add_child(mi)

# ---------------------------------------------------------------- luz calculada de cada época (LUZ-EPOCAS; se hace con Blender)

func carpeta_luz() -> String:
	return RAIZ + "luz/" + (actual + "/" if datos.has("luz") else "")

## Todas las texturas de luz que hacen falta en la época actual para ese momento del día
func luces_de_hora(i: int) -> Array:
	var l := []
	for p in 5: l.append(("res://texturas/luz/" if actual == "hoy" else carpeta_luz()) + "%s%d.hdr" % [HORAS[i], p])
	if datos.has("luz"): l.append_array(luz_de(i))
	return l

func luz_de(i: int) -> Array:
	var f := "noche" if i == 2 else "dia"
	var l := [carpeta_luz() + "obra_%s.hdr" % HORAS[i], carpeta_luz() + "obra_llamas_%s.hdr" % f]
	for p in 5: l.append(carpeta_luz() + "llamas_%s%d.hdr" % [f, p])
	return l

## Cada archivo de obra tiene su bloque de filas en la textura de luz; lo lejano solo recibe el rebote del suelo
func poner_bloque(n: Node3D, o: Dictionary) -> void:
	if not datos.has("luz"): return
	var fila: float = datos.luz.bloques.get(String(o.archivo).trim_prefix(RAIZ + "obra/"), datos.luz.bloques.get(o.get("luz_como", ""), -1.0))     # «luz_como»: los remiendos de juntas leen la luz de la pieza que tapan
	if fila < 0.0 and "poblado" in String(o.archivo): fila = -2.0
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false): g.set_instance_shader_parameter("luz_fila", fila)

func luz_de_obra(i: int) -> void:
	if not datos.has("luz"): return
	var l := luz_de(i)
	var obra: Texture2D = load(l[0])
	var llamas: Texture2D = load(l[1])
	var mats: Array = mundo.materiales + (_materiales._hechos.values() if _materiales else [])
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("luz_obra", obra)
		m.set_shader_parameter("llamas_obra", llamas)
	for p in 5: mundo.materiales[p].set_shader_parameter("llamas_tex", load(l[2 + p]))

func _soltar_luz() -> void:
	if _materiales:
		for m: ShaderMaterial in _materiales._hechos.values():
			m.set_shader_parameter("luz_obra", null)
			m.set_shader_parameter("llamas_obra", null)

# ---------------------------------------------------------------- luces

## Punto vacío de un GLB llamado luz_vela, luz_candil, luz_hogar o luz_hoguera
func marca_de_luz(m: Node3D) -> void:
	for t in LUCES:
		if String(m.name).begins_with("luz_" + t):
			llama_y_luz(t, m.global_position, HORAS)
			if t == "candil":      # los de las casas: sin sombra de sus paredes alumbraban la calle a través del muro
				luces[-1].en_casa = true
				luces[-1].luz.shadow_enabled = true
				luces[-1].luz.light_size = 0.0
				luces[-1].luz.shadow_caster_mask = CAPA_PAREDES
			return

## La última llama puesta no atraviesa los muros: sombra solo de las paredes sencillas (paredes_de_hogar)
func entre_muros() -> void:
	var l: Dictionary = luces[-1]
	if l.luz.shadow_enabled: return      # hogares y hogueras ya la llevan
	l.en_casa = true
	l.luz.shadow_enabled = true
	l.luz.light_size = 0.0
	l.luz.shadow_bias = 0.2      # las paredes sencillas pasan a un dedo de la piedra: con el margen de fábrica se sombreaban solas, a rayas
	l.luz.shadow_normal_bias = 2.5
	l.luz.shadow_caster_mask = CAPA_PAREDES

func llama_y_luz(tipo: String, p: Vector3, horas: Array) -> void:
	var c: Array = LUCES[tipo]
	var n := Node3D.new()
	raiz.add_child(n)
	n.global_position = p
	var o := OmniLight3D.new()
	o.light_color = c[2]
	o.light_energy = c[0]
	o.omni_range = c[1]
	o.omni_attenuation = 1.3
	o.light_size = 0.03 if not c[4] else 0.0      # con sombra, un tamaño mayor que cero cuesta 1 o 2 ms: borde suave fijo
	o.shadow_enabled = c[4]
	o.shadow_blur = 2.0
	o.distance_fade_shadow = 42.0      # tanto como la luz: si la sombra se va antes, de lejos la lumbre atraviesa los muros
	# estas sombras se rehacen a cada fotograma: solo las echan la gente y, bajo techo, unas paredes sencillas (paredes_de_hogar)
	o.shadow_caster_mask = CAPA_GENTE | CAPA_PAREDES | Figurante.CAPA_SOMBRA
	o.distance_fade_enabled = true
	o.distance_fade_begin = 34.0
	o.distance_fade_length = 8.0
	o.position.y = c[3] * 0.8 + (0.25 if c[4] else 0.03)
	o.light_specular = 0.4
	n.add_child(o)
	var q := QuadMesh.new()
	q.size = Vector2(c[3] * 0.75, c[3] * 1.6)
	q.center_offset.y = c[3] * 0.8
	var f := MeshInstance3D.new()
	f.mesh = q
	if c[4]:
		q.size.x = c[3] * 1.35
		var fuego := ShaderMaterial.new()
		fuego.shader = preload("res://sombreadores/hoguera.gdshader")
		f.material_override = fuego
	elif _materiales: f.material_override = _materiales.material("llama")
	else:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(4, 2.2, 0.8)
		f.material_override = m
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.visibility_range_end = 60.0
	n.add_child(f)
	luces.append({"nodo": n, "luz": o, "llama": f, "energia": c[0], "fase": randf() * 100.0, "horas": horas})

func material_de(nombre: String, color: Color) -> Material:
	if _materiales: return _materiales.material(nombre)
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m

func torno(padre: Node3D, radio_a: float, radio_b: float, alto: float, y0: float, mat: Material) -> void:
	var k := CylinderMesh.new()
	k.top_radius = radio_a
	k.bottom_radius = radio_b
	k.height = alto
	k.radial_segments = 20
	k.rings = 1
	var m := MeshInstance3D.new()
	m.mesh = k
	m.position.y = y0 + alto * 0.5
	m.material_override = mat
	padre.add_child(m)

## Vela o candil de barro completos, con lo que los sostiene
func punto_de_luz(l: Dictionary) -> void:
	var p := Vector3(l.pos[0], l.pos[1], l.pos[2])
	if l.get("fuera", false): p.y += mundo.altura_de(p.x, p.z)
	if l.get("solo_luz", false):
		llama_y_luz(l.tipo, p, l.horas)
		luces[-1].llama.visible = false
		if l.has("alcance"): luces[-1].luz.omni_range = l.alcance
		if l.get("cerrada", false):      # con ese alcance pasaría las paredes: sombra con las mismas paredes sencillas del hogar
			luces[-1].cerrada = true
			luces[-1].luz.shadow_enabled = true
		elif l.get("muros", false): entre_muros()
		return
	var n := Node3D.new()
	raiz.add_child(n)
	n.global_position = p
	var barro := material_de("barro_cocido", Color(0.6, 0.38, 0.25))
	var hierro := material_de("hierro", Color(0.1, 0.09, 0.08))
	var madera := material_de("madera_gris", Color(0.4, 0.33, 0.26))
	var alto := 0.0
	var corre := Vector3.ZERO
	var pieza := util(l.glb) if personas.has(l.get("glb", "")) else null      # candil o farol modelado; si falta, el sencillo de siempre
	if pieza: corre = colgar_pieza(n, pieza, l)
	match "" if pieza else String(l.tipo):
		"vela":
			torno(n, 0.045, 0.055, 0.012, 0.0, barro)
			torno(n, 0.013, 0.015, 0.16, 0.012, material_de("estuco", Color(0.86, 0.80, 0.64)))
			alto = 0.172
		"candil":
			torno(n, 0.075, 0.045, 0.035, 0.0, barro)
			alto = 0.04
		"hoguera":
			for k in 7:
				var q := Node3D.new()
				q.rotation = Vector3(1.15, k * TAU / 7.0 + 0.3, 0)
				n.add_child(q)
				torno(q, 0.03, 0.045, 0.5, 0.0, madera)
	if l.has("colgada") and not pieza:
		for k in 3:
			var q := Node3D.new()
			q.position = Vector3(cos(k * TAU / 3.0), 0, sin(k * TAU / 3.0)) * 0.07
			q.rotation = Vector3(-sin(k * TAU / 3.0), 0, cos(k * TAU / 3.0)) * 0.16
			n.add_child(q)
			torno(q, 0.003, 0.003, 0.42, 0.02, hierro)
		torno(n, 0.004, 0.004, float(l.colgada), 0.42, hierro)
	if l.get("suelo", "") == "pie":
		torno(n, 0.10, 0.11, 0.03, -0.03, madera)
		torno(n, 0.03, 0.035, float(l.pos[1]) - 0.06, -float(l.pos[1]) + 0.03, madera)
		torno(n, 0.13, 0.17, 0.05, float(l.get("piso", 0.0)) - float(l.pos[1]), madera)      # piso: cota del suelo si no es 0
	llama_y_luz(l.tipo, p + Vector3.UP * alto + corre, l.horas)
	if l.get("muros", false): entre_muros()
	if l.has("alcance"): luces[-1].luz.omni_range = l.alcance
	if l.has("energia"): luces[-1].energia = l.energia
	if l.has("color"): luces[-1].luz.light_color = Color(String(l.color))      # menos roja: la tierra ocre salía a manchas de color sangre
	if l.has("borde"): luces[-1].luz.shadow_blur = float(l.borde)      # sombra de borde más blando, sin el coste de light_size
	if l.has("fuerza"): luces[-1].llama.material_override.set_shader_parameter("fuerza", l.fuerza)      # llama menos quemada: se ve su dibujo y a quien está detrás
	if pieza and pieza.has_meta("vidrio"): luces[-1].luz.light_cull_mask &= ~CAPA_FAROL
	n.set_meta("horas", l.horas if l.tipo == "hoguera" else HORAS)

const CAPA_FAROL := 1 << 6            # el farol, que su propia llama no alumbra

## Pone un candil o un farol modelado en su pie o colgado de su cuerda; devuelve dónde le queda la llama
func colgar_pieza(n: Node3D, pieza: Node3D, l: Dictionary) -> Vector3:
	n.add_child(pieza)
	if String(l.glb) == "farol":       # con la llama a cinco centímetros, el vidrio y la hojalata deslumbran y la exposición apaga la sala
		pieza.set_meta("vidrio", true)
		for m: MeshInstance3D in pieza.find_children("*", "MeshInstance3D", true, false): m.layers = CAPA_FAROL
	var ll := pieza.find_child("llama", true, false) as Node3D
	var f := ll.global_position - n.global_position if ll else Vector3.ZERO
	if l.has("colgada"):
		pieza.position = Vector3.UP * 0.04 - f      # la llama no se mueve: la luz calculada la tiene ahí
		torno(n, 0.004, 0.004, float(l.colgada) + 0.38 + f.y, 0.04 - f.y, material_de("hierro", Color(0.1, 0.09, 0.08)))
		return Vector3.UP * 0.04
	var c := AABB()
	for m: MeshInstance3D in pieza.find_children("*", "MeshInstance3D", true, false):
		var b := n.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		c = b if c.size == Vector3.ZERO else c.merge(b)
	pieza.position = -Vector3(c.get_center().x, c.position.y, c.get_center().z)
	return pieza.position + f

# ---------------------------------------------------------------- gente

func ruta_persona(t: String) -> String:
	for n in t.split("|"):
		if personas.has(n): return personas[n].ruta
	return ""

func poblar(guion: Dictionary) -> void:
	var sonidos: Array = []
	for e in guion.get("escenas", []):
		if e.has("requiere") and not tiene(e.requiere): continue
		for g in e.gente:
			var nombre := ""
			for n in String(g.p).split("|"):
				if personas.has(n):
					nombre = n
					break
			if nombre == "":
				if not g.get("animal", false): avisos.append("%s: no hay quien haga de %s" % [e.id, g.p])
				continue
			var ps := recurso(personas[nombre].ruta) as PackedScene
			if ps == null: continue
			var f := Figurante.new()
			f.mundo = mundo
			f.escena = e
			f.horas = g.get("horas", e.horas)
			f.name = "%s_%s_%d" % [e.id, nombre, gente.size()]
			mundo.add_child(f)
			f.capa = CAPA_GENTE
			f.montar(ps, personas[nombre], g, util, recurso(personas[nombre].lod) if personas[nombre].get("lod", "") != "" else null)
			gente.append(f)
			if gente.size() % 2 == 0: await get_tree().process_frame
		enlazar(e.id)
		for o in e.get("objetos", []):
			var u := util(o.glb)
			if u == null: continue
			raiz.add_child(u)
			var x: float = o.pos[0]
			var z: float = o.pos[-1]
			u.set_meta("al_suelo", [x, z])
			u.set_meta("horas", e.horas)
			u.global_position = Vector3(x, float(o.pos[1]) if o.pos.size() > 2 else mundo.altura_de(x, z), z)
			u.rotation.y = deg_to_rad(float(o.get("giro", 0.0)))
		for s in e.get("sonidos", []):
			var q: Dictionary = s.duplicate()
			q.horas = e.horas
			sonidos.append(q)
	sonidos.append_array(guion.get("sonidos", []))
	for l in guion.get("luces", []): punto_de_luz(l)
	for s in sonidos:
		if not s.get("dentro", false): s.pos = [s.pos[0], s.pos[1] + mundo.altura_de(s.pos[0], s.pos[2]), s.pos[2]]
		if not s.has("horas"): s.horas = HORAS
	mundo.sonido.poner_epoca(sonidos)

## Si está montado lo que una escena necesita: un equipo, o un archivo de obra por su nombre
func tiene(que: String) -> bool:
	return datos.obra.any(func(o: Dictionary) -> bool: return o.equipo == que or que in String(o.archivo).get_file())

## Quien va pegado a otro o lo lleva del ramal tiene que saber cuál es
func enlazar(id: String) -> void:
	for f in gente:
		if f.escena.id != id: continue
		for c in ["sigue", "ramal"]:
			if not f.datos.has(c): continue
			var a: String = f.datos.sigue.a if c == "sigue" else f.datos.ramal
			for q in gente: if q.escena.id == id and q.datos.get("alias", "") == a: f.enlazar(c, q)

func util(t: String) -> Node3D:
	for n in t.split("|"):
		if n == "piedra":
			var b := BoxMesh.new()
			b.size = Vector3(0.62, 0.44, 0.5)
			var m := MeshInstance3D.new()
			m.mesh = b
			m.position.y = 0.22
			m.material_override = material_de("granito_viejo", Color(0.5, 0.48, 0.42))
			var q := Node3D.new()
			q.add_child(m)
			return q
		if personas.has(n):
			var ps := load(personas[n].ruta) as PackedScene
			if ps:
				var q: Node3D = ps.instantiate()
				vestir_util(q)
				return q
	return null

## Los objetos de mano pueden traer material propio (mimbre, retama): solo se cambian los que conoce la biblioteca
func vestir_util(n: Node3D) -> void:
	if _materiales == null and ResourceLoader.exists(MATERIALES): _materiales = load(MATERIALES)
	if _materiales == null: return
	for g: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for s in g.mesh.get_surface_count():
			var m := g.mesh.surface_get_material(s)
			var k := m.resource_name.get_slice(".", 0) if m else ""
			if m is BaseMaterial3D and m.albedo_texture: continue
			if k == "granito": k = "granito_sillar"
			if k == "encina": k = "madera"
			if k in _materiales.nombres() and k != "llama": g.set_surface_override_material(s, _materiales.material(k))

## Nadie atraviesa a nadie: junto a una persona no se puede avanzar hacia ella, pero sí rodearla o apartarse. Quien insiste
## más de un segundo acaba pasando despacio: así nunca queda encerrado entre la gente y un muro.
func estorbos(p: Vector3, v: Vector3, dt: float) -> Vector3:
	var toca := false
	for g in gente:
		if not g.activo or not g.visible: continue
		var d := p - g.global_position
		if absf(d.y) > 1.5: continue
		d.y = 0.0
		var l := d.length()
		if l > g.radio or l < 0.001: continue
		var n := d / l
		var va := (v - g.avance() * g.vel).dot(n) if g.andando else v.dot(n)
		if va < 0.0:
			toca = true
			v -= n * va * lerpf(1.0, 0.25, smoothstep(0.9, 1.6, _empuje))
	_empuje = _empuje + dt if toca else maxf(_empuje - dt * 0.7, 0.0)
	return v

## Todo lo que se mueve dando sombra obliga a rehacer la de cada llama que lo alumbra, aunque esa llama solo mire paredes: con la luz de mano
## encendida, dentro de la iglesia se rehacían así unas once en cada fotograma. A quien anda cerca de una de ellas la sombra se la hacen unas mallas
## gemelas que no se ven, en una capa que esas llamas no miran: la sombra es la misma y las suyas se quedan hechas
func gente_aparte() -> void:
	var cerca: Array = []                # las llamas que solo miran paredes: sitio y alcance, hasta la esquina de su caja
	for l in luces:
		if not l.luz.shadow_enabled or l.luz.shadow_caster_mask != CAPA_PAREDES: continue
		l.luz.light_cull_mask &= ~Figurante.CAPA_SOMBRA
		cerca.append([Vector2(l.luz.global_position.x, l.luz.global_position.z), l.luz.omni_range * 1.42 + 1.5])
	for g in gente:
		var q: Figurante = g.guia if g.guia else g
		var p := PackedVector2Array([Vector2(q.datos.pos[0], q.datos.pos[-1])])
		for r in q.ruta: p.append(Vector2(r[0], r[1]))
		if q.redonda and q.ruta: p.append(p[1])
		for i in p.size():
			if cerca.any(func(c: Array) -> bool: return c[0].distance_to(Geometry2D.get_closest_point_to_segment(c[0], p[maxi(i - 1, 0)], p[i])) < c[1]):
				g.sombra_aparte()
				break

# ---------------------------------------------------------------- a cada fotograma

## Retoques de luz de una época, si los pide en epocas.json (retoques_luz):
## «llama»: brillo del fuego (1,7 el de siempre, que se quemaba en blanco); «candil_sube»: metros que se aleja la luz de un candil de su apoyo;
## «lumbre»: [x, y, z, ancho, alto, fondo, fuerza] de un fuego al aire libre: lo que el suelo y las tapias devuelven a la gente, y solo a ella
func retoques_luz() -> void:
	var q: Dictionary = datos.get("retoques_luz", {})
	for l in luces:
		var m = l.llama.material_override
		if q.has("llama") and m is ShaderMaterial and m.shader and m.shader.resource_path.ends_with("hoguera.gdshader"): m.set_shader_parameter("fuerza", float(q.llama))
		if q.has("candil_sube") and l.luz.position.y < 0.3: l.luz.position.y += float(q.candil_sube)
	for d: Array in q.get("luz_a_la_boca", []):      # [x, y, z, dx, dy, dz]: un horno es ciego; su resplandor sale por la boca y no a través de la cúpula, que se quedaba negra
		for l in luces:
			if l.nodo.global_position.distance_to(Vector3(d[0], d[1], d[2])) < 0.3: l.luz.position += Vector3(d[3], d[4], d[5])
	for d: Array in q.get("lumbre", []):
		var r: ReflectionProbe = mundo.sonda(Vector3(d[0], float(d[1]) + mundo.altura_de(d[0], d[2]), d[2]), Vector3(d[3], d[4], d[5]), raiz)
		r.reflection_mask = CAPA_GENTE
		r.ambient_color = Color(1.0, 0.80, 0.62)
		r.ambient_color_energy = float(d[6])
		r.intensity = 0.2
		r.set_meta("horas", ["noche"])

func poner_hora(i: int) -> void:
	if actual == "hoy" or not is_instance_valid(raiz): return
	var h: String = HORAS[i]
	if escaneo: escaneo.poner_hora(i)
	luz_de_obra(i)
	for g in gente:
		var si: bool = h in g.horas
		if si and not g.activo and g.is_inside_tree() and not ocupada: g.colocar()
		g.activo = si
		g.visible = si
	for l in luces: l.nodo.visible = h in l.horas
	for n in raiz.get_children():
		if n.has_meta("horas"): n.visible = h in n.get_meta("horas")
	for r in mundo.sondas + sondas:
		r.reflection_mask &= ~(1 << 7)      # la gente que está al aire encima de la iglesia (al_aire, en figurante.gd)
		r.ambient_color_energy = (0.012 if i == 2 else 0.14 * float(r.get_meta("ambiente", 1.0)))
		# de noche, donde arde una llama las paredes devuelven algo de su luz: sin ello la gente vista de espaldas era una silueta negra
		if i == 2 and datos.has("rebote_noche"):
			var caja := AABB(-r.size * 0.5, r.size)
			for l in luces:
				if h in l.horas and caja.has_point(r.global_transform.affine_inverse() * l.nodo.global_position):
					r.ambient_color_energy = float(datos.rebote_noche)
					break
	if datos.has("ambiente_dentro"):      # dentro, la luz que recibe el personaje es la que devuelve el granito gris, no una luz calida de lampara
		var am: Array = datos.ambiente_dentro
		for r in mundo.sondas + sondas:
			if r.has_meta("ambiente") or r.position.x > 11.0: continue      # las casas, con su hogar encendido, conservan el tono calido
			r.ambient_color = Color(am[0], am[1], am[2])
			if i != 2: r.ambient_color_energy *= float(am[3])
	# estas cajas asoman por fuera al pie del ábside: con el rebote de las llamas dejaban una raya naranja en el suelo de la calle
	if i == 2 and actual == "d1200":
		for r in sondas: if r.has_meta("ancha"): r.ambient_color_energy = 0.012
	# en 770 no hace falta: allí las cajas acaban dentro de los muros. Apagarlas quitaba la raya, pero dejaba a la gente de la iglesia en silueta negra
	mundo.sonido.hora_epoca(h)
	if entorno_guion and entorno_guion.has_method("poner_hora"): entorno_guion.poner_hora(i)
	get_tree().call_group("epoca_hora", "poner_hora", i)

func _process(dt: float) -> void:
	if actual == "hoy" or ocupada: return
	_t += dt
	var cam: Camera3D = mundo.jugador.camara
	var o := cam.global_position
	var j: Vector3 = mundo.jugador.global_position
	for g in gente:
		if g.activo: g.mover(dt, o, j, cam.is_position_in_frustum(g.global_position + Vector3.UP * 0.9))
	if datos.has("ojo_noche") and mundo.hora_puesta == 2:      # a oscuras y bajo techo la vista acaba por distinguir los muros; con la luz en la mano, como siempre
		_oscuro = move_toward(_oscuro, 0.0 if mundo.linterna.visible else float(mundo.dentro), dt * 0.8)
		mundo.atributos.auto_exposure_scale = lerpf(0.25, float(datos.ojo_noche[0]), _oscuro)
		mundo.atributos.auto_exposure_max_sensitivity = lerpf(6000.0, float(datos.ojo_noche[1]), _oscuro)
	for l in luces:
		if not l.nodo.visible: continue
		var d := o.distance_to(l.nodo.global_position)
		if d > 45.0: continue
		var f: float = l.fase + _t
		# temblor leve: suma de senos que no se repite a simple vista
		l.luz.light_energy = l.energia * (1.0 + 0.05 * sin(f * 9.1) + 0.04 * sin(f * 14.7 + 1.3) + 0.05 * sin(f * 3.3 + 0.7))
		var a: Vector3 = o - l.nodo.global_position
		l.llama.rotation.y = atan2(a.x, a.z)

# ---------------------------------------------------------------- consultas

## Una sombra que nadie puede ver sale cara: todo lo que se mueve dando sombra obliga a rehacer las seis caras de la sombra de cada llama
## que tiene cerca, aunque esa llama ni lo mire. A quien no le da el sol en ningún punto del cuerpo no le hace falta: su sombra caería donde ya la hay
const PUNTOS_SOL := [Vector3(0, 0.12, 0), Vector3(0, 1.0, 0), Vector3(0, 1.75, 0), Vector3(0.4, 0.7, 0), Vector3(-0.4, 0.7, 0), Vector3(0, 0.7, 0.4), Vector3(0, 0.7, -0.4), Vector3(0.35, 1.4, 0), Vector3(-0.35, 1.4, 0),
	# manos, piernas y cestos de quien está sentado o agachado
	Vector3(0.85, 0.15, 0), Vector3(-0.85, 0.15, 0), Vector3(0, 0.15, 0.85), Vector3(0, 0.15, -0.85), Vector3(0.6, 0.15, 0.6), Vector3(-0.6, 0.15, 0.6), Vector3(0.6, 0.15, -0.6), Vector3(-0.6, 0.15, -0.6),
	Vector3(0.45, 0.15, 0), Vector3(-0.45, 0.15, 0), Vector3(0, 0.15, 0.45), Vector3(0, 0.15, -0.45), Vector3(0.45, 0.8, 0.45), Vector3(-0.45, 0.8, 0.45), Vector3(0.45, 0.8, -0.45), Vector3(-0.45, 0.8, -0.45)]
func al_sol(p: Vector3, alto := 1.0) -> bool:
	var esp: PhysicsDirectSpaceState3D = mundo.get_world_3d().direct_space_state
	var u: Vector3 = mundo.sol.global_basis.z
	for q: Vector3 in PUNTOS_SOL:
		var a := p + q * alto
		if esp.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + u * 90.0, 1)).is_empty(): return true
	return false

## Lo mismo para la gente, que además la da con los hogares y las hogueras y con la luz de mano de quien visita
func da_sombra(p: Vector3, alto := 1.0) -> bool:
	var m: OmniLight3D = mundo.protagonista.luz
	if m.visible and m.global_position.distance_to(p + Vector3.UP) < m.omni_range + 0.6: return true
	for l in luces:
		if l.luz.shadow_enabled and l.luz.shadow_caster_mask & CAPA_GENTE and l.nodo.visible and l.luz.global_position.distance_to(p + Vector3.UP) < l.luz.omni_range + 1.0: return true
	if al_sol(p, alto): return true
	# lo que tiene entre manos (cestos, herramienta) llega más lejos que el cuerpo
	var esp: PhysicsDirectSpaceState3D = mundo.get_world_3d().direct_space_state
	for i in 10:
		var a := p + Vector3(1.25 * alto, 0.12, 0).rotated(Vector3.UP, TAU * i / 10.0)
		if esp.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + mundo.sol.global_basis.z * 90.0, 1)).is_empty(): return true
	return false

## Sitio libre y firme cerca de (x, z), buscado en espiral: ahí cabe el cuerpo y hay suelo debajo
func libre(x: float, z: float, y := NAN) -> Vector3:
	var esp: PhysicsDirectSpaceState3D = mundo.get_world_3d().direct_space_state
	var forma := PhysicsShapeQueryParameters3D.new()
	var k := CapsuleShape3D.new()
	k.radius = 0.25
	k.height = 1.74
	forma.shape = k
	forma.collision_mask = 1
	for i in 160:
		var a := i * 2.399963
		var r := 0.16 * sqrt(float(i)) * (1.0 if i < 60 else 1.8)
		var px := x + cos(a) * r
		var pz := z + sin(a) * r
		var ref: float = y if not is_nan(y) else mundo.altura_de(px, pz)
		var s := esp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(px, ref + 1.4, pz), Vector3(px, ref - 6.0, pz), 1))
		if s.is_empty() or s.normal.y < 0.8: continue
		forma.transform = Transform3D(Basis.IDENTITY, s.position + Vector3.UP * 0.95)
		if esp.intersect_shape(forma, 1).is_empty(): return s.position + Vector3.UP * 0.05
	avisos.append("sin sitio libre junto a (%.1f, %.1f)" % [x, z])
	return Vector3(x, (mundo.altura_de(x, z) if is_nan(y) else y) + 0.1, z)

## Lo que se está mirando: {nombre, certeza, nota}, o vacío
func mirado() -> Dictionary:
	if actual == "hoy": return {}
	var cam: Camera3D = mundo.jugador.camara
	var o := cam.global_position
	var dir := -cam.global_basis.z
	var largo := 40.0
	var r: Dictionary = mundo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dir * largo, 1))
	if r: largo = o.distance_to(r.position) + 0.3
	var mejor: Figurante = null
	for g in gente:
		if not g.activo or not g.visible: continue
		var c := g.global_position + Vector3.UP * (0.5 if g.radio < 0.4 else 1.0)
		var t := (c - o).dot(dir)
		if t < 0.4 or t > minf(largo, 24.0): continue
		var e := o + dir * t - c
		if Vector2(e.x, e.z).length() < 0.42 and absf(e.y) < 0.95:
			largo = t
			mejor = g
	if mejor: return {"nombre": mejor.escena.titulo, "certeza": mejor.escena.certeza, "nota": "Las personas y sus gestos son una recreación." if mejor.escena.certeza != "documentado" else "Escena documentada en una fotografía que Gómez-Moreno publicó en 1919; las personas son una recreación."}
	var zona := ficha_zona(o, dir, r)
	if zona: return zona
	if r and r.collider and r.collider.has_meta("obra"):
		var q: Dictionary = r.collider.get_meta("obra")
		if q.get("solo_dentro", false) and not mundo.es_interior(o): return {}      # visto por una puerta o un hueco desde la calle, ese rótulo confunde
		if String(q.get("nombre", "")) != "": return {"nombre": q.nombre, "certeza": q.get("certeza", ""), "nota": q.get("nota", "")}
	return mirado_entorno(o, dir, r)

## Lo que no tiene colisión propia (un suelo, una cortina, una losa a ras de tierra) y por eso se quedaba con la ficha de lo que
## hay detrás, o sin ninguna. Las cajas [x0, y0, z0, x1, y1, z1] son de cada época, en epocas.json
func ficha_zona(o: Vector3, dir: Vector3, r: Dictionary) -> Dictionary:
	if not datos.has("fichas_zona"): return {}
	var fin: Vector3 = r.position if r else o + dir * 40.0
	for z: Dictionary in datos.fichas_zona:
		if z.get("suelo", false) and (r.is_empty() or r.normal.y < 0.7): continue
		for c: Array in z.cajas:
			var caja := AABB(Vector3(c[0], c[1], c[2]), Vector3(c[3] - c[0], c[4] - c[1], c[5] - c[2]))
			if caja.has_point(fin) or not z.get("suelo", false) and caja.intersects_segment(o, fin): return {"nombre": z.nombre, "certeza": z.certeza, "nota": z.nota}
	return {}

const FOSO := [Vector2(-7.6, -8.9), Vector2(-8.3, -12.5), Vector2(-7, -17), Vector2(4, -18), Vector2(11.2, -13), Vector2(12, -8.4), Vector2(13.5, -5.7), Vector2(14.2, -3.7), Vector2(13.7, 1.3), Vector2(12, 8), Vector2(8, 11.5), Vector2(4.1, 11)]
var _muros := []                     # [nombre de la ficha, caja] de cada muro del entorno, en el orden de sus formas de colisión; las que no la tienen, detrás

func fichas_entorno() -> void:
	_muros.clear()
	if not is_instance_valid(entorno_guion) or not entorno_guion.has_node("Muros"): return
	var con: Array = []
	var sin: Array = []
	for m: Dictionary in recurso(String(datos.entorno).get_base_dir() + "/epoca_%s.res" % actual).get_meta("mallas"):
		if m.tipo != "muro": continue
		var p := String(m.nombre).split("_")
		var n := "Cerca de la finca" if p[0].begins_with("cerca") else ("Presa " + p[1] if p[0] in ["presa", "contra"] else "")
		(con if m.colision else sin).append([n, m.malla.get_aabb()])
	_muros = con + sin.map(func(x: Array) -> Array: return [x[0], x[1].grow(0.3), true])

## Presas, cerca y foso: las fichas del equipo de entorno, que no son piezas de obra
func mirado_entorno(o: Vector3, dir: Vector3, r: Dictionary) -> Dictionary:
	var que := ""
	if r and r.collider and String(r.collider.name) == "ColisionMuros" and r.shape < _muros.size(): que = _muros[r.shape][0]
	elif r and r.collider and String(r.collider.name) == "ColisionSuelo" and actual == "d1200":
		var p := Vector2(r.position.x, r.position.z)
		if not Geometry2D.is_point_in_polygon(p, PackedVector2Array(FOSO)):
			for i in FOSO.size() - 1:
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, FOSO[i], FOSO[i + 1])) < 2.6: que = "Foso"
	elif r.is_empty() or String(r.collider.name) == "Limite":
		# de lejos se reconocen las presas a las que no se llega
		var l: Dictionary = mundo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dir * 170.0, 1))
		if l and String(l.collider.name) == "Limite": l = mundo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(l.position + dir * 0.7, o + dir * 170.0, 1))
		var fin: Vector3 = l.position if l else o + dir * 170.0
		if l and String(l.collider.name) == "ColisionMuros" and l.shape < _muros.size() and (String(_muros[l.shape][0]).begins_with("Presa") or o.distance_to(l.position) < 60.0): que = _muros[l.shape][0]
		else:
			for m in _muros:
				if m.size() > 2 and String(m[0]).begins_with("Presa") and m[1].intersects_segment(o, fin): que = m[0]
	if que == "": return {}
	for c in datos.get("consulta", []): if c.que == que: return {"nombre": que, "certeza": c.certeza, "nota": c.nota}
	return {}
