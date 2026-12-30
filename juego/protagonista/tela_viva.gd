extends SkeletonModifier3D
## Faldas y mantos del protagonista, calculados en directo: el animador dobla las piernas según el suelo, así que una tela
## grabada en los clips no serviría. Una malla de puntos con peso, sujeta a la cintura o a los hombros, que no se estira de más,
## no atraviesa las piernas y mueve los huesos falda_* y manto_*. Es el último modificador del esqueleto.

const G := 9.8
const VUELTAS := 2
const ARRASTRE := Vector3(0.3, 0.85, 0.3)
## Paso siempre igual, a cualquier velocidad de imagen, y lo que se ve sale de entre los dos últimos: con pasos desiguales el paño
## buscaba en cada uno un reposo distinto y temblaba
const ROCE := 8.0                        # freno del vuelo del paño respecto al cuerpo, por segundo
const PASO := 1.0 / 60.0
const PASO_LENTO := 1.0 / 32.0

class Tela:
	var nc := 0
	var nr := 0
	var fijas := 0
	var cerrada := false
	var padre := -1
	var manto := false
	var rep := PackedVector3Array()      # reposo, en el hueso del que cuelga
	var x := PackedVector3Array()
	var v := PackedVector3Array()
	var hueso := PackedInt32Array()
	var marco0: Array[Basis] = []        # marco de reposo traspuesto por la base de reposo del hueso
	var lh := PackedFloat32Array()       # largo hasta el siguiente de la fila y hasta el de abajo
	var lv := PackedFloat32Array()
	var forma := PackedFloat32Array()    # cuánto recuerda cada fila su forma
	var hueco := PackedFloat32Array()    # holgura con la pierna de cada fila
	var P := Transform3D.IDENTITY        # el hueso del que cuelga, en el último paso
	var d := PackedVector3Array()        # lo que se movió cada punto en el último paso, respecto al cuerpo
	var q0 := PackedVector3Array()       # los dos últimos pasos, vistos desde ese hueso
	var q1 := PackedVector3Array()

var telas: Array[Tela] = []
var lento := false                       # en primera persona solo se ve su sombra: basta con la mitad
var _falta := 0.0                        # lo que el último paso va por delante de lo que se dibuja
var _antes := {}                         # posturas del fotograma anterior
var coste := 0.0                         # microsegundos del último fotograma, para las pruebas
var _cap := []                           # [hueso a, hueso b, radio a, radio b, lado, solo manto]
var _base := Vector3(INF, 0, 0)
var _sitios := {}                        # los mismos huesos, en el último paso
var _piernas := []
var _alto := []
var _suelo := 0.0
var _pelvis := -1
var _hombros := [-1, -1]

func preparar(sk: Skeleton3D, d: Dictionary) -> bool:
	_pelvis = sk.find_bone("pelvis")
	_hombros = [sk.find_bone("upperarm_l"), sk.find_bone("upperarm_r")]
	for n: String in d.telas:
		var j: Dictionary = d.telas[n]
		var t := Tela.new()
		t.nr = j.nodos.size()
		t.nc = j.nodos[0].size()
		t.cerrada = j.cerrada
		t.fijas = ceili(float(j.fijas) / 2.0)
		t.padre = sk.find_bone(j.padre)
		t.manto = n == "manto"
		var inv := sk.get_bone_global_rest(t.padre).affine_inverse()
		var P := PackedVector3Array()
		for r in j.nodos:
			for p in r: P.append(Vector3(p[0], p[1], p[2]))
		for i in P.size(): t.rep.append(inv * P[i])
		for r in t.nr:
			for c in t.nc:
				var i := r * t.nc + c
				var b := sk.find_bone("%s_%02d_%02d" % [n, r * 2, c * 2])
				t.hueso.append(b)
				t.marco0.append(_marco(P, t, r, c).transposed() * (sk.get_bone_global_rest(b).basis if b >= 0 else Basis.IDENTITY))
				t.lh.append(P[i].distance_to(P[r * t.nc + (c + 1) % t.nc]) if t.cerrada or c < t.nc - 1 else 0.0)
				t.lv.append(P[i].distance_to(P[i + t.nc]) if r < t.nr - 1 else 0.0)
			var s := float(r) / (t.nr - 1)
			# abajo los puntos están más separados y la pantorrilla cabe entre dos: más holgura
			t.hueco.append(0.025 + 0.03 * s * s if not t.manto else 0.052 + 0.045 * s * s)
			t.forma.append(lerpf(26.0, 1.5, sqrt(s)) if not t.manto else lerpf(40.0, 1.2, sqrt(s)))
		t.x.resize(P.size())
		t.v.resize(P.size())
		t.d.resize(P.size())
		telas.append(t)
	var R: Dictionary = d.R
	for l in ["l", "r"]:
		var s := 1 if l == "l" else -1
		_cap.append([sk.find_bone("thigh_" + l), sk.find_bone("calf_" + l), R.muslo[0] * 0.93, R.muslo[1] + 0.012, s, false])
		_cap.append([sk.find_bone("calf_" + l), sk.find_bone("foot_" + l), R.gemelo[0] + 0.004, R.gemelo[1] + 0.028, s, false])
		_cap.append([sk.find_bone("foot_" + l), sk.find_bone("ball_" + l), 0.062, 0.05, s, false])
		_cap.append([sk.find_bone("upperarm_" + l), sk.find_bone("lowerarm_" + l), 0.088, 0.092, s, true])
		_cap.append([sk.find_bone("lowerarm_" + l), sk.find_bone("hand_" + l), 0.092, 0.108, s, true])
	_cap.append([sk.find_bone("spine_01"), sk.find_bone("neck_01"), 0.165, 0.15, 0, true])
	telas.sort_custom(func(a: Tela, b: Tela) -> bool: return not a.manto and b.manto)
	return not telas.is_empty()

func reiniciar() -> void:
	_base = Vector3(INF, 0, 0)

static func _marco(P: PackedVector3Array, t: Tela, r: int, c: int) -> Basis:
	var nc := t.nc
	var a := (c + nc - 1) % nc if t.cerrada else maxi(c - 1, 0)
	var b := (c + 1) % nc if t.cerrada else mini(c + 1, nc - 1)
	var u := (P[r * nc + b] - P[r * nc + a]).normalized()
	var w := (P[mini(r + 1, t.nr - 1) * nc + c] - P[maxi(r - 1, 0) * nc + c]).normalized()
	var n := u.cross(w)
	if n.length_squared() < 0.0001: return Basis.IDENTITY
	n = n.normalized()
	return Basis(u, n, u.cross(n))

func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null or telas.is_empty(): return
	var t0 := Time.get_ticks_usec()
	var S := sk.global_transform
	var nuevo := _base.x == INF or _base.distance_to(S.origin) > 1.0
	if nuevo:
		_falta = 0.0
		_antes.clear()
	var paso := PASO_LENTO if lento else PASO
	# los pasos justos para llegar a este instante; tras un tirón largo, el tiempo que sobra se pierde
	_falta -= dt
	var n := 0
	if nuevo: n = 40
	elif _falta < 0.0:
		n = ceili(-_falta / paso - 0.0001)
		if n > 4:
			n = 4
			_falta = 0.0
		else: _falta += n * paso
	if n > 0: _calcular(sk, S, n, PASO if nuevo else paso, clampf(_falta / dt, 0.0, 4.0) if dt > 0.0 else 0.0, nuevo)
	_guardar(sk, S)
	var u := clampf(1.0 - _falta / paso, 0.0, 1.0)
	for t in telas: _poner(sk, t, u)
	coste = Time.get_ticks_usec() - t0

## Dónde están ahora los huesos que cuentan, para saber en el fotograma siguiente hacia dónde van
func _guardar(sk: Skeleton3D, S: Transform3D) -> void:
	_antes[-1] = S
	for c in _cap:
		for b: int in [c[0], c[1]]: _antes[b] = S * sk.get_bone_global_pose(b)
	for t in telas: _antes[t.padre] = S * sk.get_bone_global_pose(t.padre)
	_antes[_pelvis] = S * sk.get_bone_global_pose(_pelvis)

## El paso acaba un poco después de lo que se dibuja: el cuerpo se adelanta otro tanto con la velocidad que lleva
func _sera(b: int, T: Transform3D, k: float) -> Transform3D:
	if k <= 0.0 or not _antes.has(b): return T
	var A: Transform3D = _antes[b]
	var giro := (T.basis * A.basis.inverse()).get_rotation_quaternion()
	var a := wrapf(giro.get_angle(), -PI, PI)
	return Transform3D(Basis(giro.get_axis().normalized(), clampf(a * k, -0.4, 0.4)) * T.basis if absf(a) > 0.00001 else T.basis, T.origin + ((T.origin - A.origin) * k).limit_length(0.15))

func _calcular(sk: Skeleton3D, S0: Transform3D, n: int, h: float, k: float, nuevo: bool) -> void:
	var S := _sera(-1, S0, k)
	var lleva := Vector3.ZERO if nuevo else (S.origin - _base) * ARRASTRE / n
	_base = S.origin
	var atras := -S.basis.z.normalized()
	# dónde estaba cada hueso en el último paso y dónde estará en este
	var de := _sitios
	var a := {-1: S.origin}
	for c in _cap:
		for b: int in [c[0], c[1]]: if not a.has(b): a[b] = _sera(b, S0 * sk.get_bone_global_pose(b), k).origin
	a[_pelvis] = _sera(_pelvis, S0 * sk.get_bone_global_pose(_pelvis), k).origin
	_sitios = a
	var P0: Array[Transform3D] = []
	var P: Array[Transform3D] = []
	var meta: Array[PackedVector3Array] = []
	for t in telas:
		var T := _sera(t.padre, S0 * sk.get_bone_global_pose(t.padre), k)
		if nuevo:
			t.P = T
			t.x = T * t.rep
			t.v.fill(Vector3.ZERO)
			t.d.fill(Vector3.ZERO)
		P0.append(t.P)
		P.append(T)
		meta.append(t.P * t.rep)
	for i in n:
		# si en un fotograma tocan varios pasos, el cuerpo entero avanza en cada uno su parte: con piernas y brazos ya en su
		# sitio final, el primer paso empujaba la tela de más y la capa daba un tirón en cada fotograma largo
		var w := float(i + 1) / n
		var en := a
		if i < n - 1 and not nuevo:
			en = {}
			for b: int in a: en[b] = de[b].lerp(a[b], w)
		if i == 0 or not nuevo: _topes(en)
		for m in telas.size():
			var t := telas[m]
			var Q := P0[m].interpolate_with(P[m], w) if i < n - 1 else P[m]
			var ant := meta[m]
			meta[m] = Q * t.rep
			# parte del avance del cuerpo la lleva puesta: al bajar deprisa la falda no se queda arriba
			if not nuevo: for q in range(t.fijas * t.nc, t.x.size()): t.x[q] += lleva
			_paso(t, meta[m], ant, lleva, h, _alto if t.manto else _piernas, telas[0] if t.manto and not telas[0].manto else null, _suelo, en[_pelvis], en[_cap[-1][1]], atras)
			# lo que se dibuja sale de entre los dos últimos pasos
			if i >= n - 2:
				t.q0 = t.q1
				t.q1 = Q.affine_inverse() * _visible(t, meta[m], _piernas, atras)
	for m in telas.size():
		telas[m].P = P[m]
		if nuevo: telas[m].q0 = telas[m].q1

## Cápsulas del cuerpo en el mundo: las piernas para la falda; brazos y tronco para el manto, que ya va por fuera de la falda
func _topes(en: Dictionary) -> void:
	_piernas.clear()
	_alto.clear()
	for c in _cap:
		var a: Vector3 = en[c[0]]
		var b: Vector3 = en[c[1]]
		var e := b - a
		var r: float = maxf(c[2], c[3])
		(_alto if c[5] else _piernas).append([a, e, e.length_squared(), c[2], c[3] - c[2], c[4] != 0, maxf(a.y, b.y) + r + 0.055, minf(a.y, b.y) - r - 0.055, -0.3 if c[0] == _hombros[0] or c[0] == _hombros[1] or not c[5] else 0.25])
	# al manto le importan además las pantorrillas, que en la zancada empujan la túnica entre dos de sus puntos
	if telas[-1].manto:
		_alto.append(_piernas[1])
		_alto.append(_piernas[4])
	# al trepar, el pie de atrás queda por debajo del sitio del cuerpo
	_suelo = minf(en[-1].y, minf(_piernas[2][7], _piernas[5][7]) + 0.07) + 0.035

## Solo para lo que se ve: si entrara en el cálculo, tiraría hacia arriba del resto de la falda
func _visible(t: Tela, meta: PackedVector3Array, piernas: Array, atras: Vector3) -> PackedVector3Array:
	var ver := t.x
	if t.manto: return ver
	for m in [piernas[0], piernas[3]]:
		if m[1].y > -0.40 * sqrt(m[2]):
			if ver == t.x: ver = t.x.duplicate()
			_sobre_muslo(t, ver, meta, t.fijas * t.nc, m, atras)
	return ver

func _paso(t: Tela, meta: PackedVector3Array, ant: PackedVector3Array, lleva: Vector3, h: float, ca: Array, falda: Tela, suelo: float, pel: Vector3, cue: Vector3, atras: Vector3) -> void:
	var nc := t.nc
	var x := t.x
	var v := t.v
	var lv := t.lv
	var lh := t.lh
	var ini := t.fijas * nc
	var tot := x.size()
	var p := meta.duplicate()
	var hf := exp(-h * ROCE)
	var peso := Vector3(0, -G * h * h, 0)
	for r in range(t.fijas, t.nr):
		var k := exp(-t.forma[r] * h)
		for i in range(r * nc, r * nc + nc): 
			var va := meta[i] - ant[i] - lleva
			p[i] = meta[i].lerp(x[i] + va + (v[i] * h - va) * hf + peso, k)
	var ult := nc if t.cerrada else nc - 1
	for vuelta in VUELTAS:
		# de arriba abajo: el peso cuelga de la cintura
		for i in range(ini, tot):
			var a := p[i - nc]
			var d := p[i] - a
			var l := d.length()
			var m := lv[i - nc]
			if l > m:
				var c := d * ((l - m) / l)
				if i - nc >= ini:
					p[i - nc] = a + c * 0.25
					p[i] -= c * 0.75
				else: p[i] -= c
			elif l < m * 0.82 and l > 0.001: p[i] += d * ((m * 0.82 - l) / l)
		for b in range(ini, tot, nc):
			for c in ult:
				var i := b + c
				var j := i + 1 if c < nc - 1 else b
				var d := p[j] - p[i]
				var l := d.length()
				var m := lh[i]
				if l > m: d *= 0.5 * (l - m) / l
				elif l < m * 0.55 and l > 0.001: d *= 0.35 * (l - m * 0.55) / l
				else: continue
				p[i] += d
				p[j] -= d
	_por_fuera(t, p, ini, ca, pel, cue, atras)
	if falda: _fuera_de(falda, p, ini)
	for i in range(tot - nc * 2, tot):
		if p[i].y < suelo: p[i].y = suelo
	var ih := 1.0 / h
	var d0 := t.d
	for i in range(ini, tot):
		# un punto apretado entre dos topes iba y venía en cada paso, sin parar: al cambiar de sentido se queda por el camino
		var va := meta[i] - ant[i] - lleva
		var d := p[i] - x[i] - va
		if d.dot(d0[i]) < 0.0:
			d *= 0.3
			p[i] = x[i] + va + d
		d0[i] = d
		v[i] = ((p[i] - x[i]) * ih).limit_length(9.0)
	t.d = d0
	t.x = p
	t.v = v

## La tela rodea a las piernas aunque pasen deprisa: cada punto queda más lejos del eje del cuerpo que la pierna que tiene
## en su misma dirección. El manto hace lo mismo con el tronco y con los brazos cuando van hacia atrás.
func _por_fuera(t: Tela, p: PackedVector3Array, ini: int, ca: Array, base: Vector3, alto: Vector3, atras: Vector3) -> void:
	var manto := t.manto
	var nc := t.nc
	var iy := 1.0 / maxf(alto.y - base.y, 0.1)
	var mas := 0.052
	for i in range(ini, p.size()):
		if i % nc == 0: mas = t.hueco[i / nc]
		var q := p[i]
		var o := base.lerp(alto, clampf((q.y - base.y) * iy, 0.0, 1.0)) if manto else base
		o.y = q.y
		var u := q - o
		var l := u.length()
		if l < 0.02: continue
		u /= l
		var ceja := u.dot(atras) if manto else 1.0
		var pide := l
		for c in ca:
			# cada tope entra y sale poco a poco: de golpe, un punto justo en el límite saltaba en cada paso
			var w8 := minf((c[6] - q.y) * 20.0, (q.y - c[7]) * 20.0)
			if manto: w8 = minf(w8, (ceja - c[8]) * 4.0 + 0.5)
			if w8 <= 0.0: continue
			var w: Vector3 = o - c[0]
			var e: Vector3 = c[1]
			var b := u.dot(e)
			var d := u.dot(w)
			var ee: float = c[2]
			var s := clampf((e.dot(w) - b * d) / maxf(ee - b * b, 0.0001), 0.0, 1.0)
			var k := s * b - d
			var r: float = c[3] + c[4] * s + (mas if c[5] else 0.025)
			var lej := (w + u * k - e * s).length_squared()
			if lej < r * r:
				# por dónde sale el rayo de la pierna: si va casi a lo largo de ella, mucho más allá del punto más cercano
				var sen := lerpf(1.0, sqrt(maxf(1.0 - b * b / ee, 0.01)), minf(minf(s, 1.0 - s) * 10.0, 1.0))
				var sale := minf(k + sqrt(r * r - lej) / sen, maxf(-d, b - d) + r)
				if sale > l: pide = maxf(pide, l + (sale - l) * minf(w8, 1.0) * minf((1.0 - lej / (r * r)) * 4.0, 1.0))
		if pide > l: p[i] = o + u * minf(pide, l + 0.45)

## Con la rodilla muy alta (bajar un talud, subir un murete) la tela descansa sobre el muslo y cuelga de la rodilla.
## Empujarla solo hacia fuera dejaría el muslo a la vista entre la cintura y la primera fila.
func _sobre_muslo(t: Tela, p: PackedVector3Array, meta: PackedVector3Array, ini: int, m: Array, atras: Vector3) -> void:
	var nc := t.nc
	var cad: Vector3 = m[0]
	var largo := sqrt(m[2])
	var e: Vector3 = m[1] / largo
	var alza := smoothstep(-0.40, -0.05, e.y)
	var lado := atras.cross(Vector3.UP).normalized()
	var arriba := lado.cross(e)
	if arriba.y < 0.0: arriba = -arriba
	var fuera := (-atras).lerp(Vector3(e.x, 0, e.z), 0.7).normalized()
	for c in nc:
		var w := meta[c] - cad
		var lat := w.dot(lado)
		var r0: float = m[3] + 0.03
		var k := alza * (1.0 - smoothstep(0.9, 2.0, absf(lat) / r0)) * (1.0 - smoothstep(0.0, 0.04, w.dot(atras)))
		if k <= 0.0: continue
		var va := maxf(-w.dot(atras) * 0.5, 0.0)
		var i := c
		while i + nc < p.size():
			va += t.lv[i]
			i += nc
			if i < ini: continue
			var s := minf(va / largo, 1.0)
			var r: float = m[3] + m[4] * s + 0.03
			var a := clampf(lat, -r, r)
			var h := sqrt(maxf(r * r - a * a, 0.0))
			var q := cad + e * (largo * s) + lado * a + arriba * h
			if va > largo: q = cad + e * largo + lado * a + fuera * (r + 0.02) + Vector3.UP * (h * 0.5 - (va - largo))
			p[i] = p[i].lerp(q, k)

## El manto, por fuera de la falda: se busca a qué altura y en qué dirección está cada punto respecto a ella
func _fuera_de(f: Tela, p: PackedVector3Array, ini: int) -> void:
	var nc := f.nc
	var fx := f.x
	var cen := PackedVector3Array()
	for r in f.nr:
		var s := Vector3.ZERO
		for c in range(0, nc, 2): s += fx[r * nc + c]
		cen.append(s / (nc * 0.5))
	var p0 := fx[0] - cen[0]
	var p1 := fx[nc / 4] - cen[0]
	var e0 := Vector2(p0.x, p0.z).normalized()
	var e1 := Vector2(p1.x, p1.z).normalized()
	var techo := cen[0].y
	for i in range(ini, p.size()):
		var q := p[i]
		if q.y > techo: continue
		var w8 := minf((techo - q.y) * 20.0, 1.0)
		var r := 0
		while r < f.nr - 2 and cen[r + 1].y > q.y: r += 1
		var s := clampf((cen[r].y - q.y) / maxf(cen[r].y - cen[r + 1].y, 0.001), 0.0, 1.0)
		var o := cen[r].lerp(cen[r + 1], s)
		var w := Vector2(q.x - o.x, q.z - o.z)
		var l := w.length()
		if l < 0.001: continue
		# columna de la falda en esa dirección (la numeración va del frente hacia un lado)
		var an := atan2(w.dot(e1), w.dot(e0))
		var c := fposmod(an / TAU, 1.0) * nc
		var c0 := int(c) % nc
		var c1 := (c0 + 1) % nc
		var g := c - floorf(c)
		var b := r * nc
		# con la falda muy torcida (una zancada al girar) sus columnas no caen donde les toca: se busca la que de verdad está en esa dirección
		var lejos := 0.0
		for e in range(-3, 5):
			var j0 := posmod(c0 + e, nc)
			var j1 := (j0 + 1) % nc
			var u0 := fx[b + j0].lerp(fx[b + nc + j0], s) - o
			var u1 := fx[b + j1].lerp(fx[b + nc + j1], s) - o
			var k0 := (w.x * u0.z - w.y * u0.x)
			var k1 := (w.x * u1.z - w.y * u1.x)
			if k0 * k1 > 0.0 or is_equal_approx(k0, k1): continue
			var z := u0.lerp(u1, k0 / (k0 - k1))
			lejos = maxf(lejos, (z.x * w.x + z.z * w.y) / l)
		if lejos == 0.0:
			var a := fx[b + c0].lerp(fx[b + c1], g).lerp(fx[b + nc + c0].lerp(fx[b + nc + c1], g), s)
			lejos = Vector2(a.x - o.x, a.z - o.z).length()
		var rr := lejos + 0.062 + 0.009 * (r + s)
		if l < rr:
			w *= lerpf(1.0, rr / l, w8)
			p[i] = Vector3(o.x + w.x, q.y, o.z + w.y)

func _poner(sk: Skeleton3D, t: Tela, k: float) -> void:
	var q := t.q1      # en el hueso del que cuelga: aunque no toque paso, acompaña al cuerpo
	if k < 1.0:
		q = t.q0.duplicate()
		for i in q.size(): q[i] = q[i].lerp(t.q1[i], k)
	var nc := t.nc
	var tot := q.size()
	var cerrada := t.cerrada
	for b in range(t.fijas * nc, tot, nc):
		for c in nc:
			var i := b + c
			var a := i - 1
			var z := i + 1
			if c == 0: a = b + nc - 1 if cerrada else b
			elif c == nc - 1: z = b if cerrada else i
			var u := (q[z] - q[a]).normalized()
			var n := u.cross(q[i + nc if i + nc < tot else i] - q[i - nc]).normalized()
			sk.set_bone_pose(t.hueso[i], Transform3D(Basis(u, n, u.cross(n)) * t.marco0[i], q[i]))
