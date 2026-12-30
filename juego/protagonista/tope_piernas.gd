extends SkeletonModifier3D
## Tope de los muslos. Al bajar un talud casi vertical el pie apoyado se queda arriba y la pierna acababa a la altura del pecho
## o por encima de la espalda. Aquí se frena con suavidad: prima una postura posible, aunque el pie se despegue unos instantes.
## Va detrás de las piernas ya resueltas y antes de la tela.

const DELANTE := [0.95, 1.22]        # radianes desde la vertical: dónde empieza a frenar y de dónde no pasa
const DETRAS := [0.70, 0.95]
const PANTORRILLA := [1.15, 1.45]    # hacia atrás

var _h := []

func preparar(sk: Skeleton3D) -> void:
	for l in ["l", "r"]: _h.append([sk.find_bone("thigh_" + l), sk.find_bone("calf_" + l), sk.find_bone("foot_" + l)])

func _process_modification_with_delta(_dt: float) -> void:
	var sk := get_skeleton()
	if sk == null: return
	for h in _h:
		var m := sk.get_bone_global_pose(h[0])
		var d := sk.get_bone_global_pose(h[1]).origin - m.origin
		var a := atan2(d.z, -d.y)
		var t: Array = DELANTE if a > 0.0 else DETRAS
		if absf(a) <= t[0]:
			_pantorrilla(sk, h)
			continue
		var b: float = t[0] + (t[1] - t[0]) * (1.0 - exp(-(absf(a) - t[0]) / (t[1] - t[0])))
		var pie := sk.get_bone_global_pose(h[2]).basis
		m.basis = Basis(Vector3.RIGHT, a - signf(a) * b) * m.basis
		sk.set_bone_global_pose(h[0], m)
		sk.set_bone_global_pose(h[2], Transform3D(pie, sk.get_bone_global_pose(h[2]).origin))
		_pantorrilla(sk, h)

func _pantorrilla(sk: Skeleton3D, h: Array) -> void:
	var m := sk.get_bone_global_pose(h[1])
	var pie := sk.get_bone_global_pose(h[2])
	var d := pie.origin - m.origin
	var a := atan2(-d.z, -d.y)
	if a <= PANTORRILLA[0]: return
	var b: float = PANTORRILLA[0] + (PANTORRILLA[1] - PANTORRILLA[0]) * (1.0 - exp(-(a - PANTORRILLA[0]) / (PANTORRILLA[1] - PANTORRILLA[0])))
	m.basis = Basis(Vector3.RIGHT, b - a) * m.basis
	sk.set_bone_global_pose(h[1], m)
	sk.set_bone_global_pose(h[2], Transform3D(pie.basis, sk.get_bone_global_pose(h[2]).origin))
