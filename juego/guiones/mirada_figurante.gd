extends SkeletonModifier3D
## Vuelve un poco el cuello y la cabeza hacia quien se acerca, por encima del gesto que esté haciendo.

var hacia := 1.0                     # cuánto se fija en la gente: 0 nada, 1 lo normal
var giro := 0.0
var _v := 0.0
var _cuello := -1
var _cabeza := -1

func _ready() -> void:
	var sk := get_skeleton()
	if sk == null: return
	_cuello = sk.find_bone("neck_01")
	_cabeza = sk.find_bone("head")
	active = false

func apuntar(dt: float, a: float) -> void:
	# muelle sin rebote: la cabeza arranca y frena
	var e := giro - a * hacia
	var k := exp(-4.5 * dt)
	var t := (_v + 4.5 * e) * dt
	giro = a * hacia + (e + t) * k
	_v = (_v - 4.5 * t) * k
	active = absf(giro) > 0.004

func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or _cabeza < 0: return
	if _cuello >= 0:
		var c := sk.get_bone_global_pose(_cuello)
		c.basis = Basis(Vector3.UP, giro * 0.4) * c.basis
		sk.set_bone_global_pose(_cuello, c)
	# el hijo ya ha girado con el cuello: solo falta el resto
	var h := sk.get_bone_global_pose(_cabeza)
	h.basis = Basis(Vector3.UP, giro * (0.6 if _cuello >= 0 else 1.0)) * h.basis
	sk.set_bone_global_pose(_cabeza, h)
