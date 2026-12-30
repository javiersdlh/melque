class_name Jugador
extends CharacterBody3D
## Personaje, cámara en tercera persona con colisión y vista en primera persona con zoom.

const ANDAR := 1.45
const TROTAR := 3.2
const ESCALON := 0.52      # el murete entre el brazo norte y la habitación NE mide 0,47-0,50 m
const RADIO_CAM := 0.18
const ACELERA := 7.0        # m/s2: un arranque de persona, no de máquina
const FRENA := 8.5
const TUERCE := 14.0        # de lado se cambia antes: en las curvas no se abre
const Animador := preload("res://guiones/animador.gd")

var camara := Camera3D.new()
var modelo: Node3D
var anim: AnimationPlayer
var animador: Animador             # mezcla, apoyo de los pies, giros, mirada y parpadeo; null si el modelo no tiene esqueleto
var pasos: Callable
var estorbos: Callable              # en las épocas pasadas, frena junto a la gente; sin poner no cambia nada
var guinada := 0.0
var cabeceo := -0.08
var primera := false
var zoom := 1.0
var dist := 2.9
var dist_real := 2.9
var controlable := false
var guion_mov := Vector3.ZERO      # lo usa el recorrido automático
var guion_corre := false
var usar_guion := false
var fase := 0.0
var ultimo_seguro := Vector3.ZERO
var altura_suave := 0.0
var _v_altura := 0.0
var velocidades := {"andar": 1.4, "trotar": 3.2}
var nombres := {}
var pisadas := {}
var mallas: Array = []
var _pos_anim := 0.0
var _freno := 0.0
var _encajado := 0.0         # segundos empujando sin avanzar
var _quieto := 0.0
var _trepa := -1.0          # paso alto en curso (0-1)
var trepa_dura := 0.55      # segundos; más cuanto más alto
var _borde := 0.0           # al bajar, metros hasta el canto; negativo si el paso alto es hacia arriba
var _entra := 0.0           # velocidad con la que se entra en el paso alto y con la que se sale
var _sale := 0.0
var _quiere := Vector3.ZERO
var _de := Vector3.ZERO
var _a := Vector3.ZERO
var _guinada_ant := 0.0
var _forma := SphereShape3D.new()
var _plantado := 0.0         # segundos empujando sin moverse del sitio; negativo mientras se queda quieto
var _planta := Vector2.ZERO
var _planta_dir := Vector3.ZERO
var _extremo := 0.0          # vaivén del cuerpo: último alto o bajo, hacia dónde va y cuántas vueltas lleva en el mismo sitio
var _sentido := 1.0
var _giros := 0
var _vaiven := 0.0           # segundos que aún se considera que sube y baja sin parar
var contacto: Decal
var _pos_ant := Vector3.ZERO       # posición en el paso de física anterior, para dibujar entre pasos
var _zoom_mando := false           # zoom puesto con el gatillo: al soltarlo vuelve a _zoom_previo
var _zoom_previo := 1.0
var _cerca := 0.0                  # gatillo en tercera persona: 0 distancia elegida, 1 la mínima
var _solo_sombra := false

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(52)
	floor_constant_speed = true      # sin esto la aceleración limitada no compensa lo que se pierde cuesta arriba
	wall_min_slide_angle = deg_to_rad(4)      # con los 15 de fábrica se quedaba clavado en el canto de las jambas
	var c := CollisionShape3D.new()
	var k := CapsuleShape3D.new()
	k.radius = 0.23
	k.height = 1.74
	c.shape = k
	c.position.y = 0.87
	add_child(c)
	_forma.radius = RADIO_CAM
	camara.top_level = true
	camara.near = 0.04
	camara.far = 14000.0
	add_child(camara)
	camara.make_current()
	altura_suave = global_position.y
	ultimo_seguro = global_position
	_pos_ant = global_position

func poner_modelo(m: Node3D, mapa: Dictionary, vel: Dictionary) -> void:
	modelo = m
	add_child(m)
	nombres = mapa
	velocidades.merge(vel, true)
	var l := m.find_children("*", "AnimationPlayer", true, false)
	if l: anim = l[0]
	mallas = m.find_children("*", "GeometryInstance3D", true, false)
	for g in mallas: g.layers = 2
	contacto = sombra_contacto()
	add_child(contacto)
	animador = Animador.new()
	animador.jugador = self
	add_child(animador)
	if not animador.montar(m, anim, nombres):
		animador.free()
		animador = null
		reproducir("reposo", 1.0)

## Oscurece el suelo bajo los pies: dentro no hay sol que dé sombra propia
func sombra_contacto() -> Decal:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.36), Color(0, 0, 0, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var d := Decal.new()
	d.texture_albedo = t
	d.size = Vector3(1.0, 0.7, 1.0)
	d.cull_mask = 1
	d.upper_fade = 0.4
	d.lower_fade = 0.4
	return d

func reproducir(n: String, vel: float) -> void:
	if anim == null: return
	var a: String = nombres.get(n, "")
	if a == "" or not anim.has_animation(a): return
	if anim.current_animation != a:
		anim.play(a, 0.22)
		_pos_anim = 0.0
	anim.speed_scale = vel

func _unhandled_input(e: InputEvent) -> void:
	if not controlable: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		girar(e.screen_relative * 0.00165)      # sin escalar por la ventana: igual en cualquier resolución; el valor da el tacto que había en 1440p
	elif e.is_action_pressed("vista"):
		primera = not primera
		zoom = 1.0
		_zoom_mando = false
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var s := 1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
		if primera:
			zoom = clampf(zoom * (1.0 + 0.18 * s), 1.0, 9.0)
			_zoom_mando = false
		else: dist = clampf(dist - 0.35 * s, 1.3, 7.0)

func girar(d: Vector2) -> void:
	var s: float = Ajustes.v.sensibilidad / zoom
	guinada -= d.x * s
	cabeceo = clampf(cabeceo - d.y * s * (-1.0 if Ajustes.v.invertir_y else 1.0), -1.35, 1.45)

## Palanca derecha y gatillo del mando
func mirar_con_mando(dt: float) -> void:
	var activo := controlable and not usar_guion
	if activo:
		var g := Input.get_vector("mirar_izq", "mirar_der", "mirar_arriba", "mirar_abajo")
		if g.length() > 0.05: girar(g * dt * 2.4)
	var t := Input.get_action_strength("acercar") if activo else 0.0
	_cerca = move_toward(_cerca, 0.0 if primera else t, dt * 3.0)
	if primera and t > 0.05:
		if not _zoom_mando: _zoom_previo = zoom
		_zoom_mando = true
		zoom = move_toward(zoom, maxf(_zoom_previo, lerpf(1.0, 7.0, t)), dt * 7.0)
	elif _zoom_mando:
		zoom = move_toward(zoom, _zoom_previo, dt * 14.0)
		_zoom_mando = zoom != _zoom_previo

func _physics_process(dt: float) -> void:
	_pos_ant = global_position
	mirar_con_mando(dt)
	var obj := pedido()
	if _trepa >= 0.0:
		_quiere = obj
		_trepa = minf(_trepa + dt / trepa_dura, 1.0)
		var plano := Vector3(_a.x - _de.x, 0, _a.z - _de.z)
		# avanza con la velocidad que traía y sale con la que va a seguir; al bajar, el cuerpo desciende sobre la pierna de arriba
		var k := trepa_dura / maxf(plano.length(), 0.1)
		var u := _trepa
		var va := ((u - 2.0) * u + 1.0) * u * minf(_entra * k, 2.6) + (3.0 - 2.0 * u) * u * u + (u - 1.0) * u * u * minf(_sale * k, 2.6)
		global_position = Vector3(_de.x, lerpf(_de.y, _a.y, smoothstep(0.0, 0.75 if _borde < 0.0 else 0.66, _trepa)), _de.z) + plano * va
		if animador == null: reproducir("andar", 0.7)
		if _trepa >= 1.0:
			_trepa = -1.0
			velocity = plano.normalized() * minf(_sale, 2.6 / k)
			if animador == null and pasos.is_valid(): pasos.call(global_position, ANDAR)
		return
	_freno = maxf(_freno - dt, 0.0)
	if _freno > 0.0: obj *= 0.45
	_quiere = obj
	# para volverse del todo se frena un poco, y se arranca y se para con una aceleración creíble
	if animador and not primera and obj.length() > 0.1:
		obj *= lerpf(1.0, 0.45, smoothstep(1.1, 2.6, absf(wrapf(atan2(obj.x, obj.z) - modelo.rotation.y, -PI, PI))))
	var h := Vector3(velocity.x, 0, velocity.z)
	var dv := (obj - h) * (1.0 - exp(-dt * 9.0))
	var u := h.normalized() if h.length() > 0.3 else obj.normalized()
	var larga := u * dv.dot(u)
	h += larga.limit_length((ACELERA if larga.dot(h) >= 0.0 else FRENA) * dt) + (dv - larga).limit_length(TUERCE * dt)
	var frenado := false      # lo para una persona, no una piedra
	if estorbos.is_valid():
		var libre_h := h
		h = estorbos.call(global_position, h, dt)
		frenado = h.dot(libre_h) < 0.7 * libre_h.length_squared()
	# encajado: con pasos de décimas de milímetro el motor no resbala por el canto; se empuja con más decisión
	var real := get_real_velocity()
	_encajado = _encajado + dt if obj.length() > 0.5 and Vector2(real.x, real.z).length() < 0.12 and not frenado else 0.0
	if _encajado > 0.35 and desencajar(obj.normalized()):
		_encajado = 0.3      # seis pasos normales antes de otro salto: sin move_and_slide la velocidad real no cambia y seguiría a saltos
		velocity = Vector3.ZERO
		return
	if estorbos.is_valid(): vigilar_vaiven(dt)
	if estorbos.is_valid() and plantarse(obj, dt):
		velocity = Vector3.ZERO
		_quiere = Vector3.ZERO
		_encajado = 0.0
		return
	velocity.x = h.x
	velocity.z = h.z
	velocity.y = -0.5 if is_on_floor() else velocity.y - 9.8 * dt
	# parado contra una piedra la velocidad es casi nula: cuenta hacia dónde se quiere ir
	subir_escalon((h if h.length() > 0.3 else obj) * dt)
	if _trepa < 0.0 and animador: bajar_escalon(h * dt)
	move_and_slide()
	if is_on_floor(): ultimo_seguro = global_position
	elif global_position.y < ultimo_seguro.y - 25.0:
		global_position = ultimo_seguro + Vector3.UP * 0.3
		_pos_ant = global_position
		velocity = Vector3.ZERO
		push_warning("CAIDA rescatada en %s" % ultimo_seguro)
	var v := Vector3(get_real_velocity().x, 0, get_real_velocity().z).length()
	if modelo == null or anim == null: pisar_por_distancia(v, dt)
	if modelo == null or animador: return
	var giro_v := wrapf(guinada - _guinada_ant, -PI, PI) / maxf(dt, 0.0001)
	_guinada_ant = guinada
	if primera: modelo.rotation.y = guinada + PI
	elif h.length() > 0.2:
		modelo.rotation.y = lerp_angle(modelo.rotation.y, atan2(h.x, h.z), 1.0 - exp(-dt * 10.0))
	if v < 0.2:
		_quieto += dt
		if primera and absf(giro_v) > 0.6: reproducir("girar_izq" if giro_v > 0 else "girar_der", clampf(absf(giro_v) / (PI * 0.5), 0.5, 1.8))
		else: reproducir("mirar" if fmod(_quieto, 24.0) > 16.0 else "reposo", 1.0)
	elif v < 2.2:
		_quieto = 0.0
		reproducir("andar", clampf(v / velocidades.andar, 0.5, 1.6))
	else:
		_quieto = 0.0
		reproducir("trotar", clampf(v / velocidades.trotar, 0.6, 1.4))
	if anim and v >= 0.2 and is_on_floor(): pisar_por_animacion(v)

## El sonido del paso cae cuando el pie toca el suelo en la animación
func pisar_por_animacion(v: float) -> void:
	var ahora := anim.current_animation_position
	for t in pisadas.get("andar" if v < 2.2 else "trotar", []):
		var cruza: bool = (_pos_anim < t and ahora >= t) if ahora >= _pos_anim else (t > _pos_anim or t <= ahora)
		if cruza and pasos.is_valid(): pasos.call(global_position, v)
	_pos_anim = ahora

func pisar_por_distancia(v: float, dt: float) -> void:
	if v < 0.25 or not is_on_floor(): return
	fase += v * dt / (0.72 if v < 2.2 else 1.05)
	if fase >= 1.0:
		fase = fmod(fase, 1.0)
		if pasos.is_valid(): pasos.call(global_position, v)

## Velocidad que pide quien juega, o el guion del recorrido
func pedido() -> Vector3:
	var mov := Vector3.ZERO
	var corre := false
	if usar_guion:
		mov = guion_mov
		corre = guion_corre
	elif controlable:
		var i := Input.get_vector("izquierda", "derecha", "adelante", "atras")
		mov = Vector3(i.x, 0, i.y).rotated(Vector3.UP, guinada)
		corre = Input.is_action_pressed("correr")
	return mov.limit_length(1.0) * (TROTAR if corre else ANDAR)

func subir_escalon(d: Vector3) -> void:
	if d.length() < 0.0005 or not is_on_floor(): return
	var dir := d.normalized() * maxf(d.length(), 0.06)
	# si lo que toca es una cuesta por la que se puede andar no hay nada que subir: move_and_slide ya la sigue
	var toca := KinematicCollision3D.new()
	if not test_move(global_transform, dir, toca): return
	var real := get_real_velocity()
	var parado := Vector2(real.x, real.z).length() < 0.35 * Vector2(velocity.x, velocity.z).length()
	if toca.get_normal().y > cos(floor_max_angle) and not parado: return
	var arriba := global_transform.translated(Vector3.UP * ESCALON)
	if test_move(global_transform, Vector3.UP * ESCALON) or test_move(arriba, dir): return
	var r := KinematicCollision3D.new()
	if test_move(arriba.translated(dir), Vector3.DOWN * ESCALON, r):
		var sube := ESCALON - r.get_travel().length()
		# en las épocas, solo a un sitio donde se tenga en pie: en un talud algo más empinado resbalaba y volvía a subir sin parar
		if sube > 0.015 and sube <= 0.2 and r.get_normal().y > (cos(floor_max_angle) if estorbos.is_valid() else 0.6):
			# sube y avanza a la vez, hasta el apoyo ya comprobado; si solo subiera, volvería a caer una y otra vez
			global_position = arriba.origin + dir + r.get_travel() + Vector3.UP * 0.005
			return
	# paso alto: se apoya más adelante y sube poco a poco
	var lejos := d.normalized() * 0.36
	if test_move(arriba, lejos): return
	var p := arriba.origin + lejos
	var s := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * (ESCALON + 0.1), 1))
	if s and s.normal.y > 0.7 and s.position.y - global_position.y > 0.05:
		# si ya roza un muro, test_move puede dar por libre un sitio al otro lado (arcosolio del brazo sur): se comprueba aparte
		var sitio := sitio_arriba(p, s.position)
		if is_nan(sitio): return
		_de = global_position
		_a = Vector3(p.x, sitio, p.z)
		_trepa = 0.0
		trepa_dura = 0.55 + clampf(_a.y - _de.y - 0.25, 0.0, 0.3) * 1.2
		_borde = -1.0
		_entra = 0.35
		_sale = 0.9 if _quiere.length() > 0.5 else 0.0
		velocity = Vector3.ZERO

## Altura a la que el cuerpo cabe de pie sobre ese apoyo; NAN si no cabe o si hay un muro entre medias
func sitio_arriba(p: Vector3, apoyo: Vector3) -> float:
	var esp := get_world_3d().direct_space_state
	for h: float in [0.3, 0.7, 1.1, 1.5]:
		var d := Vector3(global_position.x, apoyo.y + h, global_position.z)
		if esp.intersect_ray(PhysicsRayQueryParameters3D.create(d, Vector3(p.x, d.y, p.z), 1)): return NAN
	var forma := PhysicsShapeQueryParameters3D.new()
	forma.shape = (get_child(0) as CollisionShape3D).shape
	forma.collision_mask = 1
	forma.exclude = [get_rid()]
	for alza: float in [0.02, 0.05, 0.09, 0.13]:      # en cuesta el cuerpo se apoya de lado y queda algo más alto que el punto de debajo
		forma.transform = Transform3D(Basis.IDENTITY, apoyo + Vector3.UP * (0.87 + alza))
		if esp.intersect_shape(forma, 1).is_empty(): return apoyo.y + alza
	return NAN

## Contra un talud y una estaca a la vez el cuerpo sube y resbala un par de centímetros sin avanzar. Quien empuja así más de
## medio segundo se queda quieto hasta que empuje hacia otro lado; cada segundo y medio lo vuelve a intentar
func plantarse(obj: Vector3, dt: float) -> bool:
	var aqui := Vector2(global_position.x, global_position.z)
	var dir := obj.normalized()
	if _plantado < 0.0:
		_plantado = minf(_plantado + dt, 0.0)
		if _plantado < 0.0 and obj.length() > 0.5 and dir.dot(_planta_dir) > 0.9: return true
		_plantado = 0.0
		_giros = 0
		_planta = aqui
		return false
	# junto a una persona no: a ella se la acaba apartando
	if obj.length() < 0.5 or aqui.distance_to(_planta) > 0.2 or not estorbos.call(global_position, obj, 0.0).is_equal_approx(obj):
		_plantado = 0.0
		_giros = 0
		_planta = aqui
		return false
	_plantado += dt
	if (_plantado < 0.55 and _giros < 3) or not is_on_floor(): return false      # tres vueltas arriba y abajo ya son un temblor
	_plantado = -1.5
	_planta_dir = dir
	return true

## Cuenta las veces que el cuerpo cambia de subir a bajar, en más de un centímetro
func vigilar_vaiven(dt: float) -> void:
	_vaiven = maxf(_vaiven - dt, 0.0)
	var alto := global_position.y
	if (alto - _extremo) * _sentido >= 0.0: _extremo = alto
	elif absf(alto - _extremo) > 0.01:
		_sentido = -_sentido
		_extremo = alto
		_giros += 1
		_vaiven = minf(_vaiven + 0.5, 1.5)

## Entre una piedra y una esquina el motor puede dejarlo clavado: busca un paso corto, como mucho a 60 grados de donde
## se quiere ir, cuyo recorrido entero (arriba, adelante y abajo) esté libre
func desencajar(dir: Vector3) -> bool:
	for alto: float in [0.03, 0.08]:
		var arriba := global_transform.translated(Vector3.UP * alto)
		if test_move(global_transform, Vector3.UP * alto): return false
		for g: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
			var d := dir.rotated(Vector3.UP, g) * 0.03
			if test_move(arriba, d): continue
			var r := KinematicCollision3D.new()
			if not test_move(arriba.translated(d), Vector3.DOWN * (alto + 0.08), r): continue
			if r.get_normal().y < 0.6: continue
			var fin := arriba.origin + d + r.get_travel() + Vector3.UP * 0.003
			if Vector2(fin.x - global_position.x, fin.z - global_position.z).dot(Vector2(dir.x, dir.z)) < 0.01: continue
			global_position = fin
			return true
	return false

## Bajada de más de un peldaño: en vez de caer a plomo, un pie busca el suelo de abajo mientras se dobla la otra rodilla
func bajar_escalon(d: Vector3) -> void:
	if d.length() < 0.002 or not is_on_floor(): return
	var dir := d.normalized()
	if hondo(dir * 0.13) < 0.25: return
	for l: float in [0.13, 0.22, 0.32, 0.42]:
		var h := hondo(dir * l)
		if h < 0.22 or h > 0.62: return      # una grieta, o demasiado alto para bajarlo de un paso
	var a := 0.0
	var b := 0.13
	for i in 5:
		var m := (a + b) * 0.5
		if hondo(dir * m) < 0.2: a = m
		else: b = m
	var esp := get_world_3d().direct_space_state
	var forma := PhysicsShapeQueryParameters3D.new()
	forma.shape = (get_child(0) as CollisionShape3D).shape
	forma.collision_mask = 1
	forma.exclude = [get_rid()]
	for l: float in [0.38, 0.45, 0.52]:
		var h := hondo(dir * l)
		if h < 0.22 or h > 0.62: return
		var fin := global_position + dir * l + Vector3.DOWN * h
		forma.transform = Transform3D(Basis.IDENTITY, fin + Vector3.UP * 0.92)
		if not esp.intersect_shape(forma, 1).is_empty(): continue
		# y el camino, primero por arriba y luego hacia abajo, tiene que estar libre
		var arriba := global_transform.translated(Vector3.UP * 0.06)
		if test_move(arriba, dir * l) or test_move(arriba.translated(dir * l), Vector3.DOWN * h): return
		_de = global_position
		_a = fin + Vector3.UP * 0.02
		_borde = b
		_trepa = 0.0
		trepa_dura = 0.62 + (h - 0.25) * 0.9
		_entra = velocity.dot(dir)
		_sale = minf(1.1, _quiere.length())
		velocity = Vector3.ZERO
		return

## Cuánto baja el suelo a esa distancia; 9 si no se encuentra
func hondo(d: Vector3) -> float:
	var p := global_position + d
	var s := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.35, p + Vector3.DOWN * 0.75, 1))
	return global_position.y - s.position.y if s and s.normal.y > 0.6 else 9.0

func _process(dt: float) -> void:
	# la altura sigue al cuerpo con aceleración limitada: un escalón no da un tirón a la cámara ni a la pelvis
	var om := 13.0 if is_on_floor() and _trepa < 0.0 else 30.0
	# por el borde de un talud el cuerpo sube y resbala unos centímetros varias veces por segundo: la cámara no lo copia
	if estorbos.is_valid(): om = lerpf(om, 5.0, smoothstep(0.4, 0.9, _vaiven))
	var e := altura_suave - global_position.y
	if absf(e) > 0.8: e = 0.0
	if e == 0.0: _v_altura = 0.0
	var k := exp(-om * dt)
	var t := (_v_altura + om * e) * dt
	altura_suave = global_position.y + (e + t) * k
	_v_altura = (_v_altura - om * t) * k
	# la física va a 120 pasos por segundo y la pantalla a otro ritmo: se dibuja entre los dos últimos pasos
	var base := _pos_ant.lerp(global_position, Engine.get_physics_interpolation_fraction())
	base.y = altura_suave
	var giro := Basis.from_euler(Vector3(cabeceo, guinada, 0))
	if primera:
		camara.global_transform = Transform3D(giro, base + Vector3.UP * 1.62)
		dist_real = 0.0
	else:
		var pivote := base + Vector3.UP * 1.5
		# al mirar hacia arriba la cámara se aparta más, para que el personaje no tape la vista
		var hombro := 0.32 + 0.75 * smoothstep(0.15, 0.9, cabeceo)
		var lado := libre(pivote, giro.x * hombro)
		var ojo := pivote + giro.x * hombro * lado
		var lejos := lerpf(dist, 1.3, _cerca) * (1.0 - 0.55 * smoothstep(0.15, 0.9, cabeceo))
		var f := libre(ojo, giro.z * lejos)
		var d := maxf(lejos * f, 0.0)
		dist_real = d if d < dist_real else lerpf(dist_real, d, 1.0 - exp(-dt * 6.0))
		# pegado a un tronco o a una roca el barrido puede empezar ya tocando: se renuncia al hombro y, si no basta, a la distancia
		if ocupado(ojo + giro.z * dist_real):
			ojo = pivote
			dist_real = minf(dist_real, maxf(lejos * libre(ojo, giro.z * lejos), 0.0))
			if ocupado(ojo + giro.z * dist_real): dist_real = 0.0
		camara.global_transform = Transform3D(giro, ojo + giro.z * dist_real)
	camara.fov = lerpf(camara.fov, campo_visual(), 1.0 - exp(-dt * 14.0))
	if modelo:
		modelo.position = base - global_position
		if animador: animador.actualizar(dt, modelo, base, _quiere)
		contacto.position = modelo.position
		# de cerca o en primera persona solo queda su sombra
		var solo_sombra := primera or dist_real < 0.55
		if solo_sombra == _solo_sombra: return
		_solo_sombra = solo_sombra
		for g in mallas: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if solo_sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func campo_visual() -> float:
	var campo: float = Ajustes.v.campo
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(campo) * 0.5) / zoom)) if primera else campo

## Fracción del desplazamiento que la esfera de la cámara recorre sin tocar los muros
func libre(desde: Vector3, d: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _forma
	q.transform = Transform3D(Basis.IDENTITY, desde)
	q.motion = d
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var esp := get_world_3d().direct_space_state
	var r := esp.cast_motion(q)
	var f: float = r[0] if r.size() else 1.0
	# el barrido se salta entero el cuerpo que la esfera ya roza al empezar, y toda la obra es un solo cuerpo: rozando una pared
	# atravesaba el techo. Si el centro ha cruzado algo, se repite con una esfera menor, que ya no roce
	for e: float in [0.8, 0.5]:
		if esp.intersect_ray(PhysicsRayQueryParameters3D.create(desde, desde + d * f, 1, [get_rid()])).is_empty(): return f
		q.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * e), desde)
		r = esp.cast_motion(q)
		f = r[0] if r.size() else 1.0
	var s := esp.intersect_ray(PhysicsRayQueryParameters3D.create(desde, desde + d * f, 1, [get_rid()]))
	return maxf(desde.distance_to(s.position) - RADIO_CAM, 0.0) / d.length() if s else f

## La esfera de la cámara, algo encogida, toca algo en ese sitio
func ocupado(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _forma
	q.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.8), p)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func colocar(p: Vector3, g: float, c := -0.08) -> void:
	global_position = p
	_pos_ant = p
	ultimo_seguro = p
	_trepa = -1.0      # un paso alto a medias lo devolvería al sitio anterior
	_plantado = 0.0
	_giros = 0
	_vaiven = 0.0
	_extremo = p.y
	_encajado = 0.0
	velocity = Vector3.ZERO
	guinada = g
	cabeceo = c
	altura_suave = p.y
	_v_altura = 0.0
	dist_real = 0.6
	zoom = 1.0
	_zoom_mando = false
	_quiere = Vector3.ZERO
	if modelo: modelo.rotation.y = g + PI
	if animador: animador.reiniciar()