extends Node3D
## Monta el mundo: edificio escaneado, paisaje, luz, personaje, puntos de interés e interfaz.

const INICIO := Vector3(0.7, 0.6, 17.5)
const HORAS := [
	{"nombre": "Tarde", "luz": "tarde", "acimut": 238.0, "elevacion": 42.0, "color": Color(1, 0.93, 0.82), "energia": 3.2},
	{"nombre": "Mañana", "luz": "manana", "acimut": 115.0, "elevacion": 43.0, "color": Color(1, 0.93, 0.82), "energia": 3.2},
	# la luna, casi llena, está donde el sol de la tarde: así sirve el mismo cálculo de rebotes
	{"nombre": "Noche", "luz": "noche", "acimut": 238.0, "elevacion": 42.0, "color": Color(0.74, 0.86, 1.0), "energia": 0.05},
]
# Volúmenes interiores (x sur, z oeste): xmin, xmax, zmin, zmax
# Luz que llega a un cuerpo entre los muros altos de la habitación de los nichos (tarde, mañana, noche): media de la calculada en sus muros y su suelo
const LUZ_PATIO := [Color(0.320, 0.285, 0.245), Color(0.165, 0.178, 0.205), Color(0.0105, 0.0105, 0.0112)]
const DENTRO := [[-2.35, 2.35, -12.6, 9.9], [-8.5, 9.6, -2.35, 2.35], [-7.6, -3.0, -8.4, -2.3]]

var jugador: Jugador
var interfaz: Interfaz
var sonido: Sonido
var sol := DirectionalLight3D.new()
var cielo_dia: Material
var cielo_noche := ShaderMaterial.new()
var linterna := SpotLight3D.new()
var entorno := Environment.new()
var atributos := CameraAttributesPractical.new()
var materiales: Array[ShaderMaterial] = []
var puntos: Array = []
var paisaje: Node3D
var dentro := 0.0
var hora_puesta := -1
const ORDEN_HORAS := [1, 0, 2]          # mañana, tarde y noche: el orden en que se enseñan y se pasan; los números guardados son los de HORAS
var hora_pedida := -1                   # la elegida con la tecla mientras se leen sus luces
var vegetacion_puesta := -1
var sondas: Array[ReflectionProbe] = []
var sondas_visita: Array[ReflectionProbe] = []       # las mismas, con el color medido, y la habitación de los nichos: solo alumbran a quien visita hoy
var sombra_pies := 1.0
var epocas: Epocas
var protagonista: ProtagonistaEpoca      # quién eres en cada época y qué luz llevas
var cuerpo_iglesia: Node3D             # colisión del escaneo, el de hoy o el dividido por elementos
var escaneo_hoy: Node3D
var inicio := INICIO
var guinada_inicio := 0.0
var cajas_dentro: Array = DENTRO
var puntos_hoy: Array = []
var _mirar_hoy: Array = []
var _suelo_hoy

func _ready() -> void:
	acciones()
	luz_y_cielo()
	edificio()
	if ResourceLoader.exists("res://paisaje/paisaje.tscn"):
		var pa: PackedScene = load("res://paisaje/paisaje.tscn")
		if pa:
			paisaje = pa.instantiate()
			add_child(paisaje)
	jugador = Jugador.new()
	jugador.position = INICIO
	add_child(jugador)
	jugador.camara.attributes = atributos
	jugador.guinada = 0.0
	linterna.light_color = Color(1.0, 0.93, 0.82)
	linterna.light_energy = 4.0
	linterna.spot_range = 26.0
	linterna.spot_angle = 27.0
	linterna.spot_angle_attenuation = 0.7
	linterna.shadow_enabled = true
	linterna.light_cull_mask = 0xFFFFF & ~2      # no ilumina a quien la lleva
	linterna.shadow_caster_mask = 0xFFFFF & ~2
	linterna.visible = false
	add_child(linterna)
	personaje()
	jugador.modelo.rotation.y = PI
	sonido = Sonido.new()
	sonido.mundo = self
	add_child(sonido)
	jugador.pasos = sonido.paso
	puntos = JSON.parse_string(FileAccess.get_file_as_string("res://datos/puntos.json"))
	puntos_hoy = puntos
	var ids := puntos.map(func(p: Dictionary) -> String: return p.id)
	Ajustes.vistos = Ajustes.vistos.filter(func(i: String) -> bool: return i in ids or "/" in i)      # los de otras épocas llevan delante la época
	protagonista = ProtagonistaEpoca.new()
	protagonista.mundo = self
	add_child(protagonista)
	epocas = Epocas.new()
	epocas.mundo = self
	add_child(epocas)
	if jugador.animador:
		_mirar_hoy = jugador.animador._puntos
		_suelo_hoy = jugador.animador.apoyo._mapa
	interfaz = Interfaz.new()
	interfaz.mundo = self
	add_child(interfaz)
	var secreto: Node3D = load("res://guiones/secreto_mesa.gd").new()      # detrás de la interfaz: lee antes la tecla
	secreto.mundo = self
	add_child(secreto)
	Ajustes.cambiado.connect(aplicar)
	aplicar()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--prueba"):
			var p: Node = load("res://guiones/prueba.gd").new()
			p.mundo = self
			p.orden = a
			add_child(p)
			return
	interfaz.menu_principal()
	# la última época visitada
	if Ajustes.v.epoca > 0: epocas.viajar(Epocas.ORDEN[Ajustes.v.epoca], interfaz.menu_principal)

func acciones() -> void:
	var t := {"adelante": [KEY_W, KEY_UP], "atras": [KEY_S, KEY_DOWN], "izquierda": [KEY_A, KEY_LEFT], "derecha": [KEY_D, KEY_RIGHT],
		"correr": [KEY_SHIFT], "vista": [KEY_V], "usar": [KEY_E], "mapa": [KEY_M], "pausa": [KEY_ESCAPE], "linterna": [KEY_L], "viajar": [KEY_T], "hora": [KEY_H], "letreros": [KEY_O],
		"mirar_izq": [], "mirar_der": [], "mirar_arriba": [], "mirar_abajo": [], "acercar": []}
	var ejes := {"adelante": [JOY_AXIS_LEFT_Y, -1.0], "atras": [JOY_AXIS_LEFT_Y, 1.0], "izquierda": [JOY_AXIS_LEFT_X, -1.0], "derecha": [JOY_AXIS_LEFT_X, 1.0],
		"mirar_izq": [JOY_AXIS_RIGHT_X, -1.0], "mirar_der": [JOY_AXIS_RIGHT_X, 1.0], "mirar_arriba": [JOY_AXIS_RIGHT_Y, -1.0], "mirar_abajo": [JOY_AXIS_RIGHT_Y, 1.0],
		"acercar": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "correr": [JOY_AXIS_TRIGGER_LEFT, 1.0]}
	var bot := {"usar": JOY_BUTTON_A, "vista": JOY_BUTTON_Y, "mapa": JOY_BUTTON_BACK, "pausa": JOY_BUTTON_START, "linterna": JOY_BUTTON_X, "viajar": JOY_BUTTON_DPAD_UP, "hora": JOY_BUTTON_DPAD_RIGHT, "letreros": JOY_BUTTON_DPAD_DOWN}
	# Godot trae la cruceta y la palanca para moverse por los menús, pero ningún botón para aceptar o volver
	for par in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var b := InputEventJoypadButton.new()
		b.device = -1
		b.button_index = par[1]
		if not InputMap.action_has_event(par[0], b): InputMap.action_add_event(par[0], b)
	for n in t:
		if not InputMap.has_action(n): InputMap.add_action(n, 0.2)
		for k in t[n]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(n, e)
		if ejes.has(n):
			var m := InputEventJoypadMotion.new()
			m.device = -1      # cualquier mando, no solo el primero
			m.axis = ejes[n][0]
			m.axis_value = ejes[n][1]
			InputMap.action_add_event(n, m)
		if bot.has(n):
			var b := InputEventJoypadButton.new()
			b.device = -1
			b.button_index = bot[n]
			InputMap.action_add_event(n, b)

func textura(r: String) -> Texture2D:
	return load(r) if ResourceLoader.exists(r) else null

func edificio() -> void:
	var sh: Shader = load("res://sombreadores/melque.gdshader")
	for p in 5:
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("color_tex", textura("res://texturas/melque/color%d.png" % p))
		m.set_shader_parameter("normal_tex", textura("res://texturas/melque/normal%d.png" % p))
		m.set_shader_parameter("datos_tex", textura("res://texturas/melque/datos%d.png" % p))
		m.set_shader_parameter("lampara_tex", textura("res://texturas/melque/lampara%d.png" % p))
		for k in ["granito_color", "piedra_color", "piedra_normal", "madera_color", "madera_normal"]:
			m.set_shader_parameter(k, textura("res://texturas/detalle/%s.jpg" % k))
		materiales.append(m)
	montar_hoy()

## El escaneo tal como está hoy
func montar_hoy() -> void:
	var e: Node3D = load("res://modelos/melque.glb").instantiate()
	add_child(e)
	escaneo_hoy = e
	for g in e.find_children("*", "MeshInstance3D", true, false):
		for s in g.mesh.get_surface_count():
			var nm: String = g.mesh.surface_get_material(s).resource_name
			g.set_surface_override_material(s, materiales[int(nm.get_slice("_", 1))])
		g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var c: Node3D = load("res://modelos/melque_colision.glb").instantiate()
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "ColisionIglesia"
	for g in c.find_children("*", "MeshInstance3D", true, false):
		var f := ConcavePolygonShape3D.new()
		f.set_faces(g.mesh.get_faces())
		f.backface_collision = true
		var cs := CollisionShape3D.new()
		cs.shape = f
		cuerpo.add_child(cs)
	c.free()
	add_child(cuerpo)
	cuerpo_iglesia = cuerpo

func quitar_hoy() -> void:
	for n in [escaneo_hoy, cuerpo_iglesia]:
		if is_instance_valid(n):
			remove_child(n)
			n.queue_free()
	escaneo_hoy = null
	cuerpo_iglesia = null

## Lo que cambia en el resto del juego al llegar a una época; vacío, el juego de hoy
func preparar_epoca(d: Dictionary) -> void:
	var hoy := d.is_empty()
	protagonista.poner("hoy" if hoy else d.id)      # antes que lo demás: cambia el animador
	puntos = puntos_hoy if hoy else Epocas.lee(Epocas.RAIZ + d.id + "/puntos.json")
	cajas_dentro = DENTRO if hoy else DENTRO + d.get("dentro", [])
	if jugador.animador:
		# la altura fina bajo los pies y lo que mira el personaje al pararse son de cada época
		jugador.animador.apoyo._mapa = _suelo_hoy if hoy else null
		var l := _mirar_hoy
		if not hoy: l = puntos.map(func(p: Dictionary) -> Array: return [Vector3(p.pos[0], p.pos[1], p.pos[2]), Vector3(p.mira[0], p.mira[1], p.mira[2])])
		jugador.animador._punto = -1
		jugador.animador._puntos = l
	for m in materiales: m.set_shader_parameter("luminarias", 0.6 if hoy else 0.0)
	for m in materiales: m.set_shader_parameter("sombra_cuerpo", Vector4(0.0, -1000.0, 0.0, 0.0))      # la sombra de los pies es solo de hoy: si no, viajaba con el sombreador
	for r in sondas: r.ambient_color_energy = 0.22 if hoy else 0.14
	interfaz.rehacer_marcas()
	hora_puesta = -1
	poner_hora(Ajustes.v.hora)

## Altura del terreno, con el de la época si lo hay
func altura_de(x: float, z: float) -> float:
	var hoy := epocas == null or epocas.actual == "hoy"
	if not hoy and epocas.entorno_guion and epocas.entorno_guion.has_method("altura"):
		var a: float = epocas.entorno_guion.altura(x, z)
		if is_finite(a): return a
	var y: float = paisaje.altura(x, z) if paisaje and paisaje.has_method("altura") else 0.0
	return y if hoy or is_finite(y) else 0.0

func luz_y_cielo() -> void:
	var cielo := Sky.new()
	if ResourceLoader.exists("res://texturas/cielo/cielo.hdr"):
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = load("res://texturas/cielo/cielo.hdr")
		cielo.sky_material = pm
	else:
		var s := ProceduralSkyMaterial.new()
		s.sky_top_color = Color(0.16, 0.33, 0.68)
		s.sky_horizon_color = Color(0.62, 0.74, 0.86)
		s.ground_horizon_color = Color(0.62, 0.70, 0.76)
		s.ground_bottom_color = Color(0.36, 0.31, 0.24)
		s.sun_angle_max = 2.0
		cielo.sky_material = s
	cielo_dia = cielo.sky_material
	cielo_noche.shader = load("res://sombreadores/cielo_noche.gdshader")
	cielo_noche.set_shader_parameter("panorama", textura("res://texturas/cielo/noche.hdr"))
	entorno.background_mode = Environment.BG_SKY
	entorno.sky = cielo
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	entorno.tonemap_mode = Environment.TONE_MAPPER_AGX
	entorno.tonemap_exposure = 1.0
	entorno.ssao_radius = 0.7
	entorno.ssao_intensity = 1.6
	entorno.ssil_radius = 3.0
	entorno.ssil_intensity = 0.6
	entorno.ssr_max_steps = 96
	entorno.ssr_fade_in = 0.1
	entorno.glow_enabled = true
	entorno.glow_intensity = 0.35
	entorno.glow_bloom = 0.02
	entorno.glow_hdr_threshold = 1.4
	entorno.fog_enabled = true
	entorno.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	entorno.fog_density = 0.00009
	entorno.fog_light_color = Color(0.62, 0.72, 0.84)
	entorno.fog_aerial_perspective = 0.6
	entorno.fog_sky_affect = 0.0
	entorno.volumetric_fog_density = 0.0
	entorno.volumetric_fog_length = 40.0
	entorno.volumetric_fog_ambient_inject = 0.0
	entorno.adjustment_enabled = true
	entorno.adjustment_contrast = 1.06
	entorno.adjustment_saturation = 1.08
	var we := WorldEnvironment.new()
	we.environment = entorno
	add_child(we)
	atributos.auto_exposure_enabled = true
	atributos.auto_exposure_scale = 0.36
	atributos.auto_exposure_speed = 1.4
	atributos.auto_exposure_min_sensitivity = 45.0
	atributos.auto_exposure_max_sensitivity = 900.0
	sol.shadow_enabled = true
	sol.light_angular_distance = 0.5
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sol.directional_shadow_split_1 = 0.06
	sol.directional_shadow_split_2 = 0.18
	sol.directional_shadow_split_3 = 0.45
	sol.directional_shadow_blend_splits = true
	sol.shadow_bias = 0.03
	sol.shadow_normal_bias = 1.0
	sol.light_volumetric_fog_energy = 2.5
	add_child(sol)
	# Reflejos y luz ambiente interiores para el personaje; los muros usan la luz calculada
	for d in [[Vector3(0, 4.5, -1.3), Vector3(5.4, 11, 23.0)], [Vector3(0.5, 4.5, 0), Vector3(18.6, 11, 5.4)], [Vector3(-5.4, 1.8, -5.4), Vector3(4.6, 4.4, 6.0)]]:
		var r := sonda(d[0], d[1], self)
		sondas.append(r)
		var fv := FogVolume.new()
		fv.position = d[0]
		fv.size = d[1] - Vector3(0.6, 0.6, 0.6)
		var fm := FogMaterial.new()
		fm.density = 0.009
		fm.albedo = Color(1, 0.96, 0.9)
		fm.edge_fade = 0.15
		fv.material = fm
		add_child(fv)
	# sin ella el visitante cogía ahí la luz del cielo entero, como en campo abierto, y a la sombra salía claro y azul
	sondas_visita.append(sonda(Vector3(-6.0, 1.9, 7.0), Vector3(7.0, 4.6, 8.6), self))
	sondas_visita[0].ambient_color_energy = 1.0
	# dentro, la luz calculada en los muros es (1; 0,86; 0,69); con el color de las otras sondas la piel salía naranja
	for r in sondas:
		var v := sonda(r.position, r.size, self)
		v.ambient_color = Color(1.0, 0.86, 0.69).linear_to_srgb()
		v.ambient_color_energy = 0.115      # el resto le llega de arriba, de las bóvedas: ProtagonistaEpoca.boveda
		sondas_visita.append(v)
	for r in sondas_visita: r.reflection_mask = 2

func sonda(centro: Vector3, tam: Vector3, padre: Node) -> ReflectionProbe:
	var r := ReflectionProbe.new()
	r.position = centro
	r.set_meta("y", centro.y)
	r.size = tam
	r.origin_offset = Vector3(0, 1.7 - centro.y, 0)
	r.interior = true
	r.box_projection = true
	r.enable_shadows = true
	r.blend_distance = 0.6
	r.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	r.ambient_color = Color(1.0, 0.88, 0.72)
	r.ambient_color_energy = 0.22
	r.update_mode = ReflectionProbe.UPDATE_ONCE
	r.cull_mask = 1      # sin el personaje (capa 2) ni las marcas de los puntos (capa 3)
	padre.add_child(r)
	return r

func poner_hora(i: int) -> void:
	if i == hora_puesta: return
	hora_puesta = i
	var h: Dictionary = HORAS[i]
	var a := deg_to_rad(h.acimut - 68.0)
	var e := deg_to_rad(h.elevacion)
	var hacia := Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))
	sol.look_at_from_position(hacia * 50.0, Vector3.ZERO)
	# el sol de la foto del cielo está en u=0,6004; se gira para que coincida
	entorno.sky_rotation = Vector3(0, 0.6004 * TAU - a, 0)
	var noche: bool = h.luz == "noche"
	entorno.sky.sky_material = cielo_noche if noche else cielo_dia
	if noche:
		cielo_noche.set_shader_parameter("luna", hacia)
		entorno.sky_rotation = Vector3.ZERO
	entorno.fog_light_color = Color(0.010, 0.013, 0.020) if noche else Color(0.62, 0.72, 0.84)
	entorno.glow_hdr_threshold = 0.5 if noche else 1.4
	# de noche el ojo se adapta, pero no tanto como para que parezca de día
	atributos.auto_exposure_scale = 0.25 if noche else 0.36
	atributos.auto_exposure_max_sensitivity = 6000.0 if noche else 900.0
	RenderingServer.global_shader_parameter_set("rebote", 0.0156 if noche else 1.0)
	sol.light_color = h.color
	sol.light_energy = h.energia
	for p in 5:
		materiales[p].set_shader_parameter("luz_tex", textura(("res://texturas/luz/" if epocas == null or epocas.actual == "hoy" else epocas.carpeta_luz()) + "%s%d.hdr" % [h.luz, p]))
	# las sondas se calculan una sola vez: moverlas un milímetro las obliga a recoger la luz nueva
	for r in sondas + (epocas.sondas if epocas else sondas.slice(0, 0)): r.position.y += 0.001 if r.position.y < r.get_meta("y") + 0.0005 else -0.001
	var hoy := epocas == null or epocas.actual == "hoy"
	for r in sondas: r.reflection_mask = 0xFFFFF & ~2 if hoy else 0xFFFFF
	sondas_visita[0].ambient_color = LUZ_PATIO[i].linear_to_srgb()
	for r in sondas_visita:
		r.visible = hoy
		r.position.y += 0.001 if r.position.y < r.get_meta("y") + 0.0005 else -0.001
	if epocas: epocas.poner_hora(i)      # LUZ-EPOCAS: aquí se cambia también la de la obra

func personaje() -> void:
	if ResourceLoader.exists("res://modelos/personaje.glb"):
		var m: Node3D = load("res://modelos/personaje.glb").instantiate()
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://datos/personaje.json"))
		var l := m.find_children("*", "AnimationPlayer", true, false)
		if l:
			for n in l[0].get_animation_list(): l[0].get_animation(n).loop_mode = Animation.LOOP_LINEAR
		jugador.pisadas = d.pisadas
		jugador.poner_modelo(m, d.animaciones, d.velocidades)
		# cinchas y vivos de la mochila en gris oscuro: casi negros parecían rayas dibujadas
		if ResourceLoader.exists("res://modelos/mochila_costuras.jpg"):
			for g: MeshInstance3D in m.find_children("mochila*", "MeshInstance3D", true, false):
				var t: BaseMaterial3D = g.get_active_material(0).duplicate()
				t.albedo_texture = load("res://modelos/mochila_costuras.jpg")
				g.set_surface_override_material(0, t)
	else:
		var m := MeshInstance3D.new()
		var k := CapsuleMesh.new()
		k.radius = 0.25
		k.height = 1.74
		m.mesh = k
		m.position.y = 0.87
		var n := Node3D.new()
		n.add_child(m)
		jugador.poner_modelo(n, {}, {})

func aplicar() -> void:
	poner_hora(Ajustes.v.hora)
	Ajustes.aplicar(get_viewport(), entorno, sol)
	if epocas:
		epocas.sol_ligero()
		epocas.detallar()
	if get_tree().paused: jugador.camara.fov = jugador.campo_visual()      # en pausa el jugador no actualiza su cámara
	if paisaje and paisaje.has_method("poner_calidad") and vegetacion_puesta != Ajustes.v.vegetacion:
		vegetacion_puesta = Ajustes.v.vegetacion
		paisaje.poner_calidad(vegetacion_puesta)
		if vegetacion_puesta > 2:      # Muy alta y Ultra: hierba, árboles y rocas de verdad más lejos
			# El tope que admite paisaje.gd. Con 2.0 en las tres, la gráfica se caía la mitad de las veces de noche en c950, junto al pozo
			paisaje.distancia_hierba = 1.5
			paisaje.calidad_arboles = 2.0
			paisaje.detalle_suelo = 1.5

func es_interior(p: Vector3) -> bool:
	if p.y > 9.0 or p.y < -1.5: return false
	for b in cajas_dentro:
		if p.x > b[0] and p.x < b[1] and p.z > b[2] and p.z < b[3]: return true
	return false

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("linterna") and jugador.controlable: linterna.visible = not linterna.visible
	elif e.is_action_pressed("hora") and jugador.controlable: pasar_hora()

## La tecla del momento del día: mañana, tarde, noche y otra vez mañana. Sus luces se leen antes en segundo plano, para que no haya tirón
func pasar_hora() -> void:
	if epocas.ocupada: return
	var ya := hora_pedida >= 0
	var de: int = hora_pedida if ya else int(Ajustes.v.hora)
	hora_pedida = ORDEN_HORAS[(ORDEN_HORAS.find(de) + 1) % 3]
	interfaz.anunciar(HORAS[hora_pedida].nombre)
	if ya: return      # se está leyendo otra: el bucle de abajo sigue con esta
	var antes: int = Ajustes.v.hora
	var epoca := epocas.actual
	var leida := -1
	var luces := []      # sujetas hasta que estén puestas
	while leida != hora_pedida:
		leida = hora_pedida
		for r: String in epocas.luces_de_hora(leida):
			if ResourceLoader.exists(r) and ResourceLoader.load_threaded_request(r) == OK:      # de una en una, como en los viajes
				while ResourceLoader.load_threaded_get_status(r) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await get_tree().process_frame
				luces.append(ResourceLoader.load_threaded_get(r))
				await get_tree().process_frame
			if leida != hora_pedida: break
	hora_pedida = -1
	# entretanto se ha viajado, o se ha elegido otro en Opciones: manda lo último
	if epocas.ocupada or epocas.actual != epoca or int(Ajustes.v.hora) != antes: return
	Ajustes.poner("hora", leida)

const DESVIO := 0.35                    # lo que el brazo se aparta del frente del cuerpo hacia donde mira la cámara

## Giro de la linterna respecto al cuerpo, en tercera persona. Con la cámara de lado o de frente a la cara, ninguno: alumbra hacia donde está vuelto el personaje
func desvio_linterna() -> float:
	var g := wrapf(jugador.guinada + PI - jugador.modelo.rotation.y, -PI, PI)
	return clampf(g, -DESVIO, DESVIO) * (1.0 - smoothstep(0.7, 1.5, absf(g)))

func cabeceo_linterna() -> float:
	return clampf(jugador.cabeceo, -0.7, 1.45)

## En primera persona el haz va donde se mira. En tercera sale del cristal de la linterna y va hacia donde está vuelto el cuerpo; arriba y abajo, con la cámara.
## Lo llama ProtagonistaEpoca, ya movidos el jugador y su cámara; y otra vez cuando la mano está en su sitio
func orientar_linterna() -> void:
	if not jugador.primera and jugador.modelo:
		var b := Basis.from_euler(Vector3(cabeceo_linterna(), jugador.modelo.rotation.y + PI + desvio_linterna(), 0.0))
		var foco: Vector3 = protagonista.cristal_linterna(jugador.global_position + Vector3.UP * 1.3 + b * Vector3(0.2, 0.0, -0.35))
		# pegado a un muro, el cristal se mete en la piedra y alumbraba por el otro lado: la luz se queda un palmo antes
		var eje := Vector3(jugador.global_position.x, foco.y, jugador.global_position.z)
		var u := eje.direction_to(foco)
		var toca := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eje, foco + u * 0.15, 1))
		if toca: foco = eje + u * maxf(eje.distance_to(toca.position) - 0.15, 0.0)
		linterna.global_transform = Transform3D(b, foco)
		return
	var c := jugador.camara.global_transform
	var mano := jugador.global_position + Vector3.UP * 1.35 + c.basis.x * 0.22
	var mira := c.origin - c.basis.z * (jugador.dist_real + 12.0)
	linterna.global_transform = Transform3D(c.basis, mano).looking_at(mira, c.basis.y)

func _process(dt: float) -> void:
	dentro = move_toward(dentro, 1.0 if es_interior(jugador.global_position) else 0.0, dt * 1.6)
	# al sol el personaje ya proyecta su sombra: la de contacto se rebaja para no oscurecer dos veces
	var pecho := jugador.global_position + Vector3.UP * 1.1
	var tapado := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pecho, pecho + sol.global_basis.z * 60.0, 1))
	sombra_pies = move_toward(sombra_pies, 0.35 if tapado.is_empty() else 1.0, dt * 3.0)
	if jugador.contacto: jugador.contacto.albedo_mix = sombra_pies
	if epocas.actual == "hoy": sombra_en_suelo()

## La luz del edificio va calculada en sus texturas y la mancha de debajo de los pies no la oscurecía: lo hace el propio sombreador
func sombra_en_suelo() -> void:
	var k := 0.0 if jugador.primera or jugador._solo_sombra or jugador.animador == null else sombra_pies
	var base: Vector3 = jugador.modelo.global_position
	var u: Vector3 = jugador.modelo.global_basis.z
	for m in materiales:
		m.set_shader_parameter("sombra_cuerpo", Vector4(base.x, base.y, base.z, k))
		if k > 0.0:
			for p in jugador.animador.apoyo.pies: m.set_shader_parameter("sombra_pie%d" % p.i, Vector4(p.c.x, p.c.y, p.c.z, atan2(u.x, u.z)))

func ir_a(i: int) -> void:
	var p: Dictionary = puntos[i]
	var pos := Vector3(p.pos[0], p.pos[1], p.pos[2])
	var mira := Vector3(p.mira[0], p.mira[1], p.mira[2])
	var suelo := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 1.2, pos + Vector3.DOWN * 6.0, 1))
	if suelo: pos = suelo.position + Vector3.UP * 0.03
	if epocas.actual != "hoy": pos = epocas.libre(pos.x, pos.z, pos.y)
	var d := mira - (pos + Vector3.UP * 1.6)
	jugador.colocar(pos, atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	if not jugador.primera and epocas.actual == "hoy": dar_sitio(Vector3(d.x, 0, d.z).normalized())

const PIES_A_LA_VISTA := 2.4

## En tercera persona, con un muro a la espalda la cámara no cabe detrás y no se ve a nadie: se adelanta lo justo
func dar_sitio(u: Vector3) -> void:
	var o := jugador.global_position
	var arriba := jugador.global_transform.translated(Vector3.UP * 0.1)
	if jugador.libre(o + Vector3.UP * 1.5, -u * 1.5) >= 1.0: return
	# con metro y medio se le ve; con algo más de dos, también los pies: si se puede, eso
	var va := Vector3.ZERO
	var mejor := 1.49
	for i in range(1, 11):
		var a := u * 0.25 * i
		if jugador.test_move(arriba, a): break
		var hueco := jugador.libre(o + a + Vector3.UP * 1.5, -u * PIES_A_LA_VISTA) * PIES_A_LA_VISTA
		if hueco > mejor + 0.02:
			mejor = hueco
			va = a
		if hueco >= PIES_A_LA_VISTA - 0.01: break
	if va == Vector3.ZERO: return
	var s := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o + va + Vector3.UP * 0.6, o + va + Vector3.DOWN * 0.6, 1))
	if s: jugador.colocar(s.position + Vector3.UP * 0.03, jugador.guinada, jugador.cabeceo)