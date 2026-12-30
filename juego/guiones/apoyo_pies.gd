extends SkeletonModifier3D
## Apoyo de los pies en el suelo real. Se ejecuta después de la animación y antes de TwoBoneIK3D:
##  - mientras un pie apoya, lo deja clavado en su sitio, con la inclinación del suelo bajo la suela;
##  - mientras va por el aire, prevé dónde caerá y ajusta la altura por el camino (sube pronto, baja tarde);
##  - baja la pelvis lo justo para que las dos piernas lleguen sin estirarse; si aún falta, levanta el talón;
##  - si un pie queda fuera de sitio (al parar o al volverse), da un pasito para recolocarlo.
## Solo mueve la pelvis y los nodos destino y polo de TwoBoneIK3D. remate_pose.gd orienta después los pies.

const LEJOS := 0.32              # lo más que un pie clavado se separa de su sitio en la animación
const SUELTA := 0.24             # y a partir de aquí, andando, da un pasito
const TORCIDO := 0.75
const ALZA := 0.75               # lo más que se levanta el talón, en radianes
const A_PLANTA := 0.1575         # del talón a la planta, en metros
const DESNIVEL := 0.62           # más allá no es un apoyo: es un muro o un hueco
const SUBE := 0.27               # lo más alto o lo más bajo que se pisa sin que el cuerpo haga un paso alto
# Quince puntos de la suela que dan su altura mínima con menos de 2 mm de error en cualquier postura (elegidos sobre la malla).
# En reposo y respecto al tobillo: hacia fuera, altura, hacia delante, y parte que lleva el hueso de la puntera
const SUELA := [[0.0449, 0.0023, 0.1068, 0.0], [-0.0288, 0.0056, -0.0453, 0.0], [0.0324, 0.0105, -0.0592, 0.0], [-0.0255, 0.0086, -0.0601, 0.0], [0.0412, 0.0074, -0.0412, 0.0], [-0.0344, 0.0038, -0.0259, 0.0],
	[-0.0036, 0.0114, 0.194, 1.0], [0.0369, 0.0087, 0.1759, 1.0], [-0.0101, 0.0133, 0.2, 1.0], [0.0179, 0.013, 0.1956, 1.0], [-0.0392, 0.01, 0.1901, 1.0],
	[-0.0454, 0.0005, 0.1249, 0.37], [0.0479, 0.0031, 0.1327, 0.66], [-0.0034, 0.0018, 0.1339, 0.7], [-0.0456, 0.0018, 0.1428, 0.95]]
const MIXTOS := 11               # desde aquí llevan parte de los dos huesos
const TALON := Vector3(0.0, 0.0039, -0.03)       # punto de referencia de la pisada
const BOLA := Vector3(0.0, 0.0009, 0.133)        # la planta, sobre la que gira el pie al levantar el talón
# Dónde se mira el suelo al posar el pie: hacia delante desde el talón, hacia fuera y altura de la suela en ese punto
const APOYOS := [[-0.036, 0.0, 0.012], [0.0, -0.028, 0.004], [0.0, 0.034, 0.006], [0.05, -0.03, 0.008], [0.05, 0.042, 0.008], [0.1, -0.038, 0.002], [0.1, 0.048, 0.002], [0.145, -0.046, 0.001], [0.15, 0.05, 0.002],
	[0.187, -0.044, 0.005], [0.19, 0.042, 0.006], [0.224, -0.03, 0.012], [0.224, 0.018, 0.012]]
const CENTRO := 0.09
class Pie:
	var i := 0
	var lado := 1.0
	var h_muslo := -1
	var h_pierna := -1
	var h_pie := -1
	var h_punta := -1
	var largo := 0.87
	var cadera := Vector3.ZERO          # articulación, en el hueso de la pelvis
	var ejes_muslo := Vector3.FORWARD    # hacia delante, en el hueso del muslo
	var ejes_pie := Vector3.FORWARD      # hacia la puntera, en el hueso del pie
	var suela_pie := PackedVector3Array()          # los puntos de la suela en el hueso del pie y en el de la puntera
	var suela_punta := PackedVector3Array()
	var talon_rel := Vector3.ZERO        # el talón y la planta, en el hueso del pie
	var bola_rel := Vector3.ZERO
	var destino: Node3D
	var polo: Node3D
	# postura animada de este fotograma y del anterior, en el mundo
	var pie := Transform3D.IDENTITY
	var punta := Transform3D.IDENTITY
	var pts := PackedVector3Array()
	var pts0 := PackedVector3Array()
	var talon := Vector3.ZERO
	var o0 := Vector3.ZERO
	var rumbo := 0.0
	var rumbo0 := 0.0
	var nuevo := true
	# apoyo
	var plantado := true
	var d := Vector2.ZERO               # desplazamiento del tobillo respecto a la animación
	var psi := 0.0                      # y giro
	var d_suelta := Vector2.ZERO
	var psi_suelta := 0.0
	var s0 := 0.0
	var s := 0.0                        # recorrido por el aire, 0-1
	var ajuste := -1.0                  # pasito de recolocación en curso (0-1)
	var ajuste_dur := 0.35
	var ajuste_alto := 0.0
	var ajuste_gira := 0.0
	var pasito := false                 # el recorrido por el aire es de recolocación
	var corr := Vector2.ZERO            # paso corregido para no pisar un canto ni un muro
	var corr_meta := Vector2.ZERO
	var turno := 0
	# plano del suelo: altura bajo el talón y pendiente
	var plano := Vector3.ZERO           # x, z del talón y altura
	var plano_g := Vector2.ZERO
	var plano_dedo := 0.0
	var y := 0.0                        # altura del suelo que se está usando bajo el contacto
	var g := Vector2.ZERO               # y su pendiente
	var dedo := 0.0                     # flexión de la puntera por el terreno
	var y_suelta := 0.0
	var g_suelta := Vector2.ZERO
	var y_cae := 0.0
	var t_cae := 0.0                    # segundos que faltan para posar, y a qué distancia de la cadera cae el tobillo
	var r_cae := 0.3
	var g_cae := Vector2.ZERO
	var dedo_cae := 0.0
	var err_y := 0.0
	var err_g := Vector2.ZERO
	var err_dedo := 0.0
	var ras := 0.0                      # corrección para que la suela toque justo el suelo
	var libra := 0.0                    # altura extra para no tropezar
	var c := Vector3.ZERO               # contacto ya colocado
	var c0 := Vector3.ZERO
	# resultado
	var tobillo := Vector3.ZERO
	var base_pie := Basis.IDENTITY
	var base_punta := Basis.IDENTITY
	var talon_alza := 0.0               # giro con que se levanta el talón para que la pierna llegue
	var alza_suelta := 0.0
	var flex := 0.12                    # flexión mínima de la rodilla, en radianes
	var flex_suelta := 0.12
	var puntera := 0.0                  # al bajar se toca primero con la puntera

var an                                  # animador.gd
var pies: Array[Pie] = []
var h_pelvis := -1
var bajada := 0.0                       # desplazamiento vertical de la pelvis
var _v_bajada := 0.0
var _tope := 0.0
var _media := 0.0
var _espera := 0.0
var _peso_lado := 0.0
var _rayo := PhysicsRayQueryParameters3D.new()
var _mapa
var _esp: PhysicsDirectSpaceState3D
var _y_ref := 0.0
var _y_alto := 0.0
var _y_bajo := 0.0
var _lo := 0.0
var _hi := 0.0
var _dt := 0.0
# resultado de huella()
var _h := 0.0
var _g := Vector2.ZERO
var _dedo := 0.0
var _mal := 0.0
var _muro := 0.0
var _p := 0.0
var _r := 0.0

func preparar(esqueleto: Skeleton3D, mapa) -> bool:
	_mapa = mapa
	_rayo.collision_mask = 1
	h_pelvis = esqueleto.find_bone("pelvis")
	if h_pelvis < 0: return false
	for i in 2:
		var l: String = ["_l", "_r"][i]
		var p := Pie.new()
		p.i = i
		p.lado = 1.0 if i == 0 else -1.0
		p.h_muslo = esqueleto.find_bone("thigh" + l)
		p.h_pierna = esqueleto.find_bone("calf" + l)
		p.h_pie = esqueleto.find_bone("foot" + l)
		p.h_punta = esqueleto.find_bone("ball" + l)
		if mini(mini(p.h_muslo, p.h_pierna), mini(p.h_pie, p.h_punta)) < 0: return false
		var rm := esqueleto.get_bone_global_rest(p.h_muslo)
		var rc := esqueleto.get_bone_global_rest(p.h_pierna)
		var rp := esqueleto.get_bone_global_rest(p.h_pie)
		var ru := esqueleto.get_bone_global_rest(p.h_punta)
		p.largo = rm.origin.distance_to(rc.origin) + rc.origin.distance_to(rp.origin)
		p.cadera = esqueleto.get_bone_global_rest(h_pelvis).affine_inverse() * rm.origin
		p.ejes_muslo = rm.basis.inverse() * Vector3(0, 0, 1)
		p.ejes_pie = rp.basis.inverse() * Vector3(0, 0, 1)
		var ip := rp.affine_inverse()
		for q in SUELA:
			var a := rp.origin * Vector3(1, 0, 1) + Vector3(p.lado * q[0], q[1], q[2])
			p.suela_pie.append(ip * a)
			p.suela_punta.append(ru.affine_inverse() * a)
		p.talon_rel = ip * (rp.origin * Vector3(1, 0, 1) + TALON)
		p.bola_rel = ip * (rp.origin * Vector3(1, 0, 1) + BOLA)
		p.pts.resize(SUELA.size())
		p.pts0.resize(SUELA.size())
		p.destino = Node3D.new()
		p.destino.name = "Destino" + l
		p.polo = Node3D.new()
		p.polo.name = "Polo" + l
		esqueleto.add_child(p.destino)
		esqueleto.add_child(p.polo)
		pies.append(p)
	return true

func reiniciar() -> void:
	for p in pies:
		p.nuevo = true
		p.ajuste = -1.0
		p.puntera = 0.0
	bajada = 0.0
	_v_bajada = 0.0
	_tope = 0.0
	_media = 0.0
	_espera = 0.0

# ------------------------------------------------------------------ suelo
func alt(x: float, z: float) -> float:
	var y: float = _mapa.altura(x, z) if _mapa else NAN
	if y == y and absf(y - _y_ref) < DESNIVEL: return y if y < _hi and y > _lo else NAN
	if _esp == null: return NAN
	_rayo.from = Vector3(x, _hi, z)
	_rayo.to = Vector3(x, _lo, z)
	var r := _esp.intersect_ray(_rayo)
	return r.position.y if r else NAN

## Plano de apoyo para una suela con el talón en (x, z) y ese rumbo. Deja el resultado en _h, _g, _dedo y _mal
func huella(x: float, z: float, rumbo: float, lado: float) -> void:
	var fx := sin(rumbo)
	var fz := cos(rumbo)
	var yh := alt(x, z)
	var y0 := alt(x - fx * 0.034, z - fz * 0.034)
	var yi := alt(x + fx * 0.165 - fz * lado * 0.036, z + fz * 0.165 + fx * lado * 0.036)
	var ye := alt(x + fx * 0.17 + fz * lado * 0.045, z + fz * 0.17 - fx * lado * 0.045)
	var yt := alt(x + fx * 0.225 + fz * lado * 0.03, z + fz * 0.225 - fx * lado * 0.03)
	var yu := alt(x + fx * 0.23 - fz * lado * 0.02, z + fz * 0.23 + fx * lado * 0.02)
	var ym := alt(x + fx * 0.08, z + fz * 0.08)
	# lo que queda muy por encima del talón, o dentro de la piedra, es un muro y no un apoyo
	var muro := 0.0
	for q: float in [y0, yh, yi, ye, yt, yu, ym]:
		if is_nan(q): muro += 0.08
	if is_nan(yt) or yu > yt: yt = yu
	if is_nan(yh): yh = ym if not is_nan(ym) else (yi if not is_nan(yi) else _y_ref)
	if is_nan(y0): y0 = yh
	if is_nan(yi): yi = ye if not is_nan(ye) else yh
	if is_nan(ye): ye = yi
	if is_nan(ym): ym = (yh + yi + ye) / 3.0
	if is_nan(yt): yt = (yi + ye) * 0.5
	if maxf(yi, ye) - yh > 0.3:
		muro += 0.2
		if yi - yh > 0.3: yi = ye if ye - yh <= 0.3 else yh
		if ye - yh > 0.3: ye = yi
	if ym - yh > 0.3: ym = yh
	var yb := (yi + ye) * 0.5
	if yt - maxf(yb, yh) > 0.3:
		muro += 0.2
		yt = yb
	var p := (yb - yh) / A_PLANTA
	var r := (ye - yi) / 0.081
	var h := yh
	var borde := absf(yb - yh)
	if borde > 0.07:
		# un canto cruza la suela: el pie queda llano sobre la parte alta, con la pendiente que tenga esa parte
		if yb > yh:
			p = clampf((yt - yb) / 0.0775, -0.2, 0.2)
			h = yb - p * A_PLANTA
		else: p = clampf((ym - yh) / 0.08, -0.2, 0.2)
	p = clampf(p, -0.47, 0.47)
	r = clampf(r, -0.27, 0.27) if absf(ye - yi) < 0.05 else 0.0
	if absf(ye - yi) >= 0.05 and borde <= 0.07: h += (maxf(yi, ye) - yb) * 0.9
	# se sube hasta que ningún punto quede dentro de la piedra; la puntera se dobla algo antes de obligar a subir
	var pb := h + p * 0.1575
	var sube := maxf(0.0, yh - h)
	sube = maxf(sube, yi - (pb + 0.0075 * p - r * 0.036))
	sube = maxf(sube, ye - (pb + 0.0125 * p + r * 0.045))
	sube = maxf(sube, ym - (h + p * 0.08))
	h += minf(sube, 0.3)
	var pt := h + p * 0.235
	_dedo = clampf(atan((yt - pt) / 0.075), -0.12, 0.4)
	var falta := yt - pt - 0.075 * tan(0.4)
	if falta > 0.0: h += falta
	_h = h
	# pendiente en ejes del mundo: a lo largo del pie y hacia fuera
	_g = Vector2(fx * p + fz * lado * r, fz * p - fx * lado * r)
	_mal = maxf(maxf(borde, absf(y0 - yh)), absf(ye - yi)) + maxf(0.0, falta) + muro
	_p = p
	_r = r
	_muro = muro

## Al posar el pie se afina el plano: se sube e inclina lo justo para que descanse sobre lo más alto que pisa, sin meterse
func asentar(x: float, z: float, rumbo: float, lado: float) -> void:
	huella(x, z, rumbo, lado)
	var fx := sin(rumbo)
	var fz := cos(rumbo)
	var p := _p
	var r := _r
	var h := _h + p * CENTRO
	var ys := PackedFloat32Array()
	for a in APOYOS:
		var y := alt(x + fx * a[0] + fz * lado * a[1], z + fz * a[0] - fx * lado * a[1])
		# lo que asoma mucho sobre ese plano es el canto de un muro que se roza, no algo que se pisa
		ys.append(y - a[2] - 0.003 if y == y and y - h - p * (a[0] - CENTRO) - r * a[1] < 0.09 else -INF)
	for n in 12:
		var peor := 0.0005
		var cual := -1
		for k in 9:
			var e: float = ys[k] - h - p * (APOYOS[k][0] - CENTRO) - r * APOYOS[k][1]
			if e > peor:
				peor = e
				cual = k
		if cual < 0: break
		var u: float = APOYOS[cual][0] - CENTRO
		var v: float = APOYOS[cual][1]
		var m := peor / (1.0 + u * u / 0.0144 + v * v / 0.0025) if n < 9 else peor
		h += m
		if n < 9:
			p = clampf(p + m * u / 0.0144, -0.47, 0.47)
			r = clampf(r + m * v / 0.0025, -0.3, 0.3)
	# la puntera se dobla antes de obligar a subir todo el pie
	var dedo := _dedo
	for k in range(9, 13):
		if ys[k] > -10.0: dedo = maxf(dedo, atan((ys[k] - h - p * (APOYOS[k][0] - CENTRO) - r * APOYOS[k][1]) / (APOYOS[k][0] - 0.16)))
	dedo = clampf(dedo, -0.12, 0.4)
	var sube := 0.0
	for k in range(9, 13): sube = maxf(sube, ys[k] - h - p * (APOYOS[k][0] - CENTRO) - r * APOYOS[k][1] - tan(dedo) * (APOYOS[k][0] - 0.16))
	_h = h + sube - p * CENTRO
	_g = Vector2(fx * p + fz * lado * r, fz * p - fx * lado * r)
	_dedo = dedo

## Busca, moviendo un poco el paso, un sitio donde la suela no quede sobre un canto ni dentro de un muro
func buscar_sitio(p: Pie, x: float, z: float, rumbo: float, dt: float) -> void:
	huella(x, z, rumbo, p.lado)
	p.turno = (p.turno + 1) % 3
	if _mal < 0.05: p.corr_meta = Vector2.ZERO
	elif p.turno == 0 or dt <= 0.0:
		var f := Vector2(sin(rumbo), cos(rumbo))
		var n := Vector2(-f.y, f.x) * p.lado        # hacia el otro pie
		var mejor := _mal + p.corr_meta.length() * 0.1
		var cual := Vector2.ZERO
		for q: Vector2 in [Vector2(0.04, 0), Vector2(-0.04, 0), Vector2(0.08, 0), Vector2(-0.08, 0), Vector2(0.12, 0), Vector2(0.18, 0), Vector2(-0.12, 0), Vector2(-0.2, 0), Vector2(-0.28, 0), Vector2(-0.36, 0), Vector2(0, 0.04), Vector2(0, 0.08), Vector2(-0.08, 0.06), Vector2(0.06, 0.06)]:
			var m := f * q.x + n * q.y
			huella(x + m.x, z + m.y, rumbo, p.lado)
			var coste := _mal + absf(q.x) * 0.22 + q.y * 0.5 + m.distance_to(p.corr_meta) * 0.1
			if coste < mejor:
				mejor = coste
				cual = m
		p.corr_meta = cual
	p.corr = p.corr.lerp(p.corr_meta, 1.0 - exp(-dt / 0.04)) if dt > 0.0 else p.corr_meta

# ------------------------------------------------------------------ fotograma
static func rotar(v: Vector2, a: float) -> Vector2:
	var c := cos(a)
	var s := sin(a)
	return Vector2(v.x * c + v.y * s, -v.x * s + v.y * c)

func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or an == null or pies.size() < 2: return
	var dt := minf(delta, 0.05)
	_dt = dt
	var S := sk.global_transform
	_y_ref = S.origin.y
	_y_alto = maxf(_y_ref, an.jugador.global_position.y) + (SUBE if an.trepa < 0.0 else DESNIVEL)
	_y_bajo = minf(_y_ref, an.jugador.global_position.y) - (SUBE if an.trepa < 0.0 else DESNIVEL)
	limitar(NAN, 0.0)
	_esp = sk.get_world_3d().direct_space_state
	for p in pies: leer(p, sk, S)
	if dt > 0.0: recolocar(dt)
	for p in pies: colocar(p, S, dt)
	poner_pelvis(sk, S, dt)
	for p in pies:
		p.pts0 = p.pts.duplicate()
		p.o0 = p.pie.origin
		p.rumbo0 = p.rumbo
		p.c0 = p.c

func leer(p: Pie, sk: Skeleton3D, S: Transform3D) -> void:
	p.pie = S * sk.get_bone_global_pose(p.h_pie)
	p.punta = S * sk.get_bone_global_pose(p.h_punta)
	p.pts = p.pie * p.suela_pie
	var b := p.punta * p.suela_punta
	for k in range(6, p.pts.size()): p.pts[k] = b[k] if k < MIXTOS else p.pts[k].lerp(b[k], SUELA[k][3])
	p.talon = p.pie * p.talon_rel
	var f := p.pie.basis * p.ejes_pie
	p.rumbo = atan2(f.x, f.z)

## Un pie fuera de su sitio da un pasito. Parado, solo uno cada vez y sin prisa; andando, solo si se ha quedado muy lejos
func recolocar(dt: float) -> void:
	_espera = maxf(_espera - dt, 0.0)
	var en_marcha := false
	for p in pies:
		if p.ajuste < 0.0: continue
		p.ajuste += dt / p.ajuste_dur
		if p.ajuste >= 1.0:
			p.ajuste = -1.0
			_espera = 0.05
		elif an.marchando and not an.apoya[p.i]:
			# la marcha se lleva el pie: sigue por el aire desde donde está
			p.ajuste = -1.0
			p.libra += p.ajuste_alto
			soltar(p, an.avance[p.i])
			p.alza_suelta = maxf(p.ajuste_gira, 0.0)
		else: en_marcha = true
	if an.trepa >= 0.0 or an.aire > 0.0: return
	if an.marchando:
		for p in pies:
			if not p.plantado or p.nuevo or p.ajuste >= 0.0 or not an.apoya[p.i]: continue
			# o si el cuerpo ha caído y el pie se ha quedado arriba
			if an.queda(p.i) > 0.16 and p.d.distance_to(p.corr) > SUELTA or absf(p.y - _y_ref) > 0.28:
				p.ajuste = 0.0
				p.ajuste_dur = 0.2
		return
	if en_marcha or _espera > 0.0: return
	var peor: Pie = null
	var cuanto := 1.0
	for p in pies:
		if p.nuevo or not p.plantado: return
		var e := maxf(p.d.distance_to(p.corr) / 0.05, absf(p.psi) / 0.33)
		if e > cuanto:
			cuanto = e
			peor = p
	if peor:
		peor.ajuste = 0.0
		peor.ajuste_dur = clampf(0.36 + 0.5 * peor.d.length(), 0.36, 0.52)

## El pie deja el suelo; s0 es la parte del recorrido por el aire que ya lleva hecha la animación
func soltar(p: Pie, s0: float) -> void:
	p.plantado = false
	p.pasito = p.ajuste >= 0.0
	p.d_suelta = p.d
	p.psi_suelta = p.psi
	p.y_suelta = p.y
	p.g_suelta = p.g
	p.err_y = 0.0
	p.err_g = Vector2.ZERO
	p.err_dedo = p.dedo
	p.s0 = minf(s0, 0.9)
	p.s = 0.0
	p.y_cae = NAN
	p.alza_suelta = p.talon_alza
	p.flex_suelta = p.flex

func colocar(p: Pie, S: Transform3D, dt: float) -> void:
	var suelo_y := S.origin.y
	# peso de cada punto de la suela según lo cerca que esté del suelo de la animación
	var m := INF
	for q in p.pts: m = minf(m, q.y)
	var x := Vector3.ZERO
	var x0 := Vector3.ZERO
	var w := 0.0
	for k in p.pts.size():
		var a := exp(-(p.pts[k].y - m) / 0.006)
		x += p.pts[k] * a
		x0 += p.pts0[k] * a
		w += a
	x /= w
	x0 /= w
	var o := p.pie.origin
	var oxz := Vector2(o.x, o.z)
	var rel := Vector2(x.x - o.x, x.z - o.z)
	var apoya: bool = an.apoya[p.i] and p.ajuste < 0.0
	# al parar con un pie en el aire, termina el paso antes de darlo por apoyado
	if apoya and not p.plantado and not an.marchando and (p.s < 0.98 or an.marcha > 0.14 or maxf(m - suelo_y, 0.0) + p.libra > 0.012): apoya = false
	var recien := p.nuevo
	if recien:
		p.nuevo = false
		p.psi = 0.0
		p.plantado = true
		p.ras = 0.0
		p.libra = 0.0
		p.err_y = 0.0
		p.err_g = Vector2.ZERO
		p.err_dedo = 0.0
		p.corr_meta = Vector2.ZERO
		buscar_sitio(p, p.talon.x, p.talon.z, p.rumbo, 0.0)
		p.d = p.corr
		plantar(p, oxz, suelo_y, SUBE)
		p.y = p.plano.y
		p.g = p.plano_g
		p.dedo = p.plano_dedo
	elif apoya != p.plantado:
		if apoya:
			var ya := p.y
			var ga := p.g
			var da := p.dedo
			plantar(p, oxz, p.y if is_nan(p.y_cae) else p.y_cae, 0.16)
			p.err_y = ya - altura_plano(p, oxz + p.d + rotar(rel, p.psi))
			p.err_g = ga - p.plano_g
			p.err_dedo = da - p.plano_dedo
			p.plantado = true
			an.pisa(p, Vector3(p.c.x, p.y, p.c.z))
		else: soltar(p, 0.0 if p.ajuste >= 0.0 else an.avance[p.i])
	elif not p.plantado and an.sale == p.i: soltar(p, an.avance[p.i])
	if an.sale == p.i: an.sale = -1
	if p.plantado:
		p.puntera *= exp(-dt / 0.055)
		if dt > 0.0 and not recien:
			# el punto de la suela que toca se queda donde estaba, y el pie no gira
			var antes := Vector2(p.o0.x, p.o0.z) + p.d + rotar(Vector2(x0.x - p.o0.x, x0.z - p.o0.z), p.psi)
			p.psi = clampf(wrapf(p.psi - wrapf(p.rumbo - p.rumbo0, -PI, PI), -PI, PI), -TORCIDO, TORCIDO)
			p.d = antes - oxz - rotar(rel, p.psi)
			p.d = p.corr + (p.d - p.corr).limit_length(LEJOS if an.trepa < 0.0 else 0.55)
			if an.aire > 0.0:
				p.d *= exp(-dt * 12.0)
				p.psi *= exp(-dt * 12.0)
		var c := oxz + p.d + rotar(rel, p.psi)
		# si el pie ha tenido que resbalar, el plano se vuelve a tomar
		var talon := oxz + p.d + rotar(Vector2(p.talon.x - o.x, p.talon.z - o.z), p.psi)
		if Vector2(p.plano.x, p.plano.z).distance_squared_to(talon) > 0.0009:
			var ya := altura_plano(p, c)
			var ga := p.plano_g
			var da := p.plano_dedo
			plantar(p, oxz, ya, 0.16)
			p.err_y += ya - altura_plano(p, c)
			p.err_g += ga - p.plano_g
			p.err_dedo += da - p.plano_dedo
		p.y = altura_plano(p, c) + p.err_y
		p.g = p.plano_g + p.err_g
		p.dedo = p.plano_dedo + p.err_dedo
		p.libra *= exp(-dt / 0.04)
	else: volar(p, S, dt, oxz, rel, maxf(suelo_y - m, 0.0))
	var k := exp(-dt / 0.04)
	p.err_y *= k
	p.err_g *= k
	p.err_dedo *= k
	if an.aire > 0.0:
		p.y = lerpf(p.y, suelo_y, an.aire)
		p.g *= 1.0 - an.aire
	# la suela toca justo: ni flota ni se hunde lo que la animación se desvíe de su propio suelo
	var ras := suelo_y - m
	if not p.plantado and ras < 0.0: ras *= smoothstep(0.85, 1.0, p.s) if p.ajuste < 0.0 else 0.0
	p.ras = lerpf(p.ras, clampf(ras, -0.03, 0.06), 1.0 - exp(-dt / (0.008 if ras > p.ras else 0.025))) if dt > 0.0 else ras
	var cxz := oxz + p.d + rotar(rel, p.psi)
	p.c = Vector3(cxz.x, p.y + p.ras + p.libra, cxz.y)
	var R := Basis(Quaternion(Vector3.UP, Vector3(-p.g.x, 1.0, -p.g.y).normalized())) * Basis(Vector3.UP, p.psi)
	p.tobillo = p.c + R * (o - Vector3(x.x, suelo_y, x.z))
	p.base_pie = R * p.pie.basis
	p.base_punta = R * p.punta.basis
	var eje := R * Basis(Vector3.UP, p.rumbo).x
	if absf(p.dedo) > 0.001: p.base_punta = Basis(eje, -p.dedo) * p.base_punta
	if p.ajuste >= 0.0:
		# pasito: levanta el talón, adelanta y posa
		var q := p.ajuste
		var gira := 0.30 * pow(sin(PI * minf(q / 0.6, 1.0)), 2.0) - 0.07 * pow(sin(PI * clampf((q - 0.5) / 0.5, 0.0, 1.0)), 2.0)
		p.ajuste_alto = (0.028 + 0.10 * p.d_suelta.length()) * pow(sin(PI * q), 2.0)
		p.tobillo.y += p.ajuste_alto + 0.12 * maxf(sin(gira), 0.0)
		p.ajuste_gira = gira
		p.base_pie = Basis(eje, gira) * p.base_pie
		p.base_punta = Basis(eje, gira * 0.6) * p.base_punta

func altura_plano(p: Pie, c: Vector2) -> float:
	return p.plano.y + p.plano_g.x * (c.x - p.plano.x) + p.plano_g.y * (c.y - p.plano.z)

## Toma el plano del suelo bajo el pie. Solo cuenta lo que esté a menos de «margen» de la altura y: un pie posado no cambia de nivel
func plantar(p: Pie, oxz: Vector2, y: float, margen: float) -> void:
	var t := oxz + p.d + rotar(Vector2(p.talon.x, p.talon.z) - oxz, p.psi)
	limitar(y, margen)
	asentar(t.x, t.y, p.rumbo + p.psi, p.lado)
	limitar(NAN, 0.0)
	var vale := _muro < 0.4
	p.plano = Vector3(t.x, _h if vale else y, t.y)
	p.plano_g = _g if vale else Vector2.ZERO
	p.plano_dedo = _dedo if vale else 0.0

## Alturas que valen como suelo; sin argumentos, las que se alcanzan de un paso normal
func limitar(y: float, margen: float) -> void:
	_lo = y - margen if y == y else _y_bajo
	_hi = y + margen if y == y else _y_alto

## Pie en el aire: hacia dónde cae, a qué altura está ese suelo y cómo se llega. bajo: lo que la animación se mete en su suelo
func volar(p: Pie, S: Transform3D, dt: float, oxz: Vector2, rel: Vector2, bajo: float) -> void:
	var talon: Vector2
	var rumbo: float
	if p.ajuste >= 0.0:
		p.s = p.ajuste
		talon = Vector2(p.talon.x, p.talon.z)
		rumbo = p.rumbo
	else:
		p.s = maxf(p.s, clampf((an.avance[p.i] - p.s0) / (1.0 - p.s0), 0.0, 1.0))
		if not an.marchando: p.s = minf(p.s + dt / 0.2, 1.0)
		var c: Vector3 = an.caida(p.i, S)      # talón (x, z) y rumbo previstos
		talon = Vector2(c.x, c.y)
		rumbo = c.z
	var nivel := NAN
	if an.trepa >= 0.0:      # en un paso alto cada pie sabe a qué nivel va
		nivel = an.trepa_y(p.i)
		limitar(nivel, 0.2)
	if p.s < 0.75 and dt > 0.0: buscar_sitio(p, talon.x, talon.y, rumbo, dt)
	p.t_cae = (1.0 - p.s) * (p.ajuste_dur if p.ajuste >= 0.0 else an.vuelo())
	var f := Vector2(sin(rumbo), cos(rumbo))
	p.r_cae = (talon + p.corr + f * 0.03 - Vector2(S.origin.x + an.v.x * p.t_cae, S.origin.z + an.v.z * p.t_cae)).limit_length(0.42).length()
	if p.s < 0.5: huella(talon.x + p.corr.x, talon.y + p.corr.y, rumbo, p.lado)
	else: asentar(talon.x + p.corr.x, talon.y + p.corr.y, rumbo, p.lado)
	limitar(NAN, 0.0)
	if _muro >= 0.15 and nivel == nivel: p.y_cae = nivel
	if is_nan(p.y_cae):
		p.y_cae = _h if _muro < 0.15 else p.y_suelta
		p.g_cae = _g if _muro < 0.15 else Vector2.ZERO
		p.dedo_cae = _dedo if _muro < 0.15 else 0.0
	elif _muro < 0.15:      # contra un muro se conserva lo último que se vio
		var k := 1.0 - exp(-dt / lerpf(0.05, 0.015, p.s))
		p.y_cae = lerpf(p.y_cae, _h, k)
		p.g_cae = p.g_cae.lerp(_g, k)
		p.dedo_cae = lerpf(p.dedo_cae, _dedo, k)
	var q := smoothstep(0.0, 0.85, p.s)
	p.d = p.d_suelta.lerp(p.corr, q)
	p.psi = p.psi_suelta * (1.0 - q)
	var hondo := clampf((p.y_suelta - p.y_cae - 0.15) / 0.25, 0.0, 1.0)      # cuanto más baja, antes empieza
	var u := smoothstep(0.0, 0.55, p.s) if p.y_cae > p.y_suelta else smoothstep(lerpf(0.45, 0.12, hondo), 1.0, p.s)
	p.puntera = 0.42 * clampf((p.y_suelta - p.y_cae - 0.07) / 0.25, 0.0, 1.0) * smoothstep(0.4, 0.85, p.s)
	p.y = lerpf(p.y_suelta, p.y_cae, u)
	p.g = p.g_suelta.lerp(p.g_cae, smoothstep(0.2, 0.85, p.s))
	p.dedo = p.dedo_cae * smoothstep(0.7, 1.0, p.s) + p.err_dedo
	# no tropezar con lo que haya por el camino: se mira bajo la puntera y el talón, y un poco por delante
	var alza := 0.0
	var techo := maxf(p.y_suelta, p.y_cae) + 0.13      # más alto es un muro: no se salta
	if p.s < 0.9 and dt > 0.0:
		var c := oxz + p.d + rotar(rel, p.psi)
		var v := (c - Vector2(p.c0.x, p.c0.z)) / dt
		v = v.limit_length(4.0)
		for k: int in [1, 6]:
			var b := oxz + p.d + rotar(Vector2(p.pts[k].x, p.pts[k].z) - oxz, p.psi)
			var yk := p.pts[k].y - S.origin.y + bajo + p.y
			for t: float in [0.0, 0.045]:
				var e := alt(b.x + v.x * t, b.y + v.y * t)
				if e == e and e < techo: alza = maxf(alza, e + 0.012 - yk)
		if p.ajuste < 0.0: alza = maxf(alza, 0.035 * sin(PI * p.s) - (minf(p.pts[1].y, p.pts[6].y) - S.origin.y + bajo))
		alza = minf(alza, 0.25) * smoothstep(0.0, 0.12, p.s) * (1.0 - smoothstep(0.75, 0.9, p.s))
	p.libra = lerpf(p.libra, alza, 1.0 - exp(-dt / (0.025 if alza > p.libra else 0.07)))

# ------------------------------------------------------------------ pelvis y destinos
func poner_pelvis(sk: Skeleton3D, S: Transform3D, dt: float) -> void:
	var pel := S * sk.get_bone_global_pose(h_pelvis)
	var frente := S.basis.z
	var izq := S.basis.x
	# altura media de los apoyos respecto al suelo del cuerpo
	var suma := 0.0
	var pesos := 0.0
	var hacia := 0.0
	for p in pies:
		# la del apoyo de ahora y la del siguiente
		suma += (p.y if p.plantado or is_nan(p.y_cae) else p.y_cae) - S.origin.y
		pesos += 1.0
		if not p.plantado and p.ajuste >= 0.0: hacia -= p.lado * sin(PI * p.ajuste)      # el peso pasa al otro pie
	if dt > 0.0:
		if an.trepa >= 0.0: _media *= exp(-dt * 7.0)      # en un paso alto la altura del cuerpo ya la lleva el recorrido
		elif pesos > 0.0: _media = lerpf(_media, clampf(suma / pesos, -0.4, 0.25), 1.0 - exp(-dt * 7.0))
		_peso_lado = lerpf(_peso_lado, hacia * 0.03, 1.0 - exp(-dt * 14.0))
	pel.basis = Basis(izq, an.cabeceo * 0.6) * Basis(frente, an.alabeo * 0.6) * pel.basis
	pel.origin += frente * an.cabeceo * 0.32 - izq * an.alabeo * 0.28 + izq * _peso_lado
	# lo que cada pierna deja subir a la pelvis
	var tope := _media
	var comodo := lerpf(0.9925, 0.985, an.trote)      # extensión de la pierna a partir de la cual baja la pelvis
	for p in pies:
		var j := pel * p.cadera
		var r2 := Vector2(j.x - p.tobillo.x, j.z - p.tobillo.z).length_squared()
		var l := p.largo * comodo
		var alto := p.tobillo.y + 0.15 * sin(p.puntera) + sqrt(maxf(l * l - r2, 0.04)) - j.y
		if not p.plantado:
			# el cuerpo empieza a bajar antes que el pie que busca un suelo más bajo
			alto += 0.2 * (1.0 - smoothstep(0.25, 0.92, p.s))
			if an.trepa >= 0.0: alto += minf(p.y_cae - p.y, 0.0) * smoothstep(0.25, 0.8, p.s)
			elif not is_nan(p.y_cae):
				# a tiempo y sin prisa: 0,55 m/s como mucho
				var cae := p.y_cae + 0.08 + 0.15 * sin(p.puntera) + sqrt(maxf(l * l - p.r_cae * p.r_cae, 0.04)) - j.y + 0.55 * maxf(p.t_cae - 0.06, 0.0)
				alto = minf(alto, cae)
		elif an.marchando: alto += 0.045 * smoothstep(0.3, 0.9, an.apoyado[p.i])      # el pie de atrás ya levanta el talón
		tope = minf(tope, alto)
	tope = maxf(tope, -0.6)
	if dt > 0.0: tope = maxf(tope, _tope - 1.2 * dt)      # nunca a tirones: si no llega a tiempo, cede el talón
	_tope = tope
	if dt > 0.0:
		# baja tanto más deprisa cuanto más falta para que las piernas lleguen
		var e := bajada - tope
		var om := 22.0 + 900.0 * minf(e, 0.06) if e > 0.0 else 8.0
		var t := (_v_bajada + om * e) * dt
		var k := exp(-om * dt)
		_v_bajada = (_v_bajada - om * t) * k
		bajada = tope + (e + t) * k
	else: bajada = tope
	pel.origin.y += bajada
	sk.set_bone_global_pose(h_pelvis, S.affine_inverse() * pel)
	for p in pies:
		var j := pel * p.cadera
		alcanzar(p, j)
		p.destino.global_position = p.tobillo
		# la rodilla mira hacia donde mira en la animación; casi recta, hacia delante del muslo
		var rod := S * sk.get_bone_global_pose(p.h_pierna).origin - j      # aún con la postura animada, trasladada con la pelvis
		var eje0 := (S * sk.get_bone_global_pose(p.h_pie).origin - j).normalized()
		var eje := (p.tobillo - j).normalized()
		var fuera := rod - eje0 * rod.dot(eje0)
		var muslo := S.basis * (sk.get_bone_global_pose(p.h_muslo).basis * p.ejes_muslo)
		muslo -= eje0 * muslo.dot(eje0)
		var dir := muslo.normalized()
		if fuera.dot(dir) > 0.001: dir = dir.lerp(fuera.normalized(), smoothstep(0.02, 0.06, fuera.length())).normalized()
		dir = Quaternion(eje0, eje) * dir      # ese doblez se midió en la pierna animada: gira con ella hasta su sitio
		dir = Basis(Vector3.UP, p.psi * 0.5) * dir
		p.polo.global_position = (j + p.tobillo) * 0.5 + dir.normalized()

## Flexión que la rodilla conserva siempre. Crece antes de despegar, como al andar de verdad, y es continua al soltar y al pisar
func flexion(p: Pie) -> float:
	var mar: float = an.marcha if an.trepa < 0.0 else 0.0
	var base := lerpf(0.10, lerpf(0.13, 0.28, an.trote), mar)
	if p.plantado:
		if not an.marchando: return lerpf(p.flex, base, 1.0 - exp(-_dt / 0.07))
		var t := clampf((an.apoyado[p.i] - lerpf(0.78, 0.5, an.trote)) / lerpf(0.22, 0.5, an.trote), 0.0, 1.0)
		return base + (lerpf(0.38, 0.44, an.trote) - base) * t * t * mar
	return lerpf(p.flex_suelta, base, smoothstep(lerpf(0.0, 0.5, an.trote), lerpf(0.4, 0.95, an.trote), p.s))

## Ninguna pierna se estira del todo: el ángulo de la rodilla se acerca a su mínimo con suavidad, sin llegar nunca al tope.
## Apoyada, lo que falta lo pone el talón al levantarse girando sobre la planta; en el aire, el pie se acerca a la cadera.
func alcanzar(p: Pie, j: Vector3) -> void:
	p.flex = flexion(p)
	var r := j.distance_to(p.tobillo) / p.largo
	# e es el cuadrado del ángulo de la rodilla (negativo si el pie queda fuera de alcance); f2, el mínimo
	var e := 4.0 * (1.0 - r * r)
	var f2 := p.flex * p.flex
	var meta := cos(0.5 * sqrt(0.0144 + 0.5 * (e + sqrt(e * e + 4.0 * f2 * f2))))
	var a := p.alza_suelta * (1.0 - smoothstep(0.0, 0.5, p.s))
	var eje := (p.base_pie * p.ejes_pie).cross(Vector3.DOWN).normalized()
	var bola := p.tobillo + p.base_pie * p.bola_rel
	var brazo := p.tobillo - bola
	if p.plantado:
		var u := j - bola
		var de := brazo - eje * brazo.dot(eje)
		var A := u.dot(de)
		var B := u.dot(eje.cross(de))
		var C := (u.length_squared() + brazo.length_squared() - meta * meta * p.largo * p.largo) * 0.5 - u.dot(eje) * brazo.dot(eje)
		a = clampf(atan2(B, A) - acos(clampf(C / sqrt(A * A + B * B), -1.0, 1.0)), 0.0, ALZA)
	a = maxf(a, p.puntera)
	p.talon_alza = a
	if a > 0.0:
		p.tobillo = bola + brazo.rotated(eje, a)
		p.base_pie = Basis(eje, a) * p.base_pie
		r = j.distance_to(p.tobillo) / p.largo
	if r > meta: p.tobillo = j + (p.tobillo - j) * (meta / r)
