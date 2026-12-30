class_name ProtagonistaEpoca
extends Node
## Quién eres en cada época: cambia el modelo del jugador y su luz de mano. «hoy» conserva al visitante y su linterna, intactos.
## principal.gd lo crea y, al llegar a una época (con el telón bajado), llama a poner(id).
## La tecla y el estado siguen siendo los de mundo.linterna: encendida = visible. En el pasado su foco no alumbra y lo hace esta luz.

const RAIZ := "res://protagonista/"
const LUCES := {
	"a770": {"nombre": "candil", "energia": 1.0, "alcance": 11.0, "llama": 0.026, "hombro_atras": true},
	"b820": {"nombre": "candil", "energia": 1.0, "alcance": 11.0, "llama": 0.026, "hombro_atras": true},
	"c950": {"nombre": "candil", "energia": 1.05, "alcance": 11.0, "llama": 0.026, "hombro_atras": true},
	"d1200": {"nombre": "candil", "energia": 1.05, "alcance": 11.0, "llama": 0.028},
	"e1911": {"nombre": "farol", "energia": 1.25, "alcance": 12.0, "llama": 0.030, "colgante": true}}
const COLOR := Color(1.0, 0.68, 0.38)
const LUNA := Color(0.74, 0.86, 1.0)
const REBOTE_LLAMA := 0.22
const REBOTE_LUNA := 0.02
const HOY_LUNA := 0.06                # lo mismo para el visitante de hoy
const HOY_LINTERNA := 0.06
const HOY_BOVEDA := 0.27              # dentro, lo que devuelven las bóvedas alumbradas por los focos del suelo
const NOCHE := 2                      # puesto en principal.gd, HORAS
const CAPA_YO := 2

var mundo
var actual := "hoy"
var tela                              # tela_viva.gd
var brazo                             # brazo_luz.gd
var luz := OmniLight3D.new()          # alumbra lo de alrededor
var propia := OmniLight3D.new()       # y esta, floja, a quien la lleva
var rebote := OmniLight3D.new()       # de noche, lo que devuelven paredes y suelo (o la luna): sin ella, de espaldas es una silueta
var boveda := OmniLight3D.new()       # solo para el visitante, dentro de la iglesia: sin ella la luz le llegaba igual de todas partes y salía plano
var candil: Node3D
var tiempo_carga := 0
var _llama: MeshInstance3D
var _punto: Node3D
var _visitante := {}
var _energia := 1.0
var _foco := {}
var _manos: Array[GeometryInstance3D] = []
var _t := 0.0
var _azar := 0.0
var _azar_meta := 0.0
var _brazo_hoy                       # en tercera persona el visitante levanta la mano con su linterna
var _tubo: Node3D
var _al_sol := true
var _mira_sol := 0

static func hay(id: String) -> bool:
	return LUCES.has(id) and ResourceLoader.exists(RAIZ + id + ".glb")

func _ready() -> void:
	name = "ProtagonistaEpoca"
	process_priority = 5                # después del jugador
	for l: OmniLight3D in [luz, propia, rebote, boveda]:
		l.light_color = COLOR
		l.visible = false
		mundo.add_child.call_deferred(l)
	luz.shadow_enabled = true
	luz.omni_attenuation = 1.0
	luz.light_size = 0.0      # con sombra, un tamaño mayor que cero cuesta de 0,2 a 0,5 ms: borde suave fijo
	luz.light_specular = 0.35
	luz.shadow_bias = 0.04
	luz.shadow_normal_bias = 2.0      # con el de fábrica, los pilares del pórtico salían a rayas finas
	luz.light_cull_mask = 0xFFFFF & ~CAPA_YO
	luz.shadow_caster_mask = 0xFFFFF & ~CAPA_YO & ~(1 << 5)      # quien la lleva no se tapa la luz a sí mismo; ni la tapan las paredes sencillas de las llamas (epocas.gd, CAPA_PAREDES)
	propia.omni_range = 1.6
	propia.omni_attenuation = 0.6
	propia.light_cull_mask = CAPA_YO
	propia.light_specular = 0.2
	rebote.omni_range = 4.0
	rebote.omni_attenuation = 0.5
	rebote.light_cull_mask = CAPA_YO
	rebote.light_specular = 0.0
	rebote.light_size = 0.5
	boveda.light_color = Color(1.0, 0.86, 0.69).linear_to_srgb()      # el color medido en los muros
	boveda.omni_range = 6.0
	boveda.omni_attenuation = 0.4
	boveda.light_cull_mask = CAPA_YO
	boveda.light_specular = 0.15
	boveda.light_size = 0.5
	boveda.light_volumetric_fog_energy = 0.0      # la niebla no mira la capa: encendía el polvo de la sala y aclaraba los muros

## Si se cierra el juego en el pasado, el visitante guardado no cuelga de nadie: hay que soltarlo aquí
func _notification(q: int) -> void:
	if q == NOTIFICATION_PREDELETE:
		for k in ["modelo", "animador", "contacto"]:
			if _visitante.has(k) and is_instance_valid(_visitante[k]): _visitante[k].free()

## Cómo se llama la luz de mano, para los textos
func nombre_luz() -> String:
	return "linterna" if actual == "hoy" else String(LUCES[actual].nombre)

func poner(id: String) -> void:
	if id != "hoy" and not hay(id):
		push_warning("protagonista: falta el de %s; se queda el visitante" % id)
		id = "hoy"
	if id == actual: return
	var t0 := Time.get_ticks_msec()
	var j: Jugador = mundo.jugador
	mundo.linterna.visible = false
	var rumbo: float = j.modelo.rotation.y
	if actual == "hoy":
		# el visitante se guarda tal cual: al volver es el mismo
		_visitante = {"modelo": j.modelo, "animador": j.animador, "contacto": j.contacto, "anim": j.anim, "mallas": j.mallas}
		for n: Node in [j.modelo, j.animador, j.contacto]: if n: j.remove_child(n)
		_foco = {"light_energy": mundo.linterna.light_energy, "shadow_enabled": mundo.linterna.shadow_enabled, "light_cull_mask": mundo.linterna.light_cull_mask}
	else: _soltar(j)
	actual = id
	j._solo_sombra = false
	if id == "hoy":
		for k in ["modelo", "animador", "contacto"]:
			j.set(k, _visitante[k])
			if _visitante[k]: j.add_child(_visitante[k])
		j.anim = _visitante.anim
		j.mallas = _visitante.mallas
		for g in j.mallas: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for k in _foco: mundo.linterna.set(k, _foco[k])
		_visitante = {}
	else:
		mundo.linterna.light_energy = 0.0
		mundo.linterna.shadow_enabled = false
		mundo.linterna.light_cull_mask = 0
		_vestir(j, id)
	j.modelo.rotation.y = rumbo
	if j.animador: j.animador.reiniciar()
	tiempo_carga = Time.get_ticks_msec() - t0

func _soltar(j: Jugador) -> void:
	for n: Node in [j.modelo, j.animador, j.contacto, candil]:
		if n == null: continue
		if n.get_parent(): n.get_parent().remove_child(n)
		n.queue_free()
	j.modelo = null
	j.animador = null
	tela = null
	brazo = null
	candil = null
	_punto = null
	_llama = null
	_manos.clear()
	luz.visible = false
	propia.visible = false
	rebote.visible = false

func _vestir(j: Jugador, id: String) -> void:
	var m: Node3D = load(RAIZ + id + ".glb").instantiate()
	for l: AnimationPlayer in m.find_children("*", "AnimationPlayer", true, false):
		for n in l.get_animation_list(): l.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	j.poner_modelo(m, j.nombres, {})      # mismos nombres de clip y mismas velocidades que el visitante
	if j.animador == null: return
	var sk: Skeleton3D = j.animador.esqueleto
	var f: Dictionary = LUCES[id]
	brazo = load(RAIZ + "brazo_luz.gd").new()
	brazo.name = "BrazoLuz"
	brazo.jugador = j
	brazo.colgante = f.get("colgante", false)
	brazo.hombro_atras = f.get("hombro_atras", false)
	brazo.preparar(sk)
	sk.add_child(brazo)
	var tope = load(RAIZ + "tope_piernas.gd").new()
	tope.name = "TopePiernas"
	tope.preparar(sk)
	sk.add_child(tope)
	var d = JSON.parse_string(FileAccess.get_file_as_string(RAIZ + id + ".json"))
	if d is Dictionary and not d.telas.is_empty():
		tela = load(RAIZ + "tela_viva.gd").new()
		tela.name = "TelaViva"
		if tela.preparar(sk, d): sk.add_child(tela)
	# la mano y la manga derechas se ven también en primera persona
	for g: GeometryInstance3D in j.mallas.duplicate():
		if String(g.name).begins_with("brazo_"):
			_manos.append(g)
			j.mallas.erase(g)
	candil = load(RAIZ + "luz_%s.glb" % id).instantiate()
	candil.name = "LuzDeMano"
	mundo.add_child(candil)
	for g: GeometryInstance3D in candil.find_children("*", "GeometryInstance3D", true, false):
		g.layers = CAPA_YO
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	candil.visible = false
	brazo.luz = candil
	_punto = candil.find_child("llama", true, false)
	_llama = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(f.llama * 0.62, f.llama)
	q.center_offset.y = f.llama * 0.42
	_llama.mesh = q
	var s := ShaderMaterial.new()
	s.shader = load(RAIZ + "llama_mano.gdshader")
	_llama.material_override = s
	_llama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_llama.extra_cull_margin = 0.2
	_punto.add_child(_llama)
	_energia = f.energia
	luz.omni_range = f.alcance

func _sombra_de(g: GeometryInstance3D, solo: bool) -> void:
	var s := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # escondida y con sombra, también obligaría
	if _al_sol: s = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if solo else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if g.cast_shadow != s: g.cast_shadow = s
	if g.visible != (_al_sol or not solo): g.visible = not g.visible

## Luz floja y sin sombra, del lado de quien mira, solo para el personaje y solo de noche. No alumbra nada más.
func _rebote(j: Jugador, on: float) -> void:
	rebote.visible = mundo.hora_puesta == NOCHE and not j.primera
	if not rebote.visible: return
	var c: Vector3 = j.modelo.global_position
	var d: Vector3 = j.camara.global_position - c
	d.y = 0.0
	d = d.normalized() if d.length() > 0.2 else -j.modelo.global_basis.z
	rebote.global_position = c + d * 1.7 + d.cross(Vector3.UP) * 0.8 + Vector3.UP * 1.9
	rebote.light_color = LUNA.lerp(COLOR, on)
	rebote.light_energy = lerpf(REBOTE_LUNA, REBOTE_LLAMA, on)

var _tope := 1.0

## Con el farol de 1911 a un paso de alguien, la cara y la camisa salían quemadas: se modera según se acerca
func _junto_a_gente(dt: float) -> float:
	if actual != "e1911": return 1.0
	var d := 9.0
	for g in mundo.epocas.gente:
		if g.activo and g.visible: d = minf(d, Vector2(g.global_position.x - luz.global_position.x, g.global_position.z - luz.global_position.z).length())
	_tope = lerpf(_tope, lerpf(0.16, 1.0, smoothstep(0.4, 3.0, d)), 1.0 - exp(-dt * 4.0))
	return _tope

## La linterna del visitante, de unos 14 cm: tubo, cabeza y cristal encendido
func _hacer_linterna(sk: Skeleton3D) -> void:
	_tubo = Node3D.new()
	_tubo.name = "Linterna"
	_tubo.visible = false
	mundo.add_child(_tubo)
	var eje := Node3D.new()
	_tubo.add_child(eje)
	var negro := StandardMaterial3D.new()
	negro.albedo_color = Color(0.035, 0.035, 0.04)
	negro.metallic = 0.6
	negro.roughness = 0.45
	var cristal := StandardMaterial3D.new()
	cristal.albedo_color = mundo.linterna.light_color
	cristal.emission_enabled = true
	cristal.emission = mundo.linterna.light_color
	cristal.emission_energy_multiplier = 2.5
	for q: Array in [[0.0125, 0.0125, 0.105, -0.01, negro], [0.019, 0.0135, 0.035, 0.06, negro], [0.0165, 0.0165, 0.002, 0.0776, cristal]]:
		var c := CylinderMesh.new()
		c.top_radius = q[0]
		c.bottom_radius = q[1]
		c.height = q[2]
		c.radial_segments = 20
		c.rings = 1
		c.material = q[4]
		var g := MeshInstance3D.new()
		g.mesh = c
		g.rotation.x = PI * 0.5      # el eje del cilindro, hacia delante
		g.position.z = q[3]
		g.layers = CAPA_YO
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eje.add_child(g)
	# lo que devuelve el haz a la mano que la lleva: sin esto solo le daba la luz de la sala, sin relieve
	var brillo := OmniLight3D.new()
	brillo.light_color = Color(0.93, 0.96, 1.0)
	brillo.light_energy = 0.22
	brillo.light_specular = 0.3
	brillo.omni_range = 0.6
	brillo.light_cull_mask = CAPA_YO
	brillo.position = Vector3(0.10, 0.16, 0.16)
	eje.add_child(brillo)
	var b = load(RAIZ + "brazo_luz.gd").new()
	b.name = "BrazoLinterna"
	b.jugador = mundo.jugador
	b.linterna = true
	b.luz = _tubo
	b.colocada = func() -> void: if mundo.linterna.visible and not mundo.jugador.primera and actual == "hoy": mundo.orientar_linterna()
	if not b.preparar(sk):
		b.free()
		return
	sk.add_child(b)
	_brazo_hoy = b

## De dónde sale el haz: del cristal, si el visitante ya tiene la linterna en la mano; si no, de ese otro sitio
func cristal_linterna(si_no: Vector3) -> Vector3:
	return _tubo.get_child(0).global_transform * Vector3(0, 0, 0.078) if _brazo_hoy and _brazo_hoy.peso > 0.35 and _tubo.visible else si_no

func _hoy() -> void:
	var j: Jugador = mundo.jugador
	var on: bool = mundo.linterna.visible
	if _tubo == null and on and not j.primera and j.animador: _hacer_linterna(j.animador.esqueleto)
	if _brazo_hoy:
		_brazo_hoy.quiere = on and not j.primera
		var eje: Node3D = _tubo.get_child(0)
		eje.visible = on and not j._solo_sombra
		# el tubo apunta a donde va el haz
		eje.rotation = Vector3(-mundo.cabeceo_linterna(), mundo.desvio_linterna(), 0.0)
	# de noche y fuera, la luna y lo que devuelve lo alumbrado; dentro ya están los focos
	_rebote(j, 0.0)
	rebote.light_color = mundo.linterna.light_color if on else LUNA
	rebote.light_energy = (HOY_LINTERNA if on else HOY_LUNA) * (1.0 - mundo.dentro)
	boveda.visible = mundo.dentro > 0.01 and not j.primera
	if boveda.visible:
		boveda.light_energy = HOY_BOVEDA * mundo.dentro
		var a: Vector3 = j.camara.global_basis.z
		a.y = 0.0
		a = a.normalized()
		boveda.global_position = j.modelo.global_position + a * 1.1 + Vector3.UP.cross(a) * 1.3 + Vector3.UP * 3.1

func _process(dt: float) -> void:
	if mundo.linterna.visible: mundo.orientar_linterna()
	if actual == "hoy": _hoy()
	else:
		boveda.visible = false
		if _tubo: _tubo.visible = false
	if actual == "hoy" or brazo == null: return
	var j: Jugador = mundo.jugador
	brazo.quiere = mundo.linterna.visible
	var solo_sombra: bool = j._solo_sombra and not (j.primera and brazo.peso > 0.05)
	# a cubierto, su sombra caería donde ya la hay, y moverse dándola obliga a rehacer las de todas las llamas de alrededor
	_mira_sol -= 1
	if _mira_sol <= 0:
		_mira_sol = 4
		_al_sol = mundo.epocas.al_sol(j.modelo.global_position)
	for g: GeometryInstance3D in j.mallas: _sombra_de(g, j._solo_sombra)
	for g in _manos: _sombra_de(g, solo_sombra)
	# con la cámara pegada al cuerpo, en tercera persona, él deja de dibujarse: el candil no puede quedarse solo en el aire
	for g in candil.find_children("*", "GeometryInstance3D", true, false): g.visible = not solo_sombra
	var on: float = smoothstep(0.4, 1.0, brazo.peso)
	luz.visible = on > 0.01
	propia.visible = luz.visible
	_rebote(j, on)
	if tela: tela.lento = j._solo_sombra
	if not luz.visible: return
	# parpadeo leve: una deriva lenta y un temblor pequeño, nunca un destello
	_t += dt
	if _t > 0.12:
		_t = 0.0
		_azar_meta = randf_range(-1.0, 1.0)
	_azar = lerpf(_azar, _azar_meta, 1.0 - exp(-dt / 0.11))
	var s := Time.get_ticks_msec() * 0.001
	var k := 1.0 + 0.05 * _azar + 0.025 * sin(s * 7.3) + 0.015 * sin(s * 13.1 + 1.0)
	luz.light_energy = _energia * on * k * _junto_a_gente(dt)
	propia.light_energy = 0.42 * on * k
	var p: Vector3 = _punto.global_position
	var fr: Vector3 = j.modelo.global_basis.z
	luz.global_position = p + Vector3.UP * 0.02
	if j.primera and not brazo.colgante: luz.global_position += (j.camara.global_position - luz.global_position) * 0.45 * clampf(brazo._recoge * 1.5, 0.0, 1.0)      # pegado a la piedra, la luz sale algo más atrás: rozándola, cada bulto daba una mancha negra
	propia.global_position = p + Vector3.UP * 0.16 - fr * 0.10
	if j.primera:      # de frente a la manga que se ve: al sesgo, el relieve de la tela salía a dientes
		propia.global_position = j.camara.global_position + j.camara.global_basis * Vector3(0.05, 0.22, 0.05)
	var mat: ShaderMaterial = _llama.material_override
	mat.set_shader_parameter("fuerza", k)
	var v: Vector3 = j.animador.v
	mat.set_shader_parameter("inclina", Vector2(-v.x, -v.z) * (0.0035 if not brazo.colgante else 0.0006))
