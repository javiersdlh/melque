extends SkeletonModifier3D
## Último modificador del esqueleto: orienta los pies según el suelo una vez resueltas las piernas,
## y reparte la inclinación, el giro y la mirada entre tronco, cuello y cabeza.

var an                  # animador.gd
var apoyo               # apoyo_pies.gd
var h_tronco := -1
var h_cuello := -1
var h_cabeza := -1

func preparar(esqueleto: Skeleton3D, animador, pies) -> void:
	an = animador
	apoyo = pies
	h_tronco = esqueleto.find_bone("spine_02")
	h_cuello = esqueleto.find_bone("neck_01")
	h_cabeza = esqueleto.find_bone("head")

func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or an == null: return
	var inv := sk.global_transform.basis.inverse()
	for p in apoyo.pies:
		sk.set_bone_global_pose(p.h_pie, Transform3D(inv * p.base_pie, sk.get_bone_global_pose(p.h_pie).origin))
		sk.set_bone_global_pose(p.h_punta, Transform3D(inv * p.base_punta, sk.get_bone_global_pose(p.h_punta).origin))
	if h_tronco >= 0:
		var t := sk.get_bone_global_pose(h_tronco)
		t.basis = Basis(Vector3.UP, an.torsion * 0.45 + an.mirada.x * 0.10) * Basis(Vector3.RIGHT, an.cabeceo * 0.4) * Basis(Vector3.BACK, an.alabeo * 0.25) * t.basis
		sk.set_bone_global_pose(h_tronco, t)
	if h_cabeza < 0 or h_cuello < 0: return
	# el resto del giro se reparte entre cuello y cabeza; la cabeza recupera la vertical que quita la inclinación
	var cab := sk.get_bone_global_pose(h_cabeza)
	var gx: float = an.mirada.x * 0.90 - an.torsion * 0.45
	var gy: float = -an.mirada.y - an.cabeceo * 0.75
	var gz: float = -an.alabeo * 0.7
	var cue := sk.get_bone_global_pose(h_cuello)
	cue.basis = Basis(Vector3.UP, gx * 0.4) * Basis(Vector3.RIGHT, gy * 0.35) * Basis(Vector3.BACK, gz * 0.4) * cue.basis
	sk.set_bone_global_pose(h_cuello, cue)
	cab.basis = Basis(Vector3.UP, gx) * Basis(Vector3.RIGHT, gy) * Basis(Vector3.BACK, gz) * cab.basis
	cab.origin = sk.get_bone_global_pose(h_cabeza).origin
	sk.set_bone_global_pose(h_cabeza, cab)
