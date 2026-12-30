class_name Figurante
extends Node3D
## Una persona o un animal de una época pasada. Repite sus actos o hace un recorrido con paradas; apoya los pies en el suelo,
## se fija en quien se le acerca y se apaga de lejos. Lo mueve epocas.gd, que lo llama una vez por fotograma.

const Mirada := preload("res://guiones/mirada_figurante.gd")
const SOMBRA_FINA := 6.0             # hasta aquí da sombra la malla entera; después, la ligera
const LIGERA := 14.0                 # desde aquí se ve la versión de pocos triángulos
const LEJOS := 95.0                  # metros: más allá ni se dibuja ni se mueve
const SOMBRA := 32.0
const GIRO := 2.4                    # rad/s al volverse
const RADIO := 0.47                  # distancia a la que cierra el paso, contando el cuerpo del jugador
const TELA := ["tunica", "falda", "sayo", "manto", "capilla", "velo", "turbante", "chaleco", "mandil", "tejado", "manta", "mandil", "toca", "pantalon"]
const ATENTOS := ["apoyado_baston", "apoyado_lanza", "sostener", "ramal_quieto", "andar_baston", "sentado_suelo", "hilar", "reposo", "hablar", "manos_juntas", "sentado", "sentado_hablar", "cargar_quieto", "barrer", "andar", "cargar"]
## Los animales llaman de otra manera a sus gestos
const OTROS := {"reposo": "estar", "comer": "comer_pesebre", "picotear": "pastar"}
const EN_MANO := ["reposo", "hablar", "andar", "otear"]      # gestos en los que se sigue llevando la herramienta del anterior
## Instante (en segundos) en que la herramienta da en su sitio; medido sobre las animaciones
const GOLPES := {"cavar": [1.42], "tallar_piedra": [0.0, 0.9, 1.8, 2.7]}

var mundo
var escena := {}                     # a qué escena pertenece: título y certeza
var datos := {}
var horas: Array = []
var animal := false
var modelo: Node3D
var anim: AnimationPlayer
var mirada: SkeletonModifier3D
var radio := RADIO
var ficha := {}
var hueso: Skeleton3D
var lejos := LEJOS
var ritmo := 1.0                     # velocidad pedida entre la natural del paso
var guia: Figurante                  # a quién va pegado
var atado: Figurante                 # animal que lleva del ramal
var _ramal: MeshInstance3D
var _vuelta: Array[MeshInstance3D] = []      # los otros tramos del ramal de quien va detrás del animal
var _paso: Node3D                    # argolla de la collera por la que pasa
var _tiros: Array[Array] = []        # [enganche de la collera, el del apero, cuerda]
var _apero: Node3D                   # lo que arrastra con ellos
var _apero_y := 0.0                  # altura que se le dio
var cota := INF                      # cuánto más alto o más bajo está el suelo del apero que el del animal
var _muela: Node3D
var _utiles: Array[Dictionary] = []
var escala := 1.0
var rumbo := 0.0
var quiere_rumbo := 0.0
var clip := ""
var actos: Array = []
var ruta: Array = []
var redonda := false
var marcha := "andar"
var vel := 1.3
var i_acto := 0
var i_ruta := 0
var sentido := 1
var andando := false
var espera := 0.0
var y := 0.0
var _y_suelo := 0.0
var _mira_suelo := 0.0
var _deuda := 0.0
var _cuadro := 0
var _estorba := 0.0
var _t_ant := 0.0
var _mallas: Array = []
var _sombra := true
var _hace_sombra := true            # le da el sol, la lumbre o la luz de mano: si no, su sombra no se vería
var _mira_sombra := randi() % 10     # cuadros que faltan para volver a mirarlo; cada uno en el suyo
var _fina := true
var sombra_fina := SOMBRA_FINA       # sobre un manto blanco la sombra de la malla ligera dejaba manchas
var _enteras: Array = []
var _solo_sombra: Array = []
var _ligeras: Array = []
const CAPA_SOMBRA := 1 << 7          # mallas que solo hacen sombra: las llamas que solo miran paredes no las tienen en cuenta
var aparte := false                  # su sombra la hacen mallas gemelas que no se ven
var _de_cerca: Array = []            # las de la malla entera
var _siempre: Array = []             # y las de lo que lleva en las manos
var _formas: Array = []              # las que cambian de forma con el gesto: [la que se ve, su gemela]
var _formas_ligeras: Array = []      # y las de la ligera, que no tiene animación propia: [la entera, la ligera]
var _lejana := false                 # se ve la versión ligera
var activo := true
var baja := 0.0
var capa := 1

func montar(persona: PackedScene, fi: Dictionary, d: Dictionary, dame: Callable, ligera: PackedScene) -> void:
	datos = d
	ficha = fi
	animal = d.get("animal", false)
	escala = float(d.get("escala", 1.0))
	if d.get("al_aire", false): capa = 1 << 7      # quien trabaja sobre el tejado no coge la penumbra de dentro de la iglesia: su lado en sombra salía negro
	baja = float(d.get("baja", 0.0))
	lejos = float(d.get("lejos", LEJOS))
	sombra_fina = float(d.get("sombra_fina", SOMBRA_FINA))
	modelo = persona.instantiate()
	modelo.scale = Vector3.ONE * escala
	add_child(modelo)
	var l := modelo.find_children("*", "AnimationPlayer", true, false)
	if l:
		anim = l[0]
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_mallas = modelo.find_children("*", "GeometryInstance3D", true, false)
	tenir()
	if d.get("descalzo", false): descalzar()
	var sk := modelo.find_children("*", "Skeleton3D", true, false)
	if sk: hueso = sk[0]
	if hueso and ligera:
		# el cambio lo hace mover(), con todas las piezas a la vez: si cada malla mira su propia distancia, el tronco cambia antes
		# que las piernas, y a unos 14 m faltaba medio cuerpo
		_enteras = _mallas.duplicate()
		var otra := ligera.instantiate()
		for m: MeshInstance3D in otra.find_children("*", "MeshInstance3D", true, false):
			m.owner = null
			m.get_parent().remove_child(m)
			hueso.add_child(m)
			m.skeleton = NodePath("..")
			_mallas.append(m)
			_ligeras.append(m)
			var s: MeshInstance3D = m.duplicate()
			m.visible = false
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			s.visible = false
			s.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			hueso.add_child(s)
			_solo_sombra.append(s)
			for e in _enteras:
				if m.get_blend_shape_count() > 0 and e is MeshInstance3D and e.get_blend_shape_count() == m.get_blend_shape_count(): _formas_ligeras.append_array([[e, m], [e, s]])
		otra.free()
	if hueso and not animal and hueso.find_bone("head") >= 0:
		mirada = Mirada.new()
		mirada.hacia = float(d.get("atento", 1.0))
		hueso.add_child(mirada)
	actos = d.get("actos", [["reposo", 30]])
	ruta = d.get("ruta", [])
	redonda = d.get("redonda", false)
	marcha = elige(d.get("marcha", "andar"))
	poner_utiles(dame)
	poner_tiros()
	for m in _mallas:
		m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		m.layers = capa
	for m in _solo_sombra: m.layers = capa
	for m in _mallas:
		if not m is MeshInstance3D: continue
		for s in m.mesh.get_surface_count():
			var pelo: Material = m.mesh.surface_get_material(s)
			if pelo is BaseMaterial3D and pelo.resource_name.get_slice(".", 0) in ["pelo", "barba", "cejas"]: pelo.metallic_specular = minf(pelo.metallic_specular, 0.08)      # con más, las canas reflejaban el azul del cielo hasta bajo techo
	vel = float(ficha.get(marcha, 0.9 if animal else 1.25)) * escala
	if d.has("vel"):
		ritmo = float(d.vel) / vel
		vel = float(d.vel)
	radio = 0.62 if animal else RADIO
	if animal and float(ficha.get("altura", 1.0)) < 0.6: radio = 0.32

## Los útiles de cada gesto salen del catálogo. Lo que se tiene en la mano no desaparece al descansar entre dos faenas
func poner_utiles(dame: Callable) -> void:
	var fijos: Dictionary = datos.get("util", {})
	for sitio in fijos:
		var q := colgar(dame.call(String(fijos[sitio]).get_slice("@", 0)), sitio, 1.0, String(fijos[sitio]))
		if sitio == "raiz": _apero = q
	var cambia: Dictionary = datos.get("cambia", {})
	var usados := {}
	for a in actos: if ruta.is_empty(): usados[elige(String(a[0]))] = true
	for p in ruta: if p.size() > 3: usados[elige(String(p[3]))] = true
	if ruta: usados[marcha] = true
	var hechos := {}
	for c in usados:
		for u in ficha.get("utiles", {}).get(c, []):
			var id: String = cambia.get(u.id, u.id)
			var sitio: String = "raiz" if u.hueso == "" else u.hueso
			if id == "" or fijos.has(sitio): continue
			var k := id + "/" + sitio
			if not hechos.has(k):
				var n := colgar(dame.call(id.get_slice("@", 0)), sitio, float(u.escala), id)
				if n == null: continue
				hechos[k] = {"nodo": n, "clips": {}, "sitio": sitio}
				if id == "molino_muela": _muela = n
			hechos[k].clips[c] = true
	for k in hechos:
		var h: Dictionary = hechos[k]
		for c in usados:
			if h.clips.has(c): continue
			var libre := true
			for q in hechos.values(): if q.sitio == h.sitio and q.clips.has(c): libre = false
			if libre and (h.sitio == "raiz" or c in EN_MANO and h.sitio != "carga"): h.clips[c] = true
		_utiles.append(h)

func colgar(u: Node3D, sitio: String, cuanto: float, donde := "") -> Node3D:
	if u == null: return null
	if sitio == "raiz": modelo.add_child(u)
	elif hueso and hueso.find_bone(sitio) >= 0:
		var a := BoneAttachment3D.new()
		a.bone_name = sitio
		hueso.add_child(a)
		a.add_child(u)
	else:
		u.free()
		return null
	u.scale = Vector3.ONE * cuanto
	if "@" in donde:
		var v := donde.get_slice("@", 1).split_floats(",")
		u.position = Vector3(v[0], v[1], v[2])
		if v.size() > 3: u.scale *= v[3]
		if v.size() > 4: u.rotation.y = deg_to_rad(v[4])
		if v.size() > 5: u.rotation.x = deg_to_rad(v[5])      # inclinado, para que el mango pase por las dos manos
	var g := u.find_children("*", "GeometryInstance3D", true, false)
	if u is GeometryInstance3D: g.append(u)
	for m in g: m.visibility_range_end = 60.0
	_mallas.append_array(g)
	return u

func enlazar(que: String, otro: Figurante) -> void:
	if que == "sigue": guia = otro
	else:
		atado = otro
		_ramal = cuerda()
		_ramal.top_level = true
		add_child(_ramal)
		if guia != atado: return
		_paso = atado.modelo.find_child("paso_ramal", true, false)
		for i in 3:
			var m := cuerda()
			m.layers = capa
			m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			m.top_level = true
			add_child(m)
			_vuelta.append(m)

func cuerda() -> MeshInstance3D:
	var k := CylinderMesh.new()
	k.top_radius = 0.009
	k.bottom_radius = 0.009
	k.height = 1.0
	k.radial_segments = 6
	k.rings = 0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.33, 0.25, 0.16)
	m.roughness = 0.95
	k.material = m
	var c := MeshInstance3D.new()
	c.mesh = k
	return c

func tender(c: MeshInstance3D, p: Vector3, q: Vector3) -> void:
	c.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (q - p).normalized())).scaled_local(Vector3(1, p.distance_to(q), 1)), (p + q) * 0.5)

## Una cuerda a cada lado, de la collera al apero que arrastra: une los dos nodos que se llaman igual en uno y en otro
func poner_tiros() -> void:
	for n: String in ["tiro_i", "tiro_d"]:
		var l := modelo.find_children(n, "Node3D", true, false)
		if l.size() != 2: continue
		var c := cuerda()
		c.visibility_range_end = 60.0
		modelo.add_child(c)
		_mallas.append(c)
		_tiros.append([l[0], l[1], c])
	if _tiros.is_empty(): _apero = null
	if _apero: _apero_y = _apero.position.y

## El apero arrastrado va dos metros y medio detrás: en una cuesta, su suelo no es el del animal, y se hundía en la parva
func asentar(dt: float) -> void:
	var f := Vector3(sin(rumbo), 0, cos(rumbo))
	var l := Vector3(f.z, 0, -f.x)
	var c := global_position + f * _apero.position.z * escala
	var s: Array = [f * 0.65, -f * 0.65, l * 0.4, -l * 0.4].map(func(v: Vector3) -> float: return suelo(c.x + v.x, c.z + v.z, _y_suelo))
	var k := 1.0 if cota == INF else 1.0 - exp(-dt * 9.0)
	cota = lerpf(0.0 if cota == INF else cota, (s[0] + s[1] + s[2] + s[3]) / 4.0 - global_position.y, k)
	_apero.position.y = _apero_y + cota / escala
	_apero.rotation.x = lerp_angle(_apero.rotation.x, -atan2(s[0] - s[1], 1.3), k)
	_apero.rotation.z = lerp_angle(_apero.rotation.z, atan2(s[2] - s[3], 0.8), k)

## Quien va detrás del animal no puede llevar el ramal en línea recta, que lo atravesaría: va por fuera de la grupa, pasa por la argolla
## de la collera y, pegado al cuello, que se mueve, llega a la cabezada
func rodear(p: Vector3) -> void:
	var alto := float(atado.ficha.get("altura", 1.38)) / 1.38 * atado.escala
	var a := atado.global_transform * (Vector3(-0.35, 1.05, -0.45) * alto)
	var b := _paso.global_position if _paso else atado.global_transform * (Vector3(-0.30, 1.15, 0.28) * alto)
	tender(_ramal, p, a)
	tender(_vuelta[0], a, b)
	var c := atado.punto_ramal(Vector3(-0.12, -0.02, 0.015), "cuello2")
	tender(_vuelta[1], b, c)
	tender(_vuelta[2], c, atado.punto_ramal(Vector3(-0.075, -0.13, 0.17)))

## Mano de la persona o ronzal del animal
func punto_ramal(donde := Vector3(0.0, -0.17, 0.15), cual := "cabeza") -> Vector3:
	var h := hueso.find_bone(cual if animal else "utensilio_r")
	if h < 0: return global_position + Vector3.UP
	var t := hueso.global_transform * hueso.get_bone_global_pose(h)
	if not animal: return t.origin
	return t.origin + (t.basis * hueso.get_bone_global_rest(h).basis.inverse()) * donde * float(ficha.get("altura", 1.0))

## El primero de los gestos pedidos que tenga esta persona
func elige(t: String) -> String:
	if anim == null: return ""
	for n in t.trim_prefix("-").split("|"):
		if anim.has_animation(n): return n
		if OTROS.has(n) and anim.has_animation(OTROS[n]): return OTROS[n]
	for n in ["reposo", "estar"]: if anim.has_animation(n): return n
	var l := anim.get_animation_list()
	return l[0] if l.size() else ""

## Ropa de otro tono, para que dos personas con el mismo cuerpo no sean iguales
func tenir() -> void:
	if not datos.has("tinte") or datos.tinte == "ffffff": return
	var c := Color(String(datos.tinte)).srgb_to_linear()
	var donde: Array = datos.get("tinte_en", TELA)
	var hechos := {}
	for g in _mallas:
		if not g is MeshInstance3D: continue
		for s in g.mesh.get_surface_count():
			var m: Material = g.get_active_material(s)
			if not m is BaseMaterial3D or not m.resource_name.get_slice(".", 0) in donde: continue
			if not hechos.has(m):
				var q: BaseMaterial3D = m.duplicate()
				q.albedo_color = Color(m.albedo_color.srgb_to_linear() * c).linear_to_srgb()
				q.albedo_color.a = m.albedo_color.a
				hechos[m] = q
			g.set_surface_override_material(s, hechos[m])

## Sin zapatos ni calzas: el pie que se lava no puede llevarlos puestos
func descalzar() -> void:
	for g in _mallas:
		if not g is MeshInstance3D: continue
		for s in g.mesh.get_surface_count():
			var m: Material = g.get_active_material(s)
			if not m is BaseMaterial3D or not m.resource_name.get_slice(".", 0) in ["calzado", "calzas"]: continue
			var q: BaseMaterial3D = m.duplicate()
			q.albedo_texture = null
			q.albedo_color = Color(0.70, 0.50, 0.40)
			q.roughness = 0.6
			g.set_surface_override_material(s, q)

## En su sitio y con el gesto ya empezado, cada uno por un punto distinto
func colocar() -> void:
	var p: Array = datos.pos
	var x: float = p[0]
	var z: float = p[-1]
	y = float(p[1]) if p.size() > 2 else mundo.altura_de(x, z)
	_estorba = 0.0
	if ruta.size() > 1:
		i_ruta = 0
		sentido = 1
		x = ruta[0][0]
		z = ruta[0][1]
	_y_suelo = y if datos.get("fijo", false) else suelo(x, z, y)
	y = _y_suelo
	global_position = Vector3(x, y - baja, z)
	if datos.has("mira"): rumbo = atan2(datos.mira[0] - x, datos.mira[1] - z)
	quiere_rumbo = rumbo
	rotation.y = rumbo
	if datos.get("cuesta", false): recostar(x, z)
	if ruta.size() > 1: llegar()
	else: acto(0, true)
	if ruta.size() > 1 and espera > 0.0: espera *= randf_range(0.2, 1.0)

## Un animal grande parado en una cuesta sigue la pendiente: si no, las patas de un extremo quedaban en el aire
func recostar(x: float, z: float) -> void:
	var a := Vector3(0, 0, 0.6 * escala).rotated(Vector3.UP, rumbo)
	var b := Vector3(0.2 * escala, 0, 0).rotated(Vector3.UP, rumbo)
	var delante := suelo(x + a.x, z + a.z, y)
	var detras := suelo(x - a.x, z - a.z, y)
	rotation.x = atan2(detras - delante, 1.2 * escala)
	rotation.z = atan2(suelo(x + b.x, z + b.z, y) - suelo(x - b.x, z - b.z, y), 0.4 * escala)
	_y_suelo = (delante + detras) * 0.5
	y = _y_suelo
	global_position.y = y - baja

func suelo(x: float, z: float, cerca: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, cerca + 1.3, z), Vector3(x, cerca - 3.0, z), 1)
	var r: Dictionary = mundo.get_world_3d().direct_space_state.intersect_ray(q)
	return r.position.y if r else cerca

func acto(i: int, primero := false) -> void:
	i_acto = i % actos.size()
	var a: Array = actos[i_acto]
	var n := elige(String(a[0]))
	if n == "": return
	var suelto := a.size() < 2
	var dura: float = anim.get_animation(n).length
	espera = dura if suelto else float(a[1])
	if primero:
		# un grupo que reza a la vez apenas se separa; los demás, cada uno a lo suyo
		var f: float = float(datos.get("fase", randf()))
		if actos.size() > 1: espera = maxf(espera - (f if datos.get("unidos", false) else f * espera * 0.8), 0.5)
	poner(n, suelto, String(a[0]).begins_with("-"), primero)

func poner(n: String, una_vez := false, atras := false, de_golpe := false) -> void:
	if anim == null or n == "": return
	if n == clip and not una_vez: return
	anim.get_animation(n).loop_mode = Animation.LOOP_NONE if una_vez else Animation.LOOP_LINEAR
	var mezcla := 0.0 if de_golpe else 0.35
	if atras: anim.play_backwards(n, mezcla)
	else: anim.play(n, mezcla)
	clip = n
	for u in _utiles: u.nodo.visible = u.clips.has(n)
	if de_golpe and not una_vez: anim.seek(randf() * anim.get_animation(n).length if not datos.get("unidos", false) else fmod(float(datos.get("fase", 0.0)) * 1.7, anim.get_animation(n).length), true)
	_t_ant = anim.current_animation_position
	if n == marcha and ruta: anim.speed_scale = ritmo
	else: anim.speed_scale = 1.0 if una_vez else randf_range(0.94, 1.05)

## Ha llegado a un punto del recorrido: se para si toca o sigue
func llegar() -> void:
	var p: Array = ruta[i_ruta]
	andando = false
	_estorba = 0.0
	if p.size() > 2:
		espera = float(p[2]) * randf_range(0.8, 1.25)
		poner(elige(p[3] if p.size() > 3 else "reposo"))
		if p.size() > 4: quiere_rumbo = atan2(p[4][0] - global_position.x, p[4][1] - global_position.z)
	else:
		espera = 0.0
		seguir_ruta()

func seguir_ruta() -> void:
	if redonda: i_ruta = (i_ruta + 1) % ruta.size()
	else:
		if i_ruta + sentido < 0 or i_ruta + sentido >= ruta.size(): sentido = -sentido
		i_ruta += sentido
	andando = true
	poner(marcha)

## Dirección en que avanza; cero si está parado
func avance() -> Vector3:
	return Vector3(sin(rumbo), 0, cos(rumbo)) if andando and _estorba <= 0.0 else Vector3.ZERO

## camara y jugador: posiciones; ve: si cae en el encuadre
func mover(dt: float, camara: Vector3, jugador: Vector3, ve: bool) -> void:
	if not activo: return
	var d := camara.distance_to(global_position)
	if d > lejos:
		if visible: visible = false
		return
	# si la cámara se mete en el cuerpo, se quita de en medio
	var plano := Vector2(camara.x - global_position.x, camara.z - global_position.z).length()
	visible = not (plano < hueco_camara() and camara.y > global_position.y - 0.2 and camara.y < global_position.y + 1.9)
	_mira_sombra -= 1
	if _mira_sombra <= 0 and d < SOMBRA:
		_mira_sombra = 10
		_hace_sombra = mundo.epocas.da_sombra(global_position, 1.0 if not animal else clampf(float(ficha.get("altura", 1.0)) / 1.75, 0.2, 1.0))
	if (d < SOMBRA and _hace_sombra) != _sombra:
		_sombra = not _sombra
		for m in _solo_sombra: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if _sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # aun escondidas, obligan a rehacer las sombras
		for m in _mallas: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _sombra and not aparte else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for m in _solo_sombra: m.visible = false
		_fina = true
		gemelas()
	# en tercera persona, quien se cruza a un palmo de la cámara tapaba media pantalla
	if plano < 1.05 and mundo.epocas.actual == "b820" and not mundo.jugador.primera and absf(camara.y - global_position.y - 0.9) < 1.1: visible = false
	if _ligeras and (d > LIGERA + (-0.5 if _lejana else 0.5)) != _lejana:
		_lejana = not _lejana
		for m in _enteras: m.visible = not _lejana
		for m in _ligeras: m.visible = _lejana
		for m in _solo_sombra: m.visible = _sombra and not _fina and (aparte or not _lejana)
	if _solo_sombra and _sombra and (d < sombra_fina) != _fina:
		_fina = d < sombra_fina
		for m in _enteras: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _fina and not aparte else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for m in _solo_sombra: m.visible = not _fina and (aparte or not _lejana)
		gemelas()
	if guia:
		var s: Array = datos.sigue.pos
		global_position = guia.global_position + Vector3(s[0], s[1] + (guia.cota if guia.cota != INF else 0.0), s[2]).rotated(Vector3.UP, guia.rumbo)
		rumbo = guia.rumbo
		quiere_rumbo = rumbo
		rotation.y = rumbo
	elif ruta.size() > 1 and mundo.epocas.actual == "a770" and apartarse(dt, jugador): pass
	elif ruta.size() > 1: andar(dt, jugador)
	else:
		espera -= dt
		if espera <= 0.0 and actos.size() > 1: acto(i_acto + 1)
	if absf(wrapf(quiere_rumbo - rumbo, -PI, PI)) > 0.001:
		rumbo = rotate_toward(rumbo, quiere_rumbo, GIRO * dt)
		rotation.y = rumbo
	if _apero: asentar(dt)
	atender(dt, jugador)
	if _vuelta and atado.hueso and d < 40.0: rodear(punto_ramal())      # en cada fotograma: si el niño quedaba fuera del encuadre, la cuerda se le escapaba de la mano
	# de lejos o de espaldas a la cámara el gesto se calcula menos veces
	_deuda += dt
	_cuadro += 1
	var cada := 1 if d < 14.0 else (2 if d < 30.0 else 4)
	if not ve: cada = maxi(cada * 2, 6)
	if anim == null or _cuadro % cada != 0: return
	anim.advance(_deuda)
	_deuda = 0.0
	if _formas and _sombra and _fina: copiar_formas()
	if _formas_ligeras and (_lejana or not _fina):
		for q: Array in _formas_ligeras: for i in q[0].get_blend_shape_count(): q[1].set_blend_shape_value(i, q[0].get_blend_shape_value(i))
	if _muela and clip == "moler":
		_muela.position = Vector3(0.0, 0.0, 0.39)
		_muela.rotation.y = TAU * anim.current_animation_position / anim.current_animation_length
	for t in _tiros: tender(t[2], t[0].global_position, t[1].global_position)
	if atado and atado.hueso and d < 40.0 and not _vuelta: tender(_ramal, punto_ramal(), atado.punto_ramal())
	if _ramal: _ramal.visible = d < 40.0
	for m in _vuelta: m.visible = d < 40.0
	if datos.has("golpe") and d < 60.0: golpear()

## A qué distancia de la cámara deja de verse: en 1911 y en tercera persona, antes, porque el pastor llegaba a tapar un tercio de la pantalla
func hueco_camara() -> float:
	return 1.05 if mundo.epocas.actual == "e1911" and not mundo.jugador.primera else 0.38

## Su sombra pasa a unas mallas gemelas que no se ven, en una capa aparte (epocas.gd, gente_aparte): moverse dando sombra obliga a rehacer la de
## todas las llamas que lo alumbran
func sombra_aparte() -> void:
	if aparte: return
	aparte = true
	for m in _solo_sombra: m.layers = CAPA_SOMBRA
	for m: GeometryInstance3D in _mallas:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m in _ligeras: continue      # la suya ya está en _solo_sombra
		var s: GeometryInstance3D = m.duplicate(0)
		for c in s.get_children(): c.free()
		s.layers = CAPA_SOMBRA
		if m.get_parent() is Skeleton3D: m.add_sibling(s)
		else:
			s.transform = Transform3D.IDENTITY
			m.add_child(s)      # se esconde con ella, como la herramienta que se deja
		(_de_cerca if m in _enteras else _siempre).append(s)
		if m is MeshInstance3D and m.get_blend_shape_count(): _formas.append([m, s])
	gemelas()

## Cuáles hacen ahora la sombra: de cerca, las de la malla entera; después, las de la ligera (_solo_sombra), y siempre las de lo que lleva en las manos
func gemelas() -> void:
	for q: Array in [[_de_cerca, _sombra and _fina], [_siempre, _sombra]]:
		for s: GeometryInstance3D in q[0]:
			s.visible = q[1]
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if q[1] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	copiar_formas()

## El vuelo de una falda o de un manto lo pone cada gesto en la malla que se ve; el esqueleto ya lo comparten
func copiar_formas() -> void:
	for q: Array in _formas: for i in q[0].get_blend_shape_count(): q[1].set_blend_shape_value(i, q[0].get_blend_shape_value(i))

func golpear() -> void:
	var t := anim.current_animation_position
	for g: float in GOLPES.get(clip, []):
		if (_t_ant < g and t >= g) or (t < _t_ant and (g > _t_ant or g <= t)): mundo.sonido.golpe(datos.golpe, global_position + Vector3(sin(rumbo), 0.5, cos(rumbo)) * 0.6)
	_t_ant = t

func andar(dt: float, jugador: Vector3) -> void:
	if mundo.epocas.actual == "b820" and apartarse(dt, jugador): return
	if not andando:
		espera -= dt
		if espera <= 0.0 and _estorba <= 0.0: seguir_ruta()
		return
	var m := Vector2(ruta[i_ruta][0], ruta[i_ruta][1])
	var aqui := Vector2(global_position.x, global_position.z)
	var falta := m - aqui
	if falta.length() < 0.12:
		llegar()
		return
	quiere_rumbo = atan2(falta.x, falta.y)
	# alguien delante: se para y espera; si no se aparta, se da la vuelta
	var j := Vector2(jugador.x, jugador.z) - aqui
	var delante := j.length() < 1.15 + radio * 0.5 + (0.5 if marcha == "cargar" else 0.0) and absf(jugador.y - global_position.y) < 1.6 and j.normalized().dot(falta.normalized()) > 0.45
	if delante:
		if _estorba <= 0.0: poner(elige({"cargar": "cargar_quieto", "andar_baston": "apoyado_baston", "andar_lanza": "apoyado_lanza"}.get(marcha, "reposo")))
		_estorba += dt
		if _estorba > 7.0:
			_estorba = 0.0
			if redonda: sentido = 1
			else:
				sentido = -sentido
				i_ruta = clampi(i_ruta + sentido, 0, ruta.size() - 1)
			poner(marcha)
		return
	if _estorba > 0.0:
		_estorba = 0.0
		poner(marcha)
	var torcido := absf(wrapf(quiere_rumbo - rumbo, -PI, PI))
	if torcido > 0.9: return      # primero se vuelve
	var paso := minf(vel * dt * lerpf(1.0, 0.55, torcido / 0.9), falta.length())
	var p := aqui + falta.normalized() * paso
	_mira_suelo -= paso
	if _mira_suelo <= 0.0:
		_mira_suelo = 0.18
		var s := suelo(p.x, p.y, _y_suelo)
		# un hueco o un obstáculo que no estaba previsto: ni se cae ni se encarama
		if absf(s - _y_suelo) < 0.6: _y_suelo = s
	y = lerpf(y, _y_suelo, 1.0 - exp(-dt * 9.0))
	global_position = Vector3(p.x, y - baja, p.y)

## Quien anda no pasa rozando al jugador ni a través de él: a menos de un brazo se aparta de lado, si hay sitio, y sigue.
## Devuelve true si este fotograma lo ha gastado en apartarse
func apartarse(dt: float, jugador: Vector3) -> bool:
	var j := Vector2(jugador.x - global_position.x, jugador.z - global_position.z)
	var l := j.length()
	if l > 1.0 or absf(jugador.y - global_position.y) > 1.6: return false
	var u := -j / l if l > 0.02 else Vector2(cos(rumbo), -sin(rumbo))
	if andando and l > 0.8:      # ya se aleja: que siga
		var m := Vector2(ruta[i_ruta][0] - global_position.x, ruta[i_ruta][1] - global_position.z)
		var k := m.normalized().dot(u)
		if k > 0.2: return false
		var t := m.normalized() - u * k      # lo rodea por el lado que le pilla de camino
		if t.length() < 0.15: t = u.orthogonal()
		u = (t.normalized() + u * 0.5).normalized()
	elif not andando and l > 0.7: return false
	for g: float in [0.0, 0.7, -0.7, 1.3, -1.3]:
		var v := u.rotated(g)
		var p := Vector2(global_position.x, global_position.z) + v * minf(vel, 1.1) * dt
		var pie := global_position + Vector3.UP * 0.7
		var q := PhysicsRayQueryParameters3D.create(pie, pie + Vector3(v.x, 0, v.y) * 0.5, 1)
		if not mundo.get_world_3d().direct_space_state.intersect_ray(q).is_empty(): continue
		var s := suelo(p.x + v.x * 0.3, p.y + v.y * 0.3, _y_suelo)
		if absf(s - _y_suelo) > 0.35: continue
		_y_suelo = suelo(p.x, p.y, _y_suelo)
		y = lerpf(y, _y_suelo, 1.0 - exp(-dt * 9.0))
		global_position = Vector3(p.x, y - baja, p.y)
		if not andando: seguir_ruta()      # estaba parado y se le han echado encima: sigue su camino
		elif clip != marcha: poner(marcha)
		_estorba = 0.0
		quiere_rumbo = atan2(v.x, v.y)
		return true
	return false

func atender(dt: float, jugador: Vector3) -> void:
	if mirada == null: return
	var d := Vector2(jugador.x - global_position.x, jugador.z - global_position.z)
	var a := wrapf(atan2(d.x, d.y) - rumbo, -PI, PI)
	var fuerza := 0.0
	if d.length() < 5.0 and absf(jugador.y - global_position.y) < 2.0 and absf(a) < 1.45 and not datos.get("quieto", false):
		fuerza = smoothstep(5.0, 3.2, d.length()) * (1.0 if clip in ATENTOS else 0.25)
	mirada.apuntar(dt, clampf(a, -0.95, 0.95) * fuerza)
