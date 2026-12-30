class_name Sonido
extends Node
## Pasos con la resonancia propia de cada parte de la iglesia y ambiente exterior que entra por las puertas abiertas.
## datos/acustica.json trae lo calculado con trazado de rayos sobre el escaneo: cuánto sonido exterior llega a cada
## medio metro de suelo y cuánto resuena un paso dado allí. Las colas de los pasos van ya convolucionadas en sonido/colas.

const HORAS := ["tarde", "manana", "noche"]           # en el orden de Ajustes.v.hora
const COLA_DB := 6.0                         # las colas están referidas al directo a 1 m y el paso seco a 2 m
const CENTRO_DB := 3.0                       # lo que resta el reparto entre altavoces de los emisores 3D
const NADA := -80.0
const VOCES := 12

var mundo
var datos := {}
var bancos := {}                             # suelo -> tomas secas, de la más sorda a la más dura
var colas := {}                              # suelo -> zona -> colas, en el mismo orden que las tomas
var cantos := {}                             # especie -> tomas
var cantos_dentro := {}                      # especie -> las mismas tomas oídas desde el interior
var bolsas := {}
var recientes := {}
var pasos: Array[AudioStreamPlayer] = []
var turno := 0
var ambiente: Array[Dictionary] = []         # por hora: los bucles de fuera, de dentro y de cada puerta
var presencia := [0.0, 0.0, 0.0]
var niveles := {"fuera": 1.0, "lecho": 0.0, "puerta_O": 0.0, "puerta_N": 0.0, "puerta_NE": 0.0}
var pajaros: Array[Dictionary] = []
var espera := 2.0
var _mapas := {}
var _ancho := 0
var _alto := 0
var _x0 := 0.0
var _z0 := 0.0
var _celda := 1.0
var _primera := true
var _enc := 0.0                              # ENCIERRO: 0 al aire libre, 1 en una habitación cerrada que no está en la rejilla
var _t_enc := 0.0
var emisores: Array[Dictionary] = []         # los sonidos de la época a la que se ha viajado
var golpes: Array[Dictionary] = []           # herramientas: suenan cuando el gesto da en su sitio
var turno_golpe := 0
var hora_ep := "tarde"
var fichas := {}
const EPOCAS := "res://epocas/sonido/"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # el ambiente sigue en los menús: si no, su volumen se ajustaría a ciegas
	datos = JSON.parse_string(FileAccess.get_file_as_string("res://datos/acustica.json"))
	leer_rejilla()
	for s in ["madera", "piedra", "tierra", "grava", "hierba"]:
		bancos[s] = lista("res://sonido/pasos/%s_%%d" % s)
		colas[s] = {}
		for z in datos.colas.get(s, []): colas[s][z] = lista("res://sonido/colas/%s_%%d_%s" % [s, z])
	for e in datos.aves:
		cantos[e.n] = lista("res://sonido/cantos/%s_%%d" % e.n)
		cantos_dentro[e.n] = lista("res://sonido/cantos/%s_%%d_dentro" % e.n)
	for i in VOCES:
		var a := AudioStreamPlayer.new()
		a.bus = "Pasos"
		add_child(a)
		pasos.append(a)
	for h in HORAS:
		var v := {"fuera": altavoz("exterior_" + h), "lecho": altavoz("interior_" + h)}
		for p in datos.puertas:
			var a := emisor()
			a.stream = bucle("res://sonido/puerta_%s.ogg" % h)
			a.position = Vector3(p.x, p.y, p.z)
			v["puerta_" + p.n] = a
		ambiente.append(v)
	for i in 3:
		var d := AudioStreamPlayer.new()
		d.bus = "Ambiente"
		add_child(d)
		pajaros.append({"seco": emisor(), "puerta": emisor(), "dentro": d, "quedan": 0, "espera": 0.0, "pos": Vector3.ZERO, "vel": Vector3.ZERO, "ave": {}, "db": 0.0})
	# solo actúa si con todos los volúmenes al máximo coinciden varios golpes fuertes
	if AudioServer.get_bus_effect_count(0) == 0:
		var tope := AudioEffectHardLimiter.new()
		tope.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, tope)

## Con el juego en segundo plano y en pausa, silencio
func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT: process_mode = Node.PROCESS_MODE_PAUSABLE
	elif que == NOTIFICATION_APPLICATION_FOCUS_IN: process_mode = Node.PROCESS_MODE_ALWAYS

func bucle(r: String) -> AudioStream:
	if not ResourceLoader.exists(r): return null
	var s: AudioStream = load(r)
	if s is AudioStreamOggVorbis: s.loop = true
	return s

func altavoz(n: String) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.stream = bucle("res://sonido/%s.ogg" % n)
	a.bus = "Ambiente"
	a.volume_db = NADA
	add_child(a)
	return a

## Emisor con dirección pero sin atenuación propia: el nivel lo pone este guion
func emisor() -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.bus = "Ambiente"
	a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	a.attenuation_filter_cutoff_hz = 20500.0
	a.panning_strength = 1.4
	a.area_mask = 0
	a.max_db = 6.0
	a.volume_db = NADA
	add_child(a)
	return a

func lista(m: String) -> Array:
	var l := []
	for i in range(1, 40):
		var hay := false
		for e in [".wav", ".ogg"]:
			if ResourceLoader.exists((m % i) + e):
				l.append(load((m % i) + e))
				hay = true
				break
		if not hay: break
	return l

# ---------------------------------------------------------------- rejilla acústica

func leer_rejilla() -> void:
	var r: Dictionary = datos.rejilla
	_ancho = int(r.nx)
	_alto = int(r.nz)
	_x0 = r.x0
	_z0 = r.z0
	_celda = r.paso
	var tabla := PackedFloat32Array([0.0])
	for i in range(1, 256): tabla.append(pow(10.0, (i - 255) * r.db_por_unidad * 0.1))
	var b := Marshalls.base64_to_raw(r.datos)
	var n := _ancho * _alto
	for k in r.mapas.size():
		var m := PackedFloat32Array()
		m.resize(n)
		for i in n: m[i] = tabla[b[k * n + i]]
		_mapas[r.mapas[k]] = m

## Energía en un punto: 1 es la del campo abierto (sonido exterior) o la de una resonancia plena
func medida(mapa: String, p: Vector3) -> float:
	var u := clampf((p.x - _x0) / _celda, 0.0, _ancho - 1.001)
	var v := clampf((p.z - _z0) / _celda, 0.0, _alto - 1.001)
	var i := int(u)
	var k := int(v) * _ancho + i
	var m: PackedFloat32Array = _mapas[mapa]
	return lerpf(lerpf(m[k], m[k + 1], u - i), lerpf(m[k + _ancho], m[k + _ancho + 1], u - i), v - int(v))

func db(energia: float) -> float:
	return maxf(linear_to_db(energia) * 0.5, NADA) if energia > 0.0 else NADA

func oido() -> Vector3:
	var c := get_viewport().get_camera_3d()
	return c.global_position if c else mundo.jugador.global_position + Vector3.UP * 1.6

## La rejilla acústica es la de la iglesia de hoy: las casas, la torre o la habitación de los arcos de otras épocas no están en ella.
## Ahí se mira con rayos si hay techo y cuánto cierran las paredes. Hoy no cambia nada
func medir_encierro(o: Vector3) -> float:
	if mundo.epocas.actual == "hoy": return 0.0
	for n in datos.zonas:
		var c: Array = datos.zonas[n].caja
		if o.y < 9.0 and caja(o.x, o.z, c[0], c[1], c[2], c[3]) < 0.0: return 0.0
	var esp: PhysicsDirectSpaceState3D = mundo.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(o, o + Vector3.UP * 7.0, 1)
	if esp.intersect_ray(q).is_empty(): return 0.0
	var tapa := 0
	for i in 12:
		q.to = o + Vector3(cos(TAU * i / 12.0), 0.35 * (i % 2), sin(TAU * i / 12.0)) * 8.0
		if not esp.intersect_ray(q).is_empty(): tapa += 1
	return smoothstep(0.55, 1.0, tapa / 12.0)

## Lo que llega de fuera a un sitio cerrado, salvo que la fuente esté en la misma habitación
func directo(o: Vector3, p: Vector3) -> float:
	if _enc < 0.05: return niveles.fuera
	var q := PhysicsRayQueryParameters3D.create(o, p + Vector3.UP * 0.3, 1)
	return 1.0 if mundo.get_world_3d().direct_space_state.intersect_ray(q).is_empty() else niveles.fuera

## Reparto entre zonas vecinas: dentro de una manda ella y en el límite van a medias
func zonas(p: Vector3) -> Dictionary:
	var w := {}
	var t := 0.0
	for n in datos.zonas:
		var c: Array = datos.zonas[n].caja
		w[n] = exp(-2.0 * maxf(caja(p.x, p.z, c[0], c[1], c[2], c[3]), -1.0))
		t += w[n]
	for n in w: w[n] /= t
	return w

# ---------------------------------------------------------------- pasos

static func caja(x: float, z: float, x0: float, x1: float, z0: float, z1: float) -> float:
	return maxf(maxf(x0 - x, x - x1), maxf(z0 - z, z - z1))

static func recta(a: Vector2, b: Vector2, t: float) -> float:
	return a.y + (b.y - a.y) * (t - a.x) / (b.x - a.x)

## Distancia al borde de la tarima de madera, negativa encima de ella. Mismo contorno que usa la textura del suelo
static func tarima(x: float, z: float) -> float:
	var abside := Vector2((x + 0.44) / 2.42, (z + 10.1) / 2.22).length() * 2.3 - 2.3 if z < -10.1 else absf(x + 0.44) - 2.42 + 0.16 * clampf(z + 10.1, 0.0, 1.4)
	var d := maxf(abside, z + 8.72)
	d = minf(d, maxf(maxf(recta(Vector2(-8.7, -1.97), Vector2(-4.1, -1.80), z) - x, x - recta(Vector2(-8.7, 1.33), Vector2(-4.1, 1.50), z)), maxf(-8.8 - z, z + 1.2)))
	d = minf(d, maxf(maxf(recta(Vector2(-7.8, -1.47), Vector2(7.6, -1.86), x) - z, z - recta(Vector2(-7.7, 1.86), Vector2(7.7, 1.46), x)), maxf(-7.88 - x, x - 7.76)))
	d = minf(d, maxf(maxf(recta(Vector2(4.2, -1.47), Vector2(8.8, -1.30), z) - x, x - recta(Vector2(4.2, 1.83), Vector2(8.8, 2.0), z)), maxf(1.2 - z, z - 8.9)))
	for c in [[-0.3, 1.2, 8.42, 10.95], [-7.02, -4.02, -8.0, -4.97], [-4.1, -2.6, -7.1, -6.0], [-6.85, -4.6, -4.2, -2.05]]:
		d = minf(d, caja(x, z, c[0], c[1], c[2], c[3]))
	return maxf(d, 0.55 - Vector2(x + 7.1, z - 0.33).length())      # menos la basa redonda del brazo norte

func suelo(p: Vector3) -> String:
	if mundo.epocas.actual != "hoy": return suelo_epoca(p)
	if absf(p.y) < 1.2 and tarima(p.x, p.z) < 0.0: return "madera"
	if mundo.es_interior(p): return "piedra"
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 0.8, 1)
	var r: Dictionary = mundo.get_world_3d().direct_space_state.intersect_ray(q)
	if r and r.collider.name != "ColisionIglesia":
		if mundo.paisaje and mundo.paisaje.has_method("tipo_suelo"): return mundo.paisaje.tipo_suelo(p)
		return "tierra"
	# Dentro de la parcela: el recinto trasero es de tierra; el resto está pavimentado
	if p.x < -2.8 and p.x > -8.4 and p.z > 2.4 and p.z < 10.2: return "tierra"
	return "piedra"

## En el pasado no hay tarima: dentro, lo que diga la época; fuera, lo que se pise
func suelo_epoca(p: Vector3) -> String:
	if mundo.es_interior(p): return mundo.epocas.datos.get("suelo", "piedra")
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 0.8, 1)
	var r: Dictionary = mundo.get_world_3d().direct_space_state.intersect_ray(q)
	if r and r.collider.has_meta("obra"): return "piedra"
	var e = mundo.epocas.entorno_guion
	if e and e.has_method("tipo_suelo"):
		var t: String = e.tipo_suelo(p)
		if bancos.has(t): return t
	if r and r.collider == mundo.cuerpo_iglesia: return "tierra"
	return mundo.paisaje.tipo_suelo(p) if mundo.paisaje and mundo.paisaje.has_method("tipo_suelo") else "tierra"

## Bolsa barajada: no se repite una toma hasta haber sonado las demás, ni al volver a barajar. Al trotar, las más duras
func elegir(s: String, corre: bool) -> int:
	var clave := s + ("_trote" if corre else "")
	var b: Array = bolsas.get(clave, [])
	var u: Array = recientes.get_or_add(s, [])
	if b.is_empty():
		var n: int = bancos[s].size()
		b = range(int(n * 0.3), n) if corre else range(ceili(n * 0.85))
		b.shuffle()
		bolsas[clave] = b
	var i := b.size() - 1
	while i > 0 and b[i] in u: i -= 1
	var r: int = b[i]
	b.remove_at(i)
	u.append(r)
	if u.size() > 4: u.pop_front()
	return r

func paso(p: Vector3, v: float) -> void:
	var s := suelo(p)
	if bancos.get(s, []).is_empty(): return
	var i := elegir(s, v > 2.2)
	var o := oido()
	var capas: Array = [[bancos[s][i], clampf(linear_to_db(2.0 / maxf(o.distance_to(p), 0.5)), -40.0, 4.0)]]
	# Resonancia: la de las zonas próximas, según lo que el suelo la excita y lo que llega de ella al oído
	var viva := medida("res_suelo", p) * medida("res_oido", o)
	var aparte := _enc > 0.3 and viva < 0.02 # una habitación pequeña: la cola de la estancia noreste, más débil
	if aparte: viva = maxf(viva, 0.08 * _enc)
	var suyas: Dictionary = colas[s]
	if viva > 0.0005 and not suyas.is_empty():
		var w := {"ne": 1.0} if aparte else zonas(p)
		var suma := {}
		for n in w:
			var e: float = w[n] * minf(viva / datos.zonas[n].base, 1.0)
			var z: String = n if suyas.has(n) else "umbral"
			if suyas.has(z): suma[z] = suma.get(z, 0.0) + e
		for z in suma:
			if suma[z] > 0.01: capas.append([suyas[z][i], COLA_DB + db(suma[z])])
	if suyas.has("patio"):
		var c: Array = datos.recinto
		var e := smoothstep(0.6, -0.6, caja(p.x, p.z, c[0], c[1], c[2], c[3])) * (1.0 - medida("res_oido", o)) * (1.0 - _enc)
		if e > 0.01: capas.append([suyas.patio[i], COLA_DB + db(e)])
	# Seco y colas van en un solo flujo: arrancan en la misma muestra
	var a := pasos[turno]
	turno = (turno + 1) % VOCES
	var m := AudioStreamSynchronized.new()
	m.stream_count = capas.size()
	for k in capas.size():
		m.set_sync_stream(k, capas[k][0])
		m.set_sync_stream_volume(k, capas[k][1])
	a.stream = m
	a.volume_db = randf_range(-1.5, 1.5) + clampf(9.0 * log(maxf(v, 0.5) / 1.45) / log(10.0), -2.5, 3.5)
	a.pitch_scale = randf_range(0.96, 1.04)
	a.play()

# ---------------------------------------------------------------- ambiente

func _process(dt: float) -> void:
	var o := oido()
	var f := 1.0 if _primera else 1.0 - exp(-dt / 0.15)
	_t_enc -= dt
	if _t_enc <= 0.0:
		_t_enc = 0.25
		_enc = medir_encierro(o)
	for n in niveles:
		var m := medida(n, o)
		if _enc > 0.0: m = m * lerpf(1.0, 0.02, _enc) if n == "fuera" else (maxf(m, 0.03 * _enc) if n == "lecho" else m * (1.0 - _enc))
		niveles[n] = lerpf(niveles[n], m, f)
	for h in HORAS.size():
		presencia[h] = move_toward(presencia[h], 1.0 if h == int(Ajustes.v.hora) else 0.0, 1.0 if _primera else dt / 3.0)
		var v: Dictionary = ambiente[h]
		var suena: bool = presencia[h] > 0.0
		if suena != v.fuera.playing: arrancar(v, suena)
		if not suena: continue
		var g := db(sin(presencia[h] * PI * 0.5) ** 2)
		for n in v: v[n].volume_db = maxf(g + db(niveles[n]) + (CENTRO_DB if v[n] is AudioStreamPlayer3D else 0.0), NADA)
	_primera = false
	aves(dt, o)
	if not emisores.is_empty(): de_la_epoca(dt, o)

## Lo de fuera y lo de dentro salen del mismo programa: arrancan a la vez. Las puertas, cada una por un sitio distinto
func arrancar(v: Dictionary, suena: bool) -> void:
	AudioServer.lock()
	var t: float = randf() * v.fuera.stream.get_length() if v.fuera.stream else 0.0
	for n in v:
		if not suena: v[n].stop()
		elif v[n].stream:
			v[n].play(t)
			if v[n] is AudioStreamPlayer3D: t = fmod(t + 47.0, v[n].stream.get_length())
	AudioServer.unlock()

func aves(dt: float, o: Vector3) -> void:
	espera -= dt
	var hora := int(Ajustes.v.hora)
	for j in pajaros:
		if j.quedan <= 0 and not j.seco.playing and not j.dentro.playing:
			if espera < 0.0 and (hora == 1 or j != pajaros[2]):       # por la tarde cantan como mucho dos a la vez
				llega(j, o, hora)
				espera = randf_range(2.0, 7.0) if hora == 1 else randf_range(5.0, 15.0)
			continue
		j.pos += j.vel * dt
		var lejos := linear_to_db(maxf(o.distance_to(j.pos), 6.0) / 10.0)
		var base: float = j.db - lejos
		var k := "puerta_O"
		for n in ["puerta_N", "puerta_NE"]: if niveles[n] > niveles[k]: k = n
		for q in datos.puertas: if "puerta_" + q.n == k: j.puerta.position = Vector3(q.x, q.y, q.z)
		j.seco.position = j.pos
		j.seco.volume_db = maxf(base + CENTRO_DB + db(niveles.fuera), NADA)
		j.puerta.volume_db = maxf(base + CENTRO_DB + db(niveles[k]), NADA)
		j.dentro.volume_db = maxf(base + db(niveles.lecho), NADA)
		if j.seco.playing or j.dentro.playing or j.quedan <= 0: continue
		j.espera -= dt
		if j.espera > 0.0: continue
		j.quedan -= 1
		j.espera = randf_range(j.ave.pausa[0], j.ave.pausa[1])
		if j.bolsa.is_empty():
			j.bolsa = range(int(j.ave.tomas))
			j.bolsa.shuffle()
		var i: int = j.bolsa.pop_back()
		var tono := randf_range(0.985, 1.015)
		AudioServer.lock()
		for par in [["seco", cantos], ["puerta", cantos], ["dentro", cantos_dentro]]:
			var a = j[par[0]]
			a.stream = par[1][j.ave.n][i]
			a.pitch_scale = tono
			a.play()
		AudioServer.unlock()

## Un ave se posa cerca, canta unas cuantas frases y se calla
func llega(j: Dictionary, o: Vector3, hora: int) -> void:
	var cerca := Vector2(o.x, o.z).length() < 45.0
	var total := 0.0
	var puede := []
	for e in datos.aves:
		if hora >= e.turno.size() or e.turno[hora] <= 0 or e.sitio == "iglesia" and not cerca: continue
		if pajaros.any(func(q: Dictionary) -> bool: return q.ave.get("n", "") == e.n): continue
		puede.append(e)
		total += e.turno[hora]
	if puede.is_empty(): return
	var azar := randf() * total
	for e in puede:
		j.ave = e
		azar -= e.turno[hora]
		if azar < 0.0: break
	j.vel = Vector3.ZERO
	if j.ave.sitio == "iglesia":
		var t: Array = datos.tejados.pick_random()
		j.pos = Vector3(t[0], t[1], t[2])
	else:
		for intento in 8:
			var g := randf() * TAU
			var r := randf_range(18.0, 50.0)
			j.pos = Vector3(o.x + cos(g) * r, 0.0, o.z + sin(g) * r)
			if absf(j.pos.x) > 17.0 or absf(j.pos.z) > 19.0: break       # nunca dentro de la parcela de la iglesia
		var alto: float = mundo.paisaje.altura(j.pos.x, j.pos.z) if mundo.paisaje and mundo.paisaje.has_method("altura") else 0.0
		if not is_finite(alto): alto = 0.0
		match j.ave.sitio:
			"arbol": j.pos.y = alto + randf_range(2.5, 5.0)
			"campo": j.pos.y = alto + randf_range(0.3, 1.5)
			"vuelo":
				j.pos.y = alto + randf_range(9.0, 20.0)
				j.vel = Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)).normalized() * randf_range(3.0, 7.0)
	j.db = j.ave.db + randf_range(-3.0, 1.0)
	j.quedan = randi_range(int(j.ave.frases[0]), int(j.ave.frases[1]))
	j.espera = 0.0
	j.bolsa = []

# ---------------------------------------------------------------- épocas

func nivel_de(n: String) -> float:
	if fichas.is_empty():
		var d: Dictionary = Epocas.lee(EPOCAS + "epocas_sonidos.json")
		for s in d.get("sueltos", []) + d.get("bucles", []): fichas[s.n] = s
	return float(fichas.get(n, fichas.get(n.get_slice("_", 0), {"db": 0.0})).db)

func toma(n: String, sufijo := "") -> AudioStream:
	var r := EPOCAS + n + sufijo + ".ogg"
	return load(r) if ResourceLoader.exists(r) else null

func estereo() -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.bus = "Ambiente"
	a.volume_db = NADA
	add_child(a)
	return a

## Quita los sonidos de la época anterior y prepara los de esta: {n, pos, horas, [dentro], [cada]}
func poner_epoca(l: Array) -> void:
	for e in emisores + golpes:
		for k in ["seco", "puerta", "dentro", "sala"]:
			if e.get(k):
				e[k].stop()
				e[k].queue_free()
	emisores.clear()
	golpes.clear()
	for s in l:
		var n: String = s.n
		var tomas := 0
		if toma(n) == null:
			while toma("%s_%d" % [n, tomas + 1]): tomas += 1
			if tomas: n += "_1"
		var suyo := toma(n)      # se guarda: pedirlo otra vez podría fallar y dejaría el emisor sin sonido
		if suyo == null: continue
		var seguido: bool = not s.has("cada")
		var e := {"n": n, "db": float(s.get("db", nivel_de(s.n))), "base": String(s.n), "tomas": tomas, "directo": 1.0, "pos": Vector3(s.pos[0], s.pos[1], s.pos[2]), "horas": s.horas, "interior": s.get("dentro", false), "cada": s.get("cada", []), "v": 0.0,
			"espera": randf_range(8.0, 40.0), "seco": emisor(), "puerta": null, "dentro": null, "sala": null}
		if e.interior: e.sala = estereo()
		else:
			e.puerta = emisor()
			e.dentro = estereo()
		for par in [["seco", ""], ["puerta", ""], ["dentro", "_dentro"], ["sala", "_sala"]]:
			if e[par[0]] == null: continue
			var t := toma(n, par[1]) if par[1] else suyo
			if t is AudioStreamOggVorbis: t.loop = seguido
			e[par[0]].stream = t
		emisores.append(e)
	if l.is_empty(): return
	for i in 5: golpes.append({"seco": emisor(), "puerta": emisor(), "dentro": estereo()})

func hora_epoca(h: String) -> void:
	hora_ep = h

func puerta_mas_viva() -> String:
	var k := "puerta_O"
	for n in ["puerta_N", "puerta_NE"]: if niveles[n] > niveles[k]: k = n
	return k

func colocar_puerta(a: AudioStreamPlayer3D, k: String) -> void:
	for q in datos.puertas: if "puerta_" + q.n == k: a.position = Vector3(q.x, q.y, q.z)

func de_la_epoca(dt: float, o: Vector3) -> void:
	var k := puerta_mas_viva()
	for e in emisores:
		var lejos := o.distance_to(e.pos)
		var alcance := 95.0 if e.cada.is_empty() else 220.0
		var toca: bool = hora_ep in e.horas and lejos < alcance
		e.v = move_toward(e.v, 1.0 if toca else 0.0, dt / 1.5)
		var suena: bool = e.seco.playing
		if e.v <= 0.0:
			if suena: parar(e)
			continue
		if not suena:
			if not toca: continue
			if e.cada:
				e.espera -= dt
				if e.espera > 0.0: continue
				e.espera = randf_range(e.cada[0], e.cada[1])
				if e.tomas > 1: otra_toma(e)
			lanzar(e, 0.0 if e.cada else randf() * e.seco.stream.get_length())
		var g := db(e.v * e.v) + db(smoothstep(alcance, alcance * 0.6, lejos))
		var base: float = e.db - linear_to_db(maxf(lejos, 2.0) / 10.0) + g
		e.seco.position = e.pos
		e.directo = lerpf(e.directo, directo(o, e.pos), 1.0 - exp(-dt / 0.15))
		if e.interior:
			# la fuente está en la iglesia: por fuera llega poco y sin resonancia
			e.seco.volume_db = maxf(base + CENTRO_DB + db(lerpf(0.02, 1.0, mundo.dentro)), NADA)
			e.sala.volume_db = clampf(e.db + 20.0 + g + db(medida("res_oido", o) * mundo.dentro), NADA, 12.0)
		else:
			colocar_puerta(e.puerta, k)
			e.seco.volume_db = maxf(base + CENTRO_DB + db(e.directo), NADA)
			e.puerta.volume_db = maxf(base + CENTRO_DB + db(niveles[k]), NADA)
			e.dentro.volume_db = maxf(base + db(niveles.lecho), NADA)

func otra_toma(e: Dictionary) -> void:
	var i := "_%d" % randi_range(1, e.tomas)
	for par in [["seco", ""], ["puerta", ""], ["dentro", "_dentro"], ["sala", "_sala"]]:
		if e[par[0]] == null: continue
		var t := toma(e.base + i, par[1])
		if t == null and par[1] == "": return      # se queda con la que tenía
		if t is AudioStreamOggVorbis: t.loop = false
		e[par[0]].stream = t

func lanzar(e: Dictionary, desde := 0.0) -> void:
	AudioServer.lock()
	for k in ["seco", "puerta", "dentro", "sala"]:
		if e.get(k) and e[k].stream: e[k].play(desde)
	AudioServer.unlock()

func parar(e: Dictionary) -> void:
	for k in ["seco", "puerta", "dentro", "sala"]:
		if e.get(k): e[k].stop()

## Un golpe de azada o de cincel en p
func golpe(n: String, p: Vector3) -> void:
	if golpes.is_empty() or not fichas.has(n): return
	var o := oido()
	var i := str(randi_range(1, int(fichas[n].tomas)))
	var e := golpes[turno_golpe]
	turno_golpe = (turno_golpe + 1) % golpes.size()
	var base := nivel_de(n) - linear_to_db(maxf(o.distance_to(p), 2.0) / 10.0) + randf_range(-2.0, 1.0)
	var k := puerta_mas_viva()
	e.seco.position = p
	colocar_puerta(e.puerta, k)
	e.seco.stream = toma(n + "_" + i)
	e.puerta.stream = e.seco.stream
	e.dentro.stream = toma(n + "_" + i, "_dentro")
	e.seco.volume_db = maxf(base + CENTRO_DB + db(directo(o, p)), NADA)
	e.puerta.volume_db = maxf(base + CENTRO_DB + db(niveles[k]), NADA)
	e.dentro.volume_db = maxf(base + db(niveles.lecho), NADA)
	lanzar(e)
