extends Node
## Movimiento del personaje: mezcla reposo, andar y trotar con las fases de los pies casadas, gira el cuerpo,
## lo inclina al arrancar, frenar y girar, dirige la mirada a lo que hay cerca y hace parpadear.
## Lo crea y lo llama jugador.gd. Los pies los coloca apoyo_pies.gd; TwoBoneIK3D resuelve las piernas y
## remate_pose.gd orienta pies, tronco, cuello y cabeza.

const Apoyo := preload("res://guiones/apoyo_pies.gd")
const Remate := preload("res://guiones/remate_pose.gd")
const SueloFino := preload("res://guiones/suelo_fino.gd")

# La fase de la marcha vale 0 cuando el talón izquierdo toca el suelo y 0,5 cuando lo toca el derecho.
# fase: en qué punto de la animación ocurre eso · suelta: fase en que la puntera se levanta · zancada: metros por ciclo
# talon: dónde cae el talón respecto al cuerpo (hacia fuera, adelante) · rumbo: apertura del pie en grados
const MARCHA := {
	"andar": {"fase": 0.565, "suelta": 0.575, "zancada": 1.472, "talon": Vector2(0.084, 0.303), "rumbo": -7.9},
	"trotar": {"fase": 0.965, "suelta": 0.30, "zancada": 2.156, "talon": Vector2(0.069, 0.190), "rumbo": -2.8},
}
const REPOSO := [Vector3(0.119, -0.040, 8.0), Vector3(-0.1065, 0.0155, -11.0)]      # talón (x, z) y apertura, izquierdo y derecho
const CERCA := 4.5               # metros hasta un punto de interés para que se fije en él

var jugador
var esqueleto: Skeleton3D
var arbol := AnimationTree.new()
var apoyo
var remate
var piernas := TwoBoneIK3D.new()
var duracion := {}
var gestos: Array = []           # [malla, índice de la forma de parpadeo]

# marcha
var fase := 0.0
var marcha := 0.0                # 0 quieto, 1 marcha completa
var trote := 0.0
var ritmo := 0.0                 # ciclos por segundo
var marchando := false
var sale := -1                   # pie que ya estaba en el aire al echar a andar: empieza otra vez su recorrido
var _v_marcha := 0.0
var _parado := 0.0
var v := Vector3.ZERO            # velocidad con la que se ve avanzar al cuerpo
var rapidez := 0.0
var gira := 0.0                  # velocidad de giro del cuerpo, rad/s
var _roza := 0.0
var aire := 0.0
var trepa := -1.0
var trepa_pie := 0
var trepa_a := Vector3.ZERO
var trepa_baja := false          # el paso alto es hacia abajo
var trepa_antes := false         # el pie que iba por el aire se posa primero, y sale el otro
var _trepa_fase := 0.0
var apoya: Array[bool] = [true, true]
var avance := PackedFloat32Array([0.0, 0.0])       # recorrido del pie en el aire, 0-1
var apoyado := PackedFloat32Array([0.0, 0.0])      # recorrido del apoyo, 0-1
# inclinación
var cabeceo := 0.0
var alabeo := 0.0
var torsion := 0.0
var _v_cab := 0.0
var _v_ala := 0.0
var _acel := Vector3.ZERO
var _v_ant := Vector3.ZERO
var _base_ant := Vector3(INF, 0, 0)
var _tiempo_aire := 0.0
# mirada
var mirada := Vector2.ZERO        # giro y elevación de la cabeza respecto al cuerpo
var _v_mirada := Vector2.ZERO
var _puntos: Array = []
var _punto := -1
var _revisar := 0.0
var _atento := 0.0
var _aburrido := 0.0
# mirar alrededor
var _quieto := 0.0
var _alrededor := 0.0
# parpadeo
var _parpado := -1.0
var _doble := false
var _falta := 2.0
var _azar := RandomNumberGenerator.new()

func montar(modelo: Node3D, anim: AnimationPlayer, nombres: Dictionary) -> bool:
	var l := modelo.find_children("*", "Skeleton3D", true, false)
	if l.is_empty() or anim == null: return false
	esqueleto = l[0]
	for n in ["reposo", "andar", "trotar"]:
		var a: String = nombres.get(n, "")
		if a == "" or not anim.has_animation(a): return false
		duracion[n] = anim.get_animation(a).length
	var mapa = SueloFino.new()
	if not mapa.cargar(): mapa = null
	apoyo = Apoyo.new()
	apoyo.name = "ApoyoPies"
	if not apoyo.preparar(esqueleto, mapa):
		apoyo.free()
		return false
	apoyo.an = self
	remate = Remate.new()
	remate.name = "RematePose"
	remate.preparar(esqueleto, self, apoyo)
	_montar_arbol(modelo, anim, nombres)
	esqueleto.add_child(apoyo)
	piernas.name = "Piernas"
	esqueleto.add_child(piernas)
	piernas.mutable_bone_axes = false
	piernas.setting_count = 2
	for p in apoyo.pies:
		piernas.set_root_bone(p.i, p.h_muslo)
		piernas.set_middle_bone(p.i, p.h_pierna)
		piernas.set_end_bone(p.i, p.h_pie)
		piernas.set_pole_direction(p.i, SkeletonModifier3D.SECONDARY_DIRECTION_NONE)
		piernas.set_target_node(p.i, piernas.get_path_to(p.destino))
		piernas.set_pole_node(p.i, piernas.get_path_to(p.polo))
	esqueleto.add_child(remate)
	for m in modelo.find_children("*", "MeshInstance3D", true, false):
		var i: int = m.find_blend_shape_by_name("parpadeo")
		if i >= 0: gestos.append([m, i])
	if FileAccess.file_exists("res://datos/puntos.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://datos/puntos.json"))
		if d is Array:
			for p in d:
				if p is Dictionary and p.has("pos") and p.has("mira"):
					_puntos.append([Vector3(p.pos[0], p.pos[1], p.pos[2]), Vector3(p.mira[0], p.mira[1], p.mira[2])])
	_azar.randomize()
	return true

func _montar_arbol(modelo: Node3D, anim: AnimationPlayer, nombres: Dictionary) -> void:
	var t := AnimationNodeBlendTree.new()
	for n in ["reposo", "mirar", "andar", "trotar"]:
		var a := AnimationNodeAnimation.new()
		a.animation = nombres.get(n, nombres.reposo)
		t.add_node(n, a)
	for n in ["andar", "trotar"]:
		t.add_node("fase_" + n, AnimationNodeTimeSeek.new())
		t.connect_node("fase_" + n, 0, n)
	t.add_node("fase_mirar", AnimationNodeTimeSeek.new())
	t.connect_node("fase_mirar", 0, "mirar")
	for m in [["alrededor", "reposo", "fase_mirar"], ["trote", "fase_andar", "fase_trotar"], ["marcha", "alrededor", "trote"]]:
		t.add_node(m[0], AnimationNodeBlend2.new())
		t.connect_node(m[0], 0, m[1])
		t.connect_node(m[0], 1, m[2])
	t.connect_node("output", 0, "marcha")
	arbol.name = "Mezcla"
	arbol.tree_root = t
	arbol.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	modelo.add_child(arbol)
	arbol.anim_player = arbol.get_path_to(anim)
	anim.active = false
	arbol.active = true

## Tras colocar al personaje en otro sitio: nada de lo anterior vale
func reiniciar() -> void:
	apoyo.reiniciar()
	_base_ant = Vector3(INF, 0, 0)
	v = Vector3.ZERO
	_v_ant = Vector3.ZERO
	_acel = Vector3.ZERO
	rapidez = 0.0
	marcha = 0.0
	_v_marcha = 0.0
	trote = 0.0
	marchando = false
	sale = -1
	aire = 0.0
	trepa = -1.0
	gira = 0.0
	cabeceo = 0.0
	alabeo = 0.0
	torsion = 0.0
	_v_cab = 0.0
	_v_ala = 0.0
	apoya = [true, true]

# ------------------------------------------------------------------ cada fotograma
## base: dónde se dibuja el personaje · quiere: velocidad que se le pide
func actualizar(dt: float, modelo: Node3D, base: Vector3, quiere: Vector3) -> void:
	if dt <= 0.0: return
	mover(dt, base, quiere)
	girar(dt, modelo, quiere)
	marchar(dt, modelo, quiere)
	inclinar(dt, modelo)
	mirar(dt, modelo, base)
	parpadear(dt)
	var a := arbol
	a.set(&"parameters/fase_andar/seek_request", fposmod(MARCHA.andar.fase + fase, 1.0) * duracion.andar)
	a.set(&"parameters/fase_trotar/seek_request", fposmod(MARCHA.trotar.fase + fase, 1.0) * duracion.trotar)
	a.set(&"parameters/marcha/blend_amount", marcha)
	a.set(&"parameters/trote/blend_amount", trote)
	a.set(&"parameters/alrededor/blend_amount", _alrededor)
	a.advance(dt)

func mover(dt: float, base: Vector3, _quiere: Vector3) -> void:
	var j = jugador
	var u := Vector3.ZERO
	if _base_ant.x != INF: u = (base - _base_ant) / dt
	_base_ant = base
	u.y = 0.0
	if u.length() > 6.0: u = v
	v = v.lerp(u, 1.0 - exp(-dt / 0.045))
	rapidez = v.length()
	# en el aire solo si de verdad no hay suelo cerca: bajar un escalón no cuenta
	var cae: bool = not j.is_on_floor() and j._trepa < 0.0 and j.is_physics_processing()
	_tiempo_aire = _tiempo_aire + dt if cae else 0.0
	aire = move_toward(aire, 1.0 if _tiempo_aire > 0.3 else 0.0, dt / 0.15)

## El cuerpo se vuelve hacia donde se le manda ir, con velocidad de giro limitada y sin tirones
func girar(dt: float, modelo: Node3D, quiere: Vector3) -> void:
	var rumbo := modelo.rotation.y
	if jugador.primera:
		var r: float = wrapf(jugador.guinada + PI, -PI, PI)
		gira = clampf(wrapf(r - rumbo, -PI, PI) / dt, -8.0, 8.0)
		modelo.rotation.y = r
		torsion = move_toward(torsion, 0.0, dt)
		return
	var falta := 0.0
	if trepa >= 0.0: falta = wrapf(atan2(trepa_a.x, trepa_a.z) - rumbo, -PI, PI) if trepa_a.length() > 0.01 else 0.0
	elif quiere.length() > 0.15:
		# rozando un muro mira hacia donde de verdad avanza
		_roza = lerpf(_roza, 1.0 if jugador.is_on_wall() and rapidez > 0.35 else 0.0, 1.0 - exp(-dt / 0.12))
		var h := quiere.normalized().lerp(v / maxf(rapidez, 0.01), _roza * 0.85)
		falta = wrapf(atan2(h.x, h.z) - rumbo, -PI, PI)
	# media vuelta exacta: siempre hacia el lado al que ya giraba
	if absf(falta) > 3.0 and gira != 0.0: falta = absf(falta) * signf(gira)
	var om := 11.0
	var obj := clampf(falta * om * 0.5, -5.8, 5.8)
	gira = lerpf(gira, obj, 1.0 - exp(-dt * om * 1.6))
	if absf(falta) < 0.0005 and absf(gira) < 0.001: gira = 0.0
	modelo.rotation.y = wrapf(rumbo + gira * dt, -PI, PI)
	# el tronco y la cabeza se adelantan al giro
	torsion = lerpf(torsion, clampf(falta * 0.35, -0.42, 0.42), 1.0 - exp(-dt * 9.0))

func marchar(dt: float, modelo: Node3D, quiere: Vector3) -> void:
	var j = jugador
	if j._trepa >= 0.0:
		_trepar(dt, modelo)
		return
	if trepa >= 0.0:
		trepa = -1.0
		marchando = true
	var pide := quiere.length() > 0.1
	var frente := modelo.global_basis.z
	if not marchando and (pide and rapidez > 0.04 or rapidez > 0.3):
		marchando = true
		_empezar(modelo, quiere if pide else v)
	elif marchando and rapidez < 0.10 and not pide: marchando = false
	elif marchando and rapidez < 0.03 and _parado > 0.12: marchando = false       # empuja contra un muro
	_parado = _parado + dt if rapidez < 0.03 else 0.0
	var m := sqrt(clampf(rapidez / 1.25, 0.0, 1.0)) if marchando else 0.0
	# para volverse da más pasos, y más cortos
	var cadencia := minf(absf(gira) * 0.28, 1.5) if marchando and not j.primera else 0.0
	if cadencia > 0.1: m = minf(m, maxf(rapidez / (MARCHA.andar.zancada * cadencia), 0.2))
	var k := muelle(marcha, _v_marcha, m, 28.0 if m > marcha else 22.0, dt)
	marcha = clampf(k.x, 0.0, 1.0)
	_v_marcha = k.y
	if m == 0.0 and marcha < 0.002:
		marcha = 0.0
		_v_marcha = 0.0
	trote = lerpf(trote, smoothstep(1.75, 2.75, rapidez), 1.0 - exp(-dt / 0.11))
	var zancada := lerpf(MARCHA.andar.zancada, MARCHA.trotar.zancada, trote) * maxf(marcha, 0.22)
	# si el pie clavado se queda más atrás de lo que espera la animación, el paso se adelanta; y al revés
	var atraso := 0.0
	for p in apoyo.pies:
		if p.plantado and not p.nuevo:
			var a: float = -(p.d.x * v.x + p.d.y * v.z) / maxf(rapidez, 0.3)
			if absf(a) > absf(atraso): atraso = a
	ritmo = clampf(rapidez / zancada * (1.0 + clampf(atraso / 0.22, -0.35, 0.9) * (1.0 - 0.5 * trote)), 0.0, 2.1) if marchando else 0.0
	ritmo = maxf(ritmo, cadencia)
	# de espaldas (solo en primera persona) la marcha va al revés
	var atras: bool = j.primera and v.dot(frente) < -0.35 * rapidez
	fase = fposmod(fase + (-ritmo if atras else ritmo) * dt, 1.0)
	_repartir(lerpf(MARCHA.andar.suelta, MARCHA.trotar.suelta, trote))
	# de vez en cuando, parado, mira alrededor; no si ya está atento a algo
	if rapidez < 0.1 and not pide: _quieto += dt
	else: _quieto = 0.0
	var ronda := fmod(_quieto, 24.0)
	var toca := ronda > 16.0 and ronda < 23.4 and _atento < 0.3
	if toca and _alrededor < 0.01: arbol.set(&"parameters/fase_mirar/seek_request", 0.0)
	_alrededor = move_toward(_alrededor, 1.0 if toca else 0.0, dt / 0.6)

func _repartir(suelta: float) -> void:
	for i in 2:
		var f := fposmod(fase + 0.5 * i, 1.0)
		apoya[i] = f < suelta or not marchando
		avance[i] = clampf((f - suelta) / (1.0 - suelta), 0.0, 1.0)
		apoyado[i] = clampf(f / suelta, 0.0, 1.0)

## Segundos que dura el recorrido de un pie por el aire
func vuelo() -> float:
	return (1.0 - lerpf(MARCHA.andar.suelta, MARCHA.trotar.suelta, trote)) / maxf(ritmo, 0.5)

## Segundos de apoyo que le quedan al pie i
func queda(i: int) -> float:
	return (1.0 - apoyado[i]) * lerpf(MARCHA.andar.suelta, MARCHA.trotar.suelta, trote) / maxf(ritmo, 0.2)

## Primer paso: sale el pie que quedó más atrás o, si hay que volverse, el del lado del giro
func _empezar(modelo: Node3D, hacia: Vector3) -> void:
	var falta := wrapf(atan2(hacia.x, hacia.z) - modelo.rotation.y, -PI, PI)
	var i := 0
	if absf(falta) > 0.6: i = 0 if falta > 0.0 else 1
	else:
		var f := hacia.normalized()
		i = 0 if apoyo.pies[0].c.dot(f) <= apoyo.pies[1].c.dot(f) else 1
	sale = -1
	for p in apoyo.pies:
		if p.plantado: continue
		if p.ajuste < 0.0: return      # paró a medio paso: lo termina
		i = p.i
		sale = i
	fase = fposmod(0.64 - 0.5 * i, 1.0)

## Paso alto: un pie sube, el cuerpo le sigue y después sube el otro. Un ciclo de marcha completo en lo que dura
func _trepar(dt: float, _modelo: Node3D) -> void:
	var j = jugador
	if trepa < 0.0:
		trepa_a = j._a - j._de
		trepa_baja = trepa_a.y < 0.0
		trepa_a.y = 0.0
		trepa_antes = false
		_trepa_fase = 0.0
		if not marchando or apoya[0] == apoya[1]:
			var f := trepa_a.normalized()
			trepa_pie = 0 if apoyo.pies[0].c.dot(f) <= apoyo.pies[1].c.dot(f) else 1
		else:
			trepa_pie = 0 if not apoya[0] else 1
			if avance[trepa_pie] > 0.5:
				# ya casi está posando: que lo haga junto al canto, y el paso alto lo empieza el otro
				trepa_antes = true
				trepa_pie = 1 - trepa_pie
			else: sale = trepa_pie      # cambia de destino a mitad del paso: sigue desde donde está
		if marchando:
			_trepa_fase = wrapf(fase + 0.5 * trepa_pie - MARCHA.andar.suelta, -0.5, 0.5)
			if trepa_antes: j.trepa_dura += absf(_trepa_fase) * 0.8
		marchando = true
	trepa = maxf(j._trepa, 0.0)
	marcha = lerpf(marcha, 0.42, 1.0 - exp(-dt / 0.08))
	trote = lerpf(trote, 0.0, 1.0 - exp(-dt / 0.08))
	ritmo = 1.0 / maxf(j.trepa_dura, 0.1)
	fase = fposmod(MARCHA.andar.suelta + trepa - 0.5 * trepa_pie + _trepa_fase * (1.0 - smoothstep(0.0, 0.45, trepa)), 1.0)
	_repartir(MARCHA.andar.suelta)

## Altura a la que tiene que posarse el pie i en un paso alto
func trepa_y(i: int) -> float:
	return jugador._de.y if trepa_antes and i != trepa_pie and trepa < 0.35 else jugador._a.y

## Dónde caerá el talón del pie i (x, z del mundo) y con qué rumbo
func caida(i: int, S: Transform3D) -> Vector3:
	var lado := 1.0 if i == 0 else -1.0
	var f := fposmod(fase + 0.5 * i, 1.0)
	var t := minf((1.0 - f) / maxf(ritmo, 0.6), 0.6)
	var rumbo := atan2(S.basis.z.x, S.basis.z.z)
	var q: Vector3 = REPOSO[i]
	if trepa >= 0.0:
		var e := Vector3(q.x, 0, 0.0)
		var fin: Vector3 = jugador._a
		var n := trepa_a.normalized()
		var izq := Vector3(n.z, 0, -n.x)
		if trepa_antes and i != trepa_pie and trepa < 0.35: e = jugador._de + izq * q.x + n * (jugador._borde - 0.245 if trepa_baja else -0.03)
		else: e = fin + izq * q.x + n * ((-0.02 if i == trepa_pie else 0.05 + 0.1 * minf(jugador._quiere.length(), 1.0)) if not trepa_baja else (0.0 if i == trepa_pie else 0.05 + 0.2 * minf(jugador._quiere.length(), 1.0)))
		return Vector3(e.x, e.z, atan2(n.x, n.z) + deg_to_rad(q.z) * 0.6)
	var a := lerpf(MARCHA.andar.talon.x, MARCHA.trotar.talon.x, trote) * lado
	var b := lerpf(MARCHA.andar.talon.y, MARCHA.trotar.talon.y, trote)
	var o := lerpf(MARCHA.andar.rumbo, MARCHA.trotar.rumbo, trote) * lado
	var p := Vector2(lerpf(q.x, a, marcha), lerpf(q.y, b, marcha))
	rumbo += clampf(gira, -5.0, 5.0) * t * 0.6
	p = Apoyo.rotar(p, rumbo)
	return Vector3(S.origin.x + v.x * t + p.x, S.origin.z + v.z * t + p.y, rumbo + deg_to_rad(lerpf(q.z, o, marcha)))

## Un pie acaba de tocar el suelo
func pisa(p, donde: Vector3) -> void:
	if not jugador.pasos.is_valid(): return
	if p.pasito and p.d_suelta.distance_to(p.d) < 0.12: return      # apenas se ha movido: no suena
	jugador.pasos.call(donde, maxf(rapidez, 0.8))

# ------------------------------------------------------------------ cuerpo
static func muelle(x: float, vel: float, meta: float, om: float, dt: float) -> Vector2:
	var e := x - meta
	var t := (vel + om * e) * dt
	var k := exp(-om * dt)
	return Vector2(meta + (e + t) * k, (vel - om * t) * k)

func inclinar(dt: float, modelo: Node3D) -> void:
	var a := (v - _v_ant) / dt
	_v_ant = v
	_acel = _acel.lerp(a.limit_length(12.0), 1.0 - exp(-dt / 0.09))
	var frente := modelo.global_basis.z
	var izq := modelo.global_basis.x
	var larga := _acel.dot(frente)
	var cuesta := 0.0
	if marchando:
		for p in apoyo.pies: cuesta += (p.g.x * frente.x + p.g.y * frente.z) * 0.5
	var c := clampf(larga * 0.021, -0.10, 0.14) + clampf(cuesta * (0.35 if cuesta > 0.0 else 0.12), -0.04, 0.12) * minf(marcha, 1.0)
	if trepa >= 0.0: c = (0.15 if trepa_baja else 0.20) * sin(PI * minf(trepa * 1.15, 1.0))
	# al girar andando se echa hacia dentro de la curva
	var r := -clampf(rapidez * gira * 0.02, -0.12, 0.12) - clampf(_acel.dot(izq) * 0.006, -0.05, 0.05)
	var m := muelle(cabeceo, _v_cab, c, 11.0, dt)
	cabeceo = m.x
	_v_cab = m.y
	m = muelle(alabeo, _v_ala, r, 9.0, dt)
	alabeo = m.x
	_v_ala = m.y

# ------------------------------------------------------------------ mirada
func mirar(dt: float, modelo: Node3D, base: Vector3) -> void:
	var ojos_en := base + Vector3.UP * 1.62
	_revisar -= dt
	if _revisar <= 0.0:
		_revisar = 0.25
		_punto = _elegir(base, ojos_en)
	var meta := Vector2(torsion * 1.1, 0.0)
	var quiere := 0.0
	if _punto >= 0:
		var a := _angulos(modelo, ojos_en, _puntos[_punto][1])
		# con histéresis, para que la cabeza no dude en el límite
		if absf(a.x) < (1.75 if _atento > 0.3 else 1.4):
			quiere = 1.0
			meta = Vector2(clampf(a.x, -1.2, 1.2), clampf(a.y, -0.5, 0.65))
	_atento = move_toward(_atento, quiere, dt / 0.5)
	if quiere == 0.0 and jugador.controlable and not jugador.primera and rapidez < 2.0:
		# sin nada que ver, acompaña un poco a donde mira la cámara
		var g: float = wrapf(jugador.guinada + PI - modelo.rotation.y, -PI, PI)
		if absf(g) < 1.5: meta += Vector2(g * 0.35, clampf(jugador.cabeceo, -0.4, 0.5) * 0.35)
	if jugador.primera: meta = Vector2(0.0, clampf(jugador.cabeceo, -0.7, 0.8) * 0.8)
	# de vez en cuando descansa la vista y vuelve
	if quiere > 0.0:
		_aburrido += dt
		if fmod(_aburrido, 13.0) > 10.5: meta = meta * 0.35 + Vector2(sin(floorf(_aburrido / 13.0) * 2.4) * 0.3, 0.0)
	else: _aburrido = 0.0
	var trozo := meta - meta.limit_length(0.12)      # por menos de 7 grados no se mueve la cabeza
	var om := 5.5 if quiere > 0.0 else 6.5
	var x := muelle(mirada.x, _v_mirada.x, trozo.x, om, dt)
	var y := muelle(mirada.y, _v_mirada.y, trozo.y, om, dt)
	mirada = Vector2(x.x, y.x)
	_v_mirada = Vector2(x.y, y.y)

func _elegir(base: Vector3, ojos_en: Vector3) -> int:
	var mejor := CERCA
	var cual := -1
	for i in _puntos.size():
		var p: Vector3 = _puntos[i][0]
		if absf(p.y - base.y) > 3.0: continue
		var d := Vector2(p.x - base.x, p.z - base.z).length() * (0.8 if i == _punto else 1.0)
		if d < mejor:
			mejor = d
			cual = i
	if cual < 0 or cual == _punto: return cual
	# que no quede un muro en medio
	var m: Vector3 = _puntos[cual][1]
	var q := PhysicsRayQueryParameters3D.create(ojos_en, ojos_en.lerp(m, 0.85), 1)
	return cual if esqueleto.get_world_3d().direct_space_state.intersect_ray(q).is_empty() else -1

func _angulos(modelo: Node3D, de: Vector3, a: Vector3) -> Vector2:
	var d := modelo.global_basis.inverse() * (a - de)
	return Vector2(atan2(d.x, d.z), atan2(d.y, Vector2(d.x, d.z).length()))

# ------------------------------------------------------------------ parpadeo
func parpadear(dt: float) -> void:
	if gestos.is_empty(): return
	if _parpado < 0.0:
		_falta -= dt
		if _falta > 0.0: return
		_parpado = 0.0
	_parpado += dt
	# cierra en 80 ms, aguanta 40 y abre en 150
	var c := smoothstep(0.0, 0.08, _parpado) if _parpado < 0.12 else 1.0 - smoothstep(0.12, 0.27, _parpado)
	if _parpado >= 0.27:
		_parpado = -1.0
		c = 0.0
		if not _doble and _azar.randf() < 0.14:
			_doble = true
			_falta = 0.09
		else:
			_doble = false
			_falta = clampf(exp(_azar.randfn(1.25, 0.42)), 1.4, 8.0)      # mediana 3,5 s
	for g in gestos: g[0].set_blend_shape_value(g[1], c)
