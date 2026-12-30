extends Node
## La tela del protagonista (falda y manto) no debe temblar. La llama prueba.gd con --prueba=tela[:parte...]; sin ventana, con --fixed-fps 60.
##   tela                 las épocas con tela, a 60, 144 y fotogramas irregulares: quieto, andando, corriendo, girando y parándose
##   tela:EPOCA[,EPOCA]   solo esas
##   tela:raro[:EPOCA,EPOCA]     quieto en cuestas, escalones y sitios del recinto, mirando a todos lados; y a 30 y 240 por segundo
##   tela:fotos:EPOCA[:filtro]   con ventana: fotogramas seguidos, recortados, para compararlos
## «Temblor»: lo que un punto va y vuelve de un fotograma al siguiente, en milímetros. Moverse deprisa no cuenta; cambiar de sentido, sí.

const RITMOS := {"60": [1.0, 1.0], "144": [60.0 / 144.0, 60.0 / 144.0], "irregular": [0.5, 2.0]}
const QUIETO := 0.06                    # milímetros por fotograma; en cuestas y piedras, 0,15: los pies aún se acomodan alguna vez
const MOVS := ["quieto", "candil", "andar", "correr", "girar", "parar"]

var p                                   # prueba.gd
var mundo
var sk: Skeleton3D
var apunta := false
var _h := PackedInt32Array()            # huesos que se miran
var _padre := PackedInt32Array()
var _ant := PackedVector3Array()
var _vel := PackedVector3Array()
var _sum := PackedFloat32Array()
var _max := PackedFloat32Array()
var _rec := PackedFloat32Array()
var _n := 0
var _base := Vector3.ZERO

func probar(prueba, par: PackedStringArray) -> void:
	p = prueba
	mundo = p.mundo
	if par.size() > 1 and par[1] == "fotos":
		await fotos(par[2] if par.size() > 2 else "a770", par[3] if par.size() > 3 else "")
		return
	if par.size() > 1 and par[1] == "raro":
		for id in par[2].split(",") if par.size() > 2 else PackedStringArray(["a770", "b820", "c950", "d1200"]): await raro(id)
		normal()
		return
	var cuales := par[1].split(",") if par.size() > 1 else PackedStringArray(["a770", "b820", "c950", "d1200", "e1911"])
	for id in cuales: await de_epoca(id)
	normal()

func normal() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 120

func tarima() -> Vector3:
	var s := Vector3(0, 60, 40)
	if has_node("Tarima"): return s
	var c := StaticBody3D.new()
	c.name = "Tarima"
	add_child(c)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(80, 1, 80)
	f.shape = b
	f.position = s + Vector3(0, -0.5, 0)
	c.add_child(f)
	return s

func de_epoca(id: String) -> void:
	if not await p.ir_a_epoca(id): return
	var j: Jugador = mundo.jugador
	j.primera = false
	j.usar_guion = true
	sk = j.animador.esqueleto
	var tela = mundo.protagonista.tela
	await gente(id)
	if id == "e1911": return      # pantalón: no lleva tela calculada
	if not p.comprobar(tela != null, "tela", id + " no tiene"): return
	prepara()
	var s := tarima()
	for r: String in RITMOS:
		var linea := ""
		for m: String in MOVS:
			var k := await caso(j, s, m, RITMOS[r])
			juzga(id, r, m, k)
			linea += "  %s %s" % [m, k]
		print("TELA %s %s%s" % [id, r, linea.replace("\"", "")])
	sk.skeleton_updated.disconnect(_mira)
	mundo.linterna.visible = false

func prepara() -> void:
	_h.clear()
	_padre.clear()
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b)
		if n.begins_with("falda_") or n.begins_with("manto_"):
			_h.append(b)
			_padre.append(sk.get_bone_parent(b))
	for n in ["spine_03", "upperarm_l", "upperarm_r", "lowerarm_l", "head"]:
		_h.append(sk.find_bone(n))
		_padre.append(-1)
	if not sk.skeleton_updated.is_connected(_mira): sk.skeleton_updated.connect(_mira)

func raro(id: String) -> void:
	if not await p.ir_a_epoca(id): return
	var j: Jugador = mundo.jugador
	j.primera = false
	j.usar_guion = true
	sk = j.animador.esqueleto
	if not p.comprobar(mundo.protagonista.tela != null, "tela", id + " no tiene"): return
	prepara()
	var s := tarima()
	for r: Array in [["30", [2.0, 2.0]], ["240", [0.25, 0.25]]]:
		for m: String in MOVS: juzga(id, r[0], m, di(id, r[0], m, await caso(j, s, m, r[1])))
	# una cuesta de 25 grados y un escalón de 20 cm
	for q: Array in [[Vector3(6, 0.0, -20), Vector3(8, 1, 12), 0.44], [Vector3(20, -0.3, -20), Vector3(8, 1, 4), 0.0]]:
		if has_node("Tarima/Extra%d" % int(q[0].x)): continue
		var f := CollisionShape3D.new()
		f.name = "Extra%d" % int(q[0].x)
		var b := BoxShape3D.new()
		b.size = q[1]
		f.shape = b
		f.position = s + q[0]
		f.rotation.x = q[2]
		get_node("Tarima").add_child(f)
	var lugares := []
	for g in 8: lugares.append(["cuesta %d" % g, s + Vector3(6, 1.2, -20), g * PI / 4.0])
	for g in 8: lugares.append(["escalon %d" % g, s + Vector3(20, 0.3, -18.05), g * PI / 4.0])
	var a := RandomNumberGenerator.new()
	a.seed = 11
	for i in 24: lugares.append(["sitio %d" % i, mundo.epocas.libre(a.randf_range(-16, 16), a.randf_range(-16, 16)), a.randf_range(0, TAU)])
	var peor := {}
	for l: Array in lugares:
		for candil in [false, true]:
			var r: String = ["60", "irregular"][int(candil)]
			apunta = false
			mundo.linterna.visible = candil
			j.guion_corre = false
			j.colocar(l[1], l[2])
			# llega andando dos pasos y se para, como quien juega
			await pasa(0.3, RITMOS[r])
			j.guion_mov = Vector3(sin(l[2]), 0, cos(l[2])) if String(l[0]).begins_with("sitio") else Vector3.ZERO
			await pasa(0.6, RITMOS[r])
			j.guion_mov = Vector3.ZERO
			await pasa(2.5, RITMOS[r])
			_n = 0
			apunta = true
			await pasa(2.0, RITMOS[r])
			apunta = false
			var k := resumen("quieto")
			for q in k:
				if q != "cuerpo" and k[q][0] > peor.get(q, [0.0])[0]: peor[q] = k[q] + [l[0]]
			juzga(id, r, "quieto", k, String(l[0]) + (" con candil" if candil else ""))
	print("TELA %s raro: peor quieto en %d sitios %s" % [id, lugares.size(), peor])
	sk.skeleton_updated.disconnect(_mira)
	mundo.linterna.visible = false

func di(id: String, r: String, m: String, k: Dictionary) -> Dictionary:
	print("TELA %s %s %s %s" % [id, r, m, k])
	return k

## Quieto, nada; en marcha, el manto y la falda se mecen, pero sin sacudirse, y sin quedarse tiesos
func juzga(id: String, r: String, m: String, k: Dictionary, donde := "") -> void:
	for q: String in k:
		if q == "cuerpo": continue
		var v: Array = k[q]
		var tope := (QUIETO if donde == "" else 0.15) if m in ["quieto", "candil", "parar"] else (4.5 if q == "manto" else 6.5) * (2.0 if r == "30" else 1.0)      # a 30, cada fotograma dura el doble
		p.comprobar(v[0] <= tope, "tela", "%s %s, %s: %s tiembla %.3f mm por fotograma (tope %.2f)" % [id, r, m if donde == "" else donde, v[3], v[0], tope])
		if m == "andar": p.comprobar(v[2] > 3.0, "tela tiesa", "%s %s: %s solo se mueve %.2f mm por fotograma" % [id, r, q, v[2]])

## La ropa de la gente va grabada en sus gestos: se repasan todos los que se usan en la época
func gente(id: String) -> void:
	mundo.epocas.process_mode = Node.PROCESS_MODE_DISABLED
	var hechos := {}
	var peor := [0.0, ""]
	for g: Figurante in mundo.epocas.gente:
		if g.animal or g.hueso == null or g.anim == null: continue
		var clips := {}
		for a in g.actos: clips[g.elige(String(a[0]))] = true
		for a in g.ruta: if a.size() > 3: clips[g.elige(String(a[3]))] = true
		if g.ruta: clips[g.marcha] = true
		var b := []
		for i in g.hueso.get_bone_count():
			if String(g.hueso.get_bone_name(i)).get_slice("_", 0) in ["falda", "manto", "velo", "capa"]: b.append(i)
		if b.is_empty(): continue
		for n: String in clips:
			var clave := "%s/%s" % [g.datos.p, n]
			if n == "" or hechos.has(clave): continue
			hechos[clave] = true
			g.anim.play(n)
			var x := {}
			var v := {}
			var s := {}
			for f in 240:
				g.anim.advance(1.0 / 60.0)
				for i: int in b:
					var q := g.hueso.get_bone_pose_position(i)
					if x.has(i):
						var u: Vector3 = q - x[i]
						if v.has(i) and u.dot(v[i]) < 0.0: s[i] = s.get(i, 0.0) + minf(u.length(), v[i].length()) * 1000.0
						v[i] = u
					x[i] = q
			var m: float = 0.0 if s.is_empty() else s.values().max() / 240.0
			p.comprobar(m < 0.3, "tela de la gente", "%s %s: tiembla %.3f mm por fotograma" % [id, clave, m])
			if m > peor[0]: peor = [m, clave]
	print("TELA %s gente: %d gestos con falda o manto; el que más tiembla, %s, %.3f mm por fotograma" % [id, hechos.size(), peor[1], peor[0]])
	mundo.epocas.process_mode = Node.PROCESS_MODE_INHERIT

## Pasa segundos de juego con fotogramas de la duración pedida
func pasa(seg: float, ritmo: Array, gira := false) -> void:
	var j: Jugador = mundo.jugador
	var t := 0.0
	while t < seg:
		var k := randf_range(ritmo[0], ritmo[1])
		if ritmo[0] != ritmo[1]: k = snappedf(k, 0.5)
		Engine.time_scale = k * maxi(p.fps_fijo, 1) / 60.0
		# los pasos de física, siempre de 1/120 s, como al jugar: si se alargan con el fotograma, el cuerpo avanza a tirones que en el juego no hay
		Engine.physics_ticks_per_second = roundi(Engine.time_scale * 120.0)
		await p.cuadro()
		t += k / 60.0
		if gira: j.guion_mov = Vector3(sin(t * 2.2), 0, cos(t * 2.2))

func caso(j: Jugador, s: Vector3, m: String, ritmo: Array) -> Dictionary:
	seed(7)
	apunta = false
	mundo.linterna.visible = m == "candil"
	j.guion_mov = Vector3.ZERO
	j.guion_corre = m == "correr"
	j.colocar(s + Vector3(0, 0.02, 12 if m in ["andar", "correr", "parar"] else 0), 0.0)
	await pasa(3.0 if m in ["quieto", "candil"] else 0.5, ritmo)
	if m in ["andar", "correr", "parar"]:
		j.guion_mov = Vector3(0, 0, -1)
		await pasa(1.5, ritmo)
	if m == "parar":
		j.guion_mov = Vector3.ZERO
		await pasa(0.8, ritmo)
	_n = 0
	apunta = true
	await pasa(3.0, ritmo, m == "girar")
	apunta = false
	return resumen(m)

func _mira() -> void:
	if not apunta: return
	var n := _h.size()
	if _n == 0:
		for a in [_ant, _vel]: a.resize(n)
		for a in [_sum, _max, _rec]:
			a.resize(n)
			a.fill(0.0)
	for i in n:
		var x := sk.get_bone_global_pose(_h[i]).origin if _padre[i] < 0 else sk.get_bone_pose_position(_h[i])
		if _n > 0:
			var v := x - _ant[i]
			if v.length_squared() < 1e-12: continue      # la tela puede no calcularse en todos los fotogramas
			_rec[i] += v.length()
			if _n > 1 and v.dot(_vel[i]) < 0.0:
				var a := minf(v.length(), _vel[i].length()) * 1000.0
				_sum[i] += a
				_max[i] = maxf(_max[i], a)
			_vel[i] = v
		_ant[i] = x
	_n += 1

func resumen(_m: String) -> Dictionary:
	var r := {}
	for q in ["falda", "manto", "cuerpo"]:
		var me := 0.0
		var mx := 0.0
		var va := 0.0
		var quien := ""
		for i in _h.size():
			var nm := sk.get_bone_name(_h[i])
			if (nm.get_slice("_", 0) if _padre[i] >= 0 else "cuerpo") != q: continue
			if _sum[i] / _n > me:
				me = _sum[i] / _n
				quien = nm
			mx = maxf(mx, _max[i])
			va = maxf(va, _rec[i] / _n * 1000.0)
		if quien != "" : r[q] = [snappedf(me, 0.001), snappedf(mx, 0.01), snappedf(va, 0.01), quien]
	return r

## Con ventana: tela:fotos:EPOCA[:filtro]. Fotogramas seguidos del cuerpo, recortados, en cada luz, suavizado y calidad; los compara mira_tela.py
func fotos(id: String, filtro: String) -> void:
	if not await p.ir_a_epoca(id): return
	p.comprobar(true, "fotos", "")
	mundo.interfaz.raiz.visible = false
	var j: Jugador = mundo.jugador
	sk = j.animador.esqueleto
	var L := []
	for c in [3, 5]:
		for s in 3: L.append(["q%d_s%d" % [c, s], c, s, 0, false, "quieto", "60"])
	for h in 3:
		for luz in [false, true]: L.append(["h%d_%s" % [h, "candil" if luz else "sin"], 3, 1, h, luz, "quieto", "60"])
	for m in ["andar", "correr", "girar", "parar"]: L.append(["m_" + m, 3, 1, 0, false, m, "60"])
	for r in ["144", "irregular"]: L.append(["r_" + r, 3, 1, 0, false, "quieto", r])
	L.append(["primera", 3, 1, 0, true, "primera", "60"])
	for h in [0, 2]:      # con la luz de lado, que es cuando la ropa se da sombra a sí misma, y el cuerpo vuelto a cuatro sitios
		for g in 4: L.append(["g%d_%d" % [h, g], 3, 1, h, false, "quieto", "60"])
	for g in 8: L.append(["c2_%d" % g, 5, 1, 2, false, "quieto", "60"])      # de noche, al raso y de perfil, con la luna desde todos lados
	var suelto: Vector3 = mundo.epocas.libre(11.5, 9.5)
	for l: Array in L:
		if filtro != "" and not String(l[0]).match(filtro): continue
		if Ajustes.v.calidad != l[1]: Ajustes.poner("calidad", l[1])
		Ajustes.poner("suavizado", l[2])
		if Ajustes.v.hora != l[3]: Ajustes.poner("hora", l[3])
		mundo.linterna.visible = l[4]
		for lado: Array in [["frente", PI + 0.25], ["espalda", 0.6]]:
			seed(3)
			var m: String = l[5]
			j.primera = m == "primera"
			j.usar_guion = true
			j.guion_mov = Vector3.ZERO
			j.guion_corre = m == "correr"
			var vuelta: bool = l[0][0] == "g"
			var raso: bool = l[0][0] == "c"
			var sitio := tarima() + Vector3.UP * 0.02 if raso else suelto
			j.colocar(sitio, int(String(l[0]).right(1)) * PI * 0.5 if vuelta else 0.0, -0.1)
			j.dist = 1.9
			if raso: j.colocar(sitio, int(String(l[0]).right(1)) * PI * 0.25 - 1.3, -0.1)
			j.guinada = int(String(l[0]).right(1)) * PI * 0.25 if raso else PI * 0.5 if vuelta else lado[1] if m != "primera" else 0.0
			var rit: Array = RITMOS[l[6]]
			await pasa(1.8, rit)
			if m in ["andar", "correr", "parar"]:
				j.guion_mov = Vector3(0, 0, -1)
				await pasa(1.2, rit)
			if m == "parar":
				j.guion_mov = Vector3.ZERO
				await pasa(0.7, rit)
			for i in 10:
				await pasa(0.001, rit)
				if m == "girar": j.guion_mov = Vector3(sin(i * 0.3), 0, cos(i * 0.3)) 
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				var q: Vector3 = j.modelo.global_position + Vector3.UP * 1.2
				var o := Vector2i(j.camara.unproject_position(q) * Vector2(im.get_size()) / get_viewport().get_visible_rect().size) if m != "primera" else im.get_size() / 2
				var k := im.get_size().y * (4 if m != "primera" else 8) / 10
				im = im.get_region(Rect2i(clampi(o.x - k / 2, 0, im.get_size().x - k), clampi(o.y - k / 2, 0, im.get_size().y - k), k, k))
				im.convert(Image.FORMAT_RGB8)
				im.save_png("%s/%s.%s.%02d.png" % [p.salida, l[0], lado[0], i])
			if m == "primera" or vuelta or raso: break
	normal()
