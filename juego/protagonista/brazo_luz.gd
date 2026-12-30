extends SkeletonModifier3D
## Brazo derecho que lleva la luz de mano: lo resuelve con dos huesos, coloca la mano y cierra los dedos.
## Va detrás de remate_pose.gd. En primera persona la mano sigue a la cámara; si hay un muro delante, se recoge.

var jugador
var luz: Node3D                      # candil o farol; se coloca aquí mismo para que no vaya un fotograma tarde
var colgante := false                # farol: cuelga de la anilla
var hombro_atras := false             # en primera persona el hombro va detrás de la cámara: mirando al suelo se veía por dentro la manga abierta
var linterna := false                # la de hoy: palma hacia arriba y el tubo hacia delante
var peso := 0.0                      # 0 brazo de la animación, 1 brazo con la luz
var quiere := false
var colocada := Callable()            # se llama con la luz ya en la mano

var _h := {}
var _marco := Basis.IDENTITY         # dedos, pulgar y su perpendicular en reposo
var _reposo_mano := Basis.IDENTITY
var _dedos := []                     # [hueso, eje, giro con candil, giro con farol]
var _pulgar := []                    # [hueso, giro con la linterna]
var _recoge := 0.0
var _mano := Vector3(INF, 0, 0)
var _balanceo := Vector2.ZERO
var _v_balanceo := Vector2.ZERO
var _v_mano := Vector3.ZERO
var _rayo := PhysicsRayQueryParameters3D.new()

func preparar(sk: Skeleton3D) -> bool:
	for n in ["clavicle_r", "upperarm_r", "lowerarm_r", "hand_r", "middle_01_r", "index_01_r", "pinky_01_r", "spine_03"]:
		_h[n] = sk.find_bone(n)
		if _h[n] < 0: return false
	var o := func(n: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(n)).origin
	var f: Vector3 = (o.call("middle_01_r") - o.call("hand_r")).normalized()
	var t: Vector3 = o.call("index_01_r") - o.call("pinky_01_r")
	t = (t - f * t.dot(f)).normalized()
	_marco = Basis(f, t, f.cross(t))
	_reposo_mano = sk.get_bone_global_rest(_h.hand_r).basis
	var palma := t.cross(f)
	for d in [["index", 0.75, 1.0, 0.8, 1.35, 1.5, 0.9], ["middle", 0.9, 1.1, 0.8, 1.4, 1.5, 0.9], ["ring", 1.1, 1.3, 0.9, 1.4, 1.5, 0.9], ["pinky", 1.25, 1.45, 0.9, 1.4, 1.45, 0.9], ["thumb", 0.25, 0.35, 0.45, 0.35, 0.6, 0.7]]:
		for i in 3:
			var b := sk.find_bone("%s_0%d_r" % [d[0], i + 1])
			if b < 0: continue
			# hacia la palma; el pulgar, hacia los dedos
			var eje := f.cross(palma) if d[0] != "thumb" else f.cross(-t + palma * 0.4).normalized()
			_dedos.append([b, sk.get_bone_global_rest(b).basis.inverse() * eje, d[1 + i], d[4 + i]])
	# con la linterna el pulgar cruza por encima del tubo: dirección de cada falange (dedos, pulgar, palma)
	var antes := Quaternion.IDENTITY
	var hacia := [Vector3(0.65, 0.10, 0.50), Vector3(0.75, -0.35, 0.45), Vector3(0.70, -0.70, -0.10)]
	var hueso: Vector3
	for i in 3:
		var b := sk.find_bone("thumb_0%d_r" % (i + 1))
		if b < 0: break
		if i < 2: hueso = (o.call("thumb_0%d_r" % (i + 2)) - o.call("thumb_0%d_r" % (i + 1))).normalized()
		var g: Vector3 = (f * hacia[i].x + t * hacia[i].y + palma * hacia[i].z).normalized()
		var giro := Quaternion(hueso, g)
		var padre := sk.get_bone_global_rest(sk.get_bone_parent(b)).basis.get_rotation_quaternion()
		_pulgar.append([b, (antes * padre).inverse() * giro * sk.get_bone_global_rest(b).basis.get_rotation_quaternion()])
		antes = giro
	_rayo.collision_mask = 1
	return true

func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or jugador == null or _h.is_empty(): return
	peso = move_toward(peso, 1.0 if quiere else 0.0, dt / 0.35)
	if luz: luz.visible = peso > 0.35
	if peso <= 0.0:
		_mano = Vector3(INF, 0, 0)
		return
	var w := smoothstep(0.0, 1.0, peso)
	var S := sk.global_transform
	var si := S.affine_inverse()
	var clav := sk.get_bone_global_pose(_h.clavicle_r)
	var b1 := clav * sk.get_bone_rest(_h.upperarm_r)
	var l1 := sk.get_bone_rest(_h.lowerarm_r).origin
	var l2 := sk.get_bone_rest(_h.hand_r).origin
	var hombro := b1.origin
	var frente := Vector3(0, 0, 1)
	if hombro_atras and jugador.primera:
		var cj: Transform3D = jugador.camara.global_transform
		var va := (si * (cj * Vector3(0.23, -0.30, 0.06)) - hombro) * w
		var tc := clav
		tc.origin += va
		sk.set_bone_global_pose(_h.clavicle_r, tc)
		hombro += va
	var meta: Vector3
	if jugador.primera:
		var c: Transform3D = jugador.camara.global_transform
		var inclina: float = jugador.cabeceo
		var g := Basis.from_euler(Vector3(clampf(inclina, -0.9, 0.0) * 0.8 - (clampf(inclina, 0.0, 0.35) * 2.5 if colgante else 0.0), jugador.guinada, 0))      # mirando arriba no sube: mano y luz salen juntas del cuadro
		meta = si * (c.origin + g * (Vector3(0.265, -0.05, -0.47) if colgante else Vector3(0.19, -0.215, -0.40)))
	else:
		meta = hombro + (Vector3(-0.10, -0.33, 0.27) if colgante else Vector3(-0.015, -0.235, 0.33))
	# la linterna de hoy sigue a la vista hacia arriba: sube el brazo y se vuelve la mano
	var sube := Basis(Vector3.RIGHT, -clampf(jugador.cabeceo, 0.0, 1.45)) if linterna else Basis.IDENTITY
	if linterna: meta = hombro + Basis(Vector3.RIGHT, -clampf(jugador.cabeceo, 0.0, 1.45) * 0.75) * (meta - hombro)
	# delante de un muro la mano se acerca al cuerpo
	var esp := sk.get_world_3d().direct_space_state
	var ojo: Vector3 = jugador.camara.global_position if jugador.primera else S * (hombro + Vector3(0.08, -0.05, 0))
	var a: Vector3 = S * meta
	var largo := 0.10 if colgante else 0.22
	var dir := a + (S.basis * frente) * largo - ojo
	_rayo.from = ojo
	_rayo.to = ojo + dir
	var r := esp.intersect_ray(_rayo) if esp else {}
	var falta := 0.0
	if r: falta = clampf(1.0 - (ojo.distance_to(r.position) - (0.03 if linterna or colgante else 0.13)) / dir.length(), 0.0, 1.0)      # las piedras sobresalen de su colisión: la mano y la llama se metían en ellas
	_recoge = lerpf(_recoge, falta, 1.0 - exp(-dt / 0.06))
	var cerca := hombro + Vector3(-0.02, -0.21, 0.10)
	meta = meta.lerp(cerca, clampf(_recoge * 1.5, 0.0, 1.0))
	# dos huesos
	var d := meta - hombro
	var A := l1.length()
	var B := l2.length()
	var n := clampf(d.length(), 0.14, (A + B) * 0.985)
	var u := d.normalized()
	var polo := Vector3(-0.55, -1.0, -0.35)
	polo = (polo - u * polo.dot(u)).normalized()
	var ca := clampf((A * A + n * n - B * B) / (2.0 * A * n), -1.0, 1.0)
	var codo := hombro + u * (A * ca) + polo * (A * sqrt(1.0 - ca * ca))
	var muneca := hombro + u * n
	var q1 := Basis(Quaternion((b1.basis * l1).normalized(), (codo - hombro).normalized())) * b1.basis
	var b2 := q1 * sk.get_bone_rest(_h.lowerarm_r).basis
	var q2 := Basis(Quaternion((b2 * l2).normalized(), (muneca - codo).normalized())) * b2
	var F := (Vector3(0.05, -0.42, 0.9) if colgante else Vector3(0.10, -0.06, 1.0)).normalized()
	var T := Vector3(0.95, 0.15, 0.25) if colgante else Vector3(0.18, 1.0, 0.0)
	if linterna:
		F = sube * Vector3(0.62, 0.02, 0.78).normalized()
		T = sube * Vector3(-0.70, 0.12, 0.70)
	T = (T - F * T.dot(F)).normalized()
	var qm := Basis(F, T, F.cross(T)) * _marco.transposed() * _reposo_mano
	for p in [[_h.upperarm_r, q1], [_h.lowerarm_r, q2], [_h.hand_r, qm]]:
		var t := sk.get_bone_global_pose(p[0])
		t.basis = Basis(t.basis.get_rotation_quaternion().slerp((p[1] as Basis).get_rotation_quaternion(), w))
		sk.set_bone_global_pose(p[0], t)
	for p in _dedos:
		var q := sk.get_bone_rest(p[0]).basis.get_rotation_quaternion() * Quaternion((p[1] as Vector3).normalized(), p[3] if colgante or linterna else p[2])
		sk.set_bone_pose_rotation(p[0], sk.get_bone_pose_rotation(p[0]).slerp(q, w))
	if linterna:
		for p in _pulgar:
			sk.set_bone_pose_rotation(p[0], sk.get_bone_pose_rotation(p[0]).slerp(p[1], w))
	if luz == null: return
	# donde se agarra: en el hueco de la mano
	var m := S * sk.get_bone_global_pose(_h.hand_r)
	var gira := m.basis * (_reposo_mano.inverse() * _marco)
	var puno := m.origin + (gira * Vector3(0.078, 0.012, -0.030))
	if _mano.x == INF or _mano.distance_to(puno) > 0.6:
		_mano = puno
		_v_mano = Vector3.ZERO
		_balanceo = Vector2.ZERO
		_v_balanceo = Vector2.ZERO
	var h := maxf(dt, 0.001)
	var v := (puno - _mano) / h
	var acel := ((v - _v_mano) / h).limit_length(14.0)
	_v_mano = _v_mano.lerp(v, 1.0 - exp(-dt / 0.05))
	_mano = puno
	var rumbo := atan2(S.basis.z.x, S.basis.z.z)
	var loc := Basis(Vector3.UP, rumbo).inverse() * acel
	# el farol cuelga y se mece; el candil se lleva a nivel, con un temblor pequeño
	var om := 6.2 if colgante else 14.0
	var k := 0.055 if colgante else 0.006
	var pasos := 2
	for i in pasos:
		var hh := minf(h, 0.05) / pasos
		_v_balanceo += (Vector2(loc.z, -loc.x) * k * om - _balanceo * om * om - _v_balanceo * (2.2 if colgante else 16.0)) * hh
		_balanceo = (_balanceo + _v_balanceo * hh).limit_length(0.5 if colgante else 0.1)
	var b := Basis(Vector3.UP, rumbo) * Basis(Vector3.RIGHT, _balanceo.x) * Basis(Vector3.BACK, _balanceo.y)
	luz.global_transform = Transform3D(b, puno)
	if colocada.is_valid(): colocada.call()
