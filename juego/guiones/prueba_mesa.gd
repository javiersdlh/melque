extends Node
## El secreto de la mesa, por los pasos y con las teclas de verdad. --prueba=mesa[:trozo[:trozo...]]; sin trozo, todos menos las fotos.
##   no      lo que no debe hacerla salir            sale1, sale3   sale en primera / tercera persona, a los cuatro lados; aviso, ficha, irse
##   fija    siempre el mismo sitio y giro, desde sitios, rumbos y vistas distintos, y quieta al andar; y la mesa entera, por la ventana
##   raros   esquinas, campo de visión, distancia de la cámara y tras un viaje
##   pausa   pausa y cambio de hora                  fichas         las de siempre se abren en su punto
##   viaje   viajar con ella delante (con --mesaviaje=c950 u otra; de fábrica, c950)
##   imagen  (con ventana) quieta no parpadea, el suelo queda igual que antes, fotos en marcha y lo que cuesta a la gráfica; --mesasuave=0|1|2 cambia el suavizado
##   textos  pista, solución, leyenda y nota         fotos          (con ventana) a la mitad, llena, varios ángulos y las dos vistas
##   lados   (con ventana) a la mitad y llena, desde los SITIOS de «fija»; --mesavista=1p|3p, una sola vista

const TROZOS := ["textos", "no", "fija", "raros", "sale1", "sale3", "pausa", "fichas", "viaje"]
var mundo
var S: Node3D
var P
var j: Jugador
var i: Interfaz

func argumento(n: String, d := "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % n): return a.substr(n.length() + 3)
	return d

func seguir(s: float) -> void:
	await P.esperar(maxi(roundi(s / maxf(get_process_delta_time(), 0.001)), 1))

func poner(x: float, z: float, g: float, c: float) -> void:
	j.colocar(Vector3(x, P.suelo_en(x, z, 1.2) + 0.03, z), g, c)
	await seguir(0.5)

func gesto(c := 1.2, quieto := 5.4, mover := false, luego := -0.15) -> void:
	j.cabeceo = c
	await seguir(0.3)
	await P.pulsar("linterna")
	await seguir(1.2)
	await P.pulsar("linterna")
	j.cabeceo = luego
	if mover:
		j.usar_guion = true
		j.guion_mov = Vector3(0, 0, 0.5)
		await seguir(1.5)
		j.guion_mov = Vector3.ZERO
	await seguir(quieto)

func fuera() -> void:
	if S.mesa: S.quitar()
	S.olvidar()
	mundo.linterna.visible = false

func probar(p, par: PackedStringArray) -> void:
	P = p
	process_mode = Node.PROCESS_MODE_ALWAYS
	j = mundo.jugador
	i = mundo.interfaz
	for n in mundo.get_children(): if n.get_script() and n.get_script().resource_path.ends_with("secreto_mesa.gd"): S = n
	if not P.comprobar(S != null, "mesa", "no está el guion"): return
	j.controlable = true
	P.esp = P.espacio()
	Ajustes.poner("hora", 2)
	await seguir(1.0)
	for t: String in (par.slice(1) if par.size() > 1 else PackedStringArray(TROZOS)):
		if not P.comprobar(has_method("t_" + t), "mesa", "no existe el trozo " + t): continue
		P.accion = "mesa:" + t
		var vistos: Array = Ajustes.vistos.duplicate()
		await call("t_" + t)
		fuera()
		j.usar_guion = false
		Ajustes.vistos.assign(vistos)
		await seguir(0.5)
		P.comprobar(S.mesa == null and S.get_child_count() == 0, "fuga", "tras %s quedan %d nodos del secreto" % [t, S.get_child_count()])

func t_textos() -> void:
	P.comprobar(S.PISTA is String and S.PISTA.length() > 20, "textos", "pista")
	P.comprobar(S.SOLUCION is Array and S.SOLUCION.size() >= 5 and S.SOLUCION.all(func(x) -> bool: return x is String and x != ""), "textos", "solución")
	P.comprobar(S.TEXTO.begins_with("Cuentan que") and "túneles" in S.TEXTO and not "Tariq" in S.TEXTO and not "Táriq" in S.TEXTO, "textos", "leyenda")
	P.comprobar(S.TEXTO.count("Montalbán") == 1 and S.TEXTO.count("bajo tierra") == 1 and S.TEXTO.count("túneles") == 1, "textos", "la leyenda repite el túnel")
	P.comprobar("Salomón" in S.PISTA and "la mesa de Salomón" in S.SOLUCION[5] and "altar" in S.SOLUCION[5], "textos", "no se dice qué mesa es o dónde mirar")
	P.comprobar(S.DUDAS.begins_with("Es una leyenda: no hay prueba de que la mesa estuviera en Melque ni de que existan esos túneles."), "textos", "nota")
	for palabra in ["apag", "segundos", "cúpula"]: P.comprobar(not palabra in S.PISTA, "textos", "la pista descubre: " + palabra)

func t_no() -> void:
	var antes: int = S.apariciones
	for c in [["de día", 0, 0.0, 0.3, 1.2, 7.4, false], ["sin alumbrar la cúpula", 2, 0.0, 0.3, 0.0, 7.4, false], ["fuera del crucero", 2, 0.0, 5.5, 1.2, 7.4, false], ["sin esperar", 2, 0.0, 0.3, 1.2, 4.0, false], ["andando", 2, 0.0, 0.3, 1.2, 6.8, true]]:
		Ajustes.poner("hora", c[1])
		await poner(c[2], c[3], 0.0, 0.0)
		await gesto(c[4], c[5], c[6])
		P.comprobar(S.mesa == null and S.apariciones == antes, "mesa", "ha salido " + c[0])
		fuera()
		j.usar_guion = false
	Ajustes.poner("hora", 2)

func t_sale1() -> void: await sale(true)
func t_sale3() -> void: await sale(false)

func sale(primera: bool) -> void:
	var vistos: int = Ajustes.vistos.size()
	for k in 4:
		j.primera = primera
		await poner([0.0, 0.8, -0.6, 0.2][k], [0.3, 0.2, -0.5, 0.9][k], k * PI * 0.5, 0.0)
		var nombre := "%s_%d" % ["1p" if primera else "3p", k]
		var antes: int = S.apariciones
		var choca := choques()
		await gesto(1.2, 5.4)
		if not P.comprobar(S.mesa != null and S.apariciones == antes + 1, "mesa", "no sale en %s, paso %d" % [nombre, S.paso]):
			fuera()
			continue
		var m: Vector3 = S.mesa.global_position
		var v: Vector3 = S.VENTANA
		print("MALLA %s mesa en (%.2f, %.2f, %.2f), ventana en (%.2f, %.2f, %.2f), a %.2f m" % [nombre, m.x, m.y, m.z, v.x, v.y, v.z, S.distancia()])
		P.comprobar(absf(v.y - m.y - S.HONDO) < 0.01 and absf(v.y - j.global_position.y) < 0.2, "hondura", nombre)
		P.comprobar(S.mesa.global_basis.x.dot(S.HACIA_CASTILLO.normalized()) > 0.999, "rumbo", "%s" % S.mesa.global_basis.x)
		mirar(primera)
		await seguir(5.0)
		P.comprobar(S.mesa and i.aviso.visible and S.TITULO in i.aviso.text, "aviso", nombre + ": " + i.aviso.text)
		P.comprobar(choques() == choca, "suelo", "el suelo o sus choques cambian")
		await P.foto("mesa_" + nombre)
		if k == 0:
			await P.pulsar("usar")
			await P.esperar(4)
			P.comprobar(i.estado == "ficha" and get_tree().paused, "ficha", "no se abre: " + i.estado)
			await P.esperar(20)
			await P.foto("ficha_" + nombre)
			P.comprobar(i.pagina.get_global_rect().end.y <= i.raiz.size.y and i.pagina.get_global_rect().position.y >= 0.0, "ficha", "no cabe: %s" % i.pagina.get_global_rect())
			await P.pulsar("usar" if primera else "pausa")
			await P.esperar(4)
			P.comprobar(i.estado == "" and not get_tree().paused and j.controlable, "ficha", "no se cierra: " + i.estado)
			P.comprobar(S.mesa != null, "mesa", "se pierde al cerrar la ficha")
			# de espaldas, la tecla abre la ficha del cimborrio, no esta
			var g0: float = j.guinada
			var c0: float = j.cabeceo
			j.guinada = atan2(-(m.x - j.global_position.x), -(m.z - j.global_position.z)) + PI
			j.cabeceo = -0.1
			await seguir(0.5)
			P.comprobar(S.mesa != null and i.aviso.visible and not S.TITULO in i.aviso.text, "de espaldas", "aviso: " + i.aviso.text)
			await P.pulsar("usar")
			await P.esperar(4)
			var tit: Array = i.pagina.find_children("*", "Label", true, false) if i.pagina else []
			P.comprobar(i.estado == "ficha" and tit.size() > 0 and tit[0].text != S.TITULO, "de espaldas", "no abre la del punto: " + i.estado)
			if i.estado == "ficha": await P.pulsar("usar")
			await P.esperar(4)
			Ajustes.vistos.resize(vistos)      # la del cimborrio sí se apunta
			j.guinada = g0
			j.cabeceo = c0
			await seguir(0.6)
			P.comprobar(S.TITULO in i.aviso.text, "de espaldas", "no vuelve el aviso de la mesa: " + i.aviso.text)
			# cambiar de vista con ella abierta: sigue a la vista
			await P.pulsar("vista")
			mirar(not primera)
			await seguir(2.0)
			P.comprobar(S.TITULO in i.aviso.text, "vista", "al cambiar de vista desde %s se pierde: ventana %s, cruce %s" % [nombre, S.VENTANA, S.cruce()])
			await P.foto("cambia_" + nombre)
			await P.pulsar("vista")
		elif k == 1:      # encender la linterna la cierra
			await P.pulsar("linterna")
			await seguir(2.4)
			P.comprobar(S.mesa == null, "mesa", "no se va al encender la linterna")
			await P.pulsar("linterna")
		elif k == 2:      # pasar andando por encima: ni frena ni cae
			var o := j.global_position
			var hacia: Vector3 = Vector3(v.x - o.x, 0, v.z - o.z).normalized()
			j.usar_guion = true
			j.guion_mov = hacia if primera else -hacia
			var bajo := 0.0
			for q in 8:
				await seguir(0.24)
				bajo = maxf(bajo, o.y - j.global_position.y)
			if primera: P.comprobar(j.global_position.distance_to(o) > 2.0 and bajo < 0.15, "choque", "avanza %.2f m, baja %.2f" % [j.global_position.distance_to(o), bajo])
			var t := 0.0
			while S.mesa and t < 9.0:
				await seguir(0.5)
				t += 0.5
			j.guion_mov = Vector3.ZERO
			j.usar_guion = false
			P.comprobar(S.mesa == null and S.vida < 27.0, "mesa", "no se va al alejarse: %.1f m" % o.distance_to(j.global_position))
		else:      # sola, a los 30 s
			await seguir(30.0 - S.vida + 0.3)
			P.comprobar(S.mesa == null, "mesa", "dura más de 30 s")
		fuera()
		await seguir(0.3)
	P.comprobar(Ajustes.vistos.size() == vistos, "vistos", "suma en Puntos vistos")

const SITIOS := [["centro", 0.0, 0.0], ["encima", 0.8, -1.5], ["pies_der", 1.7, 1.7], ["pies_izq", -1.7, 1.7], ["altar_der", 1.7, -1.7], ["altar_izq", -1.7, -1.7], ["izq", -1.7, 0.0], ["der", 1.7, -0.4]]

## Desde un sitio cualquiera: se alumbra la cúpula mirando hacia su centro y se espera mirando a donde se diga
func gesto_en(x: float, z: float, giro: float, quieto := 5.4) -> void:
	await poner(x, z, atan2(x, z), 0.0)
	await gesto(1.2 if Vector2(x, z).length() < 1.0 else 1.3, 0.0)
	j.guinada = giro
	await seguir(quieto)

## Vuelve la cámara hacia la mesa; en tercera persona, algo a su izquierda, para que quede a la derecha del cuerpo
func mirar(primera: bool) -> void:
	var d: Vector3 = S.MESA - j.global_position
	var l := Vector2(d.x, d.z).length()
	if l > 0.3: j.guinada = atan2(-d.x, -d.z) + (0.0 if primera else 0.35)
	j.cabeceo = clampf(-atan2(1.62 + S.HONDO - 0.5, l), -1.3, -0.4) if primera else clampf(-atan2(2.4 + S.HONDO - 0.5, l + 2.4), -0.8, -0.4)

func donde() -> Array:
	var r := [S.VENTANA, S.luz.global_position]
	for n: Node3D in [S.mesa] + S.mesa.get_children(): r.append(n.global_transform)
	for m: ShaderMaterial in S.materiales: r.append(m.get_shader_parameter("centro"))
	return r

## Lo mismo que ventana.gdshaderinc, abierta del todo y sin contar los pies: lo transparente que está el suelo entre el ojo y un punto de abajo
func transparente(ojo: Vector3, p: Vector3) -> float:
	var c := ojo.lerp(p, (ojo.y - S.VENTANA.y) / (ojo.y - p.y)) - S.VENTANA as Vector3
	var a := atan2(c.z, c.x)
	var r := Vector2(c.x, c.z).length() + 0.05 * sin(a * 3.0 + 1.0) + 0.035 * sin(a * 5.0 + 4.0)
	return smoothstep(0.25, 1.0, 1.0 - smoothstep(0.72, 1.0, r / S.RADIO_VENTANA))

## Parte de la mesa que tapa el cuerpo de quien visita, en tercera persona: un cilindro de 0,25 m de radio y 1,8 de alto
func tapada(puntos: PackedVector3Array) -> float:
	var ojo: Vector3 = j.camara.global_position
	var n := 0
	for q in range(0, puntos.size(), 7):
		var p: Vector3 = S.mesa.global_transform * puntos[q]
		for e in 40:
			var c := ojo.lerp(p, e / 40.0) - j.global_position
			if c.y > 0.0 and c.y < 1.8 and Vector2(c.x, c.z).length() < 0.25:
				n += 1
				break
	return n / ceilf(puntos.size() / 7.0)

func t_fija() -> void:
	var puntos: PackedVector3Array = (load(S.MALLA) as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var primero := []
	var giro := 0.4
	for primera: bool in [true, false]:
		for s: Array in SITIOS:
			var n: String = ("1p " if primera else "3p ") + s[0]
			j.primera = primera
			giro += 2.1      # cada vez, mirando a un lado distinto
			await gesto_en(s[1], s[2], giro)
			if not P.comprobar(S.mesa != null, "fija", "no sale: " + n):
				fuera()
				continue
			var d := donde()
			if primero.is_empty(): primero = d
			P.comprobar(d == primero, "fija", "sale en otro sitio: %s, %s" % [n, d])
			mirar(primera)
			await seguir(5.0)
			var ojo: Vector3 = j.camara.global_position
			var peor := 1.0
			var fuera_de_pantalla := 0
			for q in range(0, puntos.size(), 7):
				var p: Vector3 = S.mesa.global_transform * puntos[q]
				peor = minf(peor, transparente(ojo, p))
				if not j.camara.is_position_in_frustum(p): fuera_de_pantalla += 1
			print("MESA %s: lo que peor se ve de la mesa, %.2f; fuera de pantalla %d; ojo %s; se lee %s" % [n, peor, fuera_de_pantalla, ojo, S.se_puede_leer()])
			P.comprobar(peor > 0.5, "entera", "%s: el borde de la ventana tapa la mesa, %.2f" % [n, peor])
			P.comprobar(fuera_de_pantalla == 0, "entera", "%s: %d puntos fuera de la pantalla" % [n, fuera_de_pantalla])
			P.comprobar(S.se_puede_leer(), "aviso", "no se puede leer: " + n)
			if not primera:
				var t := tapada(puntos)
				if s[0] == "centro":      # lo primero que se ve: en el centro y mirando al altar
					j.guinada = 0.0
					await seguir(0.5)
					t = maxf(t, tapada(puntos))
					P.comprobar(t < 0.1, "entera", "desde el centro, mirando al altar, el cuerpo tapa la mesa: %.2f" % t)
				# muy cerca, el cuerpo la puede tapar en parte según a dónde se mire: tiene que bastar con girar un poco la vista
				var g := j.guinada
				for a: float in [0.3, -0.7, 0.6, -1.0]:
					if t < 0.1 and S.se_puede_leer(): break
					j.guinada = g + a
					await seguir(1.0)
					t = tapada(puntos)
				print("MESA %s: el cuerpo tapa %.2f, girando la vista %.2f" % [n, t, j.guinada - g])
				# de pie justo encima, los zapatos y las piernas tapan siempre un trozo
				P.comprobar(t < (0.25 if s[0] == "encima" else 0.1) and S.se_puede_leer(), "entera", "%s: el cuerpo tapa la mesa, %.2f" % [n, t])
			j.usar_guion = true
			for a in 4:
				j.guinada += 1.3
				j.guion_mov = Vector3(0, 0, -0.5).rotated(Vector3.UP, a * PI * 0.5)
				await seguir(0.6)
				if P.comprobar(S.mesa != null, "fija", "se va al andar: " + n): P.comprobar(donde() == primero, "fija", "se mueve al andar: " + n)
				else: break
			j.guion_mov = Vector3.ZERO
			j.usar_guion = false
			fuera()
			await seguir(0.2)

	# al rodearla, a 2,5 m del centro de la ventana, donde los muros dejan estar
	var esp := mundo.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	for a in 16:
		var ojo: Vector3 = S.VENTANA + Vector3(cos(a * PI / 8.0) * 2.5, 1.62, sin(a * PI / 8.0) * 2.5)
		if not esp.intersect_ray(PhysicsRayQueryParameters3D.create(S.VENTANA + Vector3.UP * 1.0, ojo + Vector3.DOWN * 0.62, 1, [j.get_rid()])).is_empty(): continue
		var peor := 1.0
		for q in range(0, puntos.size(), 7): peor = minf(peor, transparente(ojo, Transform3D(Basis(Vector3.UP, atan2(-S.HACIA_CASTILLO.z, S.HACIA_CASTILLO.x)), S.MESA) * puntos[q]))
		print("MESA alrededor, %d grados: %.2f" % [a * 22.5, peor])
		P.comprobar(peor > 0.5, "entera", "al rodearla, a %d grados: %.2f" % [a * 22.5, peor])

## Casos raros: justo en las esquinas de RADIO, con el campo de visión más corto y más largo, con la cámara lejos y cerca, tras viajar
## a otra época y volver, y mirando a la espalda: siempre en el mismo sitio y entera por la ventana
func t_raros() -> void:
	var puntos: PackedVector3Array = (load(S.MALLA) as Mesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var primero := []
	var campo: float = Ajustes.v.campo
	var dist: float = j.dist
	for c: Array in [["campo50", 0.0, 0.0, true, 50.0, 2.9], ["campo95", 1.75, 1.75, true, 95.0, 2.9], ["lejos", 0.0, 0.0, false, 70.0, 6.0], ["pegada", 0.0, 0.3, false, 70.0, 1.2],
			["esquina_lejos", -1.75, 1.75, false, 95.0, 6.0], ["esquina_corta", -1.75, 1.75, true, 50.0, 2.9], ["vuelta", 0.0, 0.0, true, 70.0, 2.9]]:
		if c[0] == "vuelta":
			await P.ir_a_epoca("c950")
			await P.esperar(5)
			await P.ir_a_epoca("hoy")
			await P.esperar(5)
			j.controlable = true
			Ajustes.poner("hora", 2)
		j.primera = c[3]
		Ajustes.poner("campo", c[4])
		j.dist = c[5]
		await gesto_en(c[1], c[2], PI)      # de espaldas al altar
		if not P.comprobar(S.mesa != null, "raros", "no sale: " + c[0]):
			fuera()
			continue
		var d := donde()
		if primero.is_empty(): primero = d
		P.comprobar(d == primero, "raros", "sale en otro sitio: " + c[0])
		mirar(c[3])
		await seguir(5.0)
		var peor := 1.0
		for q in range(0, puntos.size(), 7): peor = minf(peor, transparente(j.camara.global_position, S.mesa.global_transform * puntos[q]))
		print("MESA raro %s: %.2f, ojo %s, se lee %s, el cuerpo tapa %.2f" % [c[0], peor, j.camara.global_position, S.se_puede_leer(), 0.0 if c[3] else tapada(puntos)])
		P.comprobar(peor > 0.5 and S.se_puede_leer(), "raros", "%s: %.2f, se lee %s" % [c[0], peor, S.se_puede_leer()])
		P.comprobar(donde() == primero, "raros", "se ha movido: " + c[0])
		await P.foto("r_" + c[0])
		fuera()
		await seguir(0.3)
	Ajustes.poner("campo", campo)
	j.dist = dist
func t_lados() -> void:
	for primera: bool in ([true, false] if argumento("mesavista") == "" else [argumento("mesavista") == "1p"]):
		for s: Array in SITIOS:
			var n: String = "l_%s_%s" % ["1p" if primera else "3p", s[0]]
			j.primera = primera
			await gesto_en(s[1], s[2], 0.0, 4.6)
			if s[0] == "centro": j.cabeceo = -0.7 if primera else -0.45      # tal cual, mirando al altar
			else: mirar(primera)
			var t := 0.0
			while S.mesa == null and t < 3.0:
				await seguir(0.1)
				t += 0.1
			if not P.comprobar(S.mesa != null, "mesa", "no sale: " + n): continue
			while S.presencia < 0.5: await P.esperar(1)
			await P.foto(n + "_mitad")
			await seguir(3.5)
			await P.foto(n + "_llena")
			fuera()
			await seguir(0.3)

## El suelo del crucero, tocado en una rejilla: igual antes que durante
func choques() -> Array:
	var r := []
	var esp := mundo.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	for x in range(-8, 9):
		for z in range(-8, 9):
			var o := Vector3(x * 0.27, 1.0, z * 0.27)
			var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + Vector3.DOWN * 4.0, 1, [j.get_rid()]))
			r.append(snappedf(h.position.y, 0.0001) if h else 99.0)
	return r

func t_pausa() -> void:
	j.primera = true
	await poner(0.0, 0.3, 0.0, 0.0)
	await gesto()
	await seguir(3.0)
	await P.pulsar("pausa")
	P.comprobar(i.estado == "pausa", "pausa", "no se abre")
	var v: float = S.vida
	await seguir(1.0)
	P.comprobar(S.mesa != null and S.vida == v, "pausa", "el tiempo sigue corriendo")
	Ajustes.poner("hora", 0)
	await P.pulsar("pausa")
	await P.esperar(4)
	P.comprobar(S.mesa == null and i.estado == "", "mesa", "sigue ahí de día")
	Ajustes.poner("hora", 2)

## Cada ficha de siempre se abre con su tecla en su punto, también la del cimborrio, que está en el sitio del secreto
func t_fichas() -> void:
	for q in mundo.puntos.size():
		mundo.ir_a(q)
		await seguir(0.4)
		P.comprobar(i.cercano >= 0, "fichas", "no se ofrece " + mundo.puntos[q].id)
		await P.pulsar("usar")
		await P.esperar(3)
		if not P.comprobar(i.estado == "ficha", "fichas", "no se abre " + mundo.puntos[q].id): continue
		var titulo: Label = i.pagina.find_children("*", "Label", true, false)[0]
		P.comprobar(titulo.text != S.TITULO, "fichas", "sale la de la mesa en " + mundo.puntos[q].id)
		await P.pulsar("usar")
		await P.esperar(3)
	P.comprobar(Ajustes.vistos.size() >= mundo.puntos.size(), "vistos", "%d de %d" % [Ajustes.vistos.size(), mundo.puntos.size()])

func t_viaje() -> void:
	j.primera = true
	await poner(0.0, 0.3, 0.0, 0.0)
	await gesto()
	P.comprobar(S.mesa != null, "mesa", "no sale antes de viajar")
	await P.ir_a_epoca(argumento("mesaviaje", "c950"))
	await P.esperar(5)
	P.comprobar(S.mesa == null, "mesa", "viaja con el jugador")
	j.controlable = true
	var antes: int = S.apariciones
	await poner(0.0, 0.3, 0.0, 0.0)
	await gesto()
	P.comprobar(S.apariciones == antes, "mesa", "sale en otra época")

func t_fotos() -> void:
	for primera in ([true, false] if argumento("mesavista") == "" else [argumento("mesavista") == "1p"]):
		var n := "1p" if primera else "3p"
		j.primera = primera
		await poner(0.0, 0.3, 0.0, 0.0)
		await P.foto("f_%s_antes" % n)
		await gesto(1.2, 4.6, false, -0.7 if primera else -0.45)
		var largo := 0
		var t := Time.get_ticks_usec()
		for c in 16:
			await P.esperar(1)
			var a := Time.get_ticks_usec()
			if c > 2: largo = maxi(largo, a - t)
			t = a
		print("MALLA %s cuadro más largo al salir: %.1f ms" % [n, largo / 1000.0])
		for k in 3:
			while S.mesa and S.presencia < [0.3, 0.5, 0.75][k]: await P.esperar(1)
			await P.foto("f_%s_sale_%d" % [n, k])
		await seguir(3.0)
		if not P.comprobar(S.mesa != null, "mesa", "no sale para las fotos " + n): continue
		await P.foto("f_%s_llena" % n)
		var c0: float = j.cabeceo
		j.cabeceo = -0.05
		await seguir(0.6)
		await P.foto("f_%s_al_frente" % n)
		j.cabeceo = c0
		var o := j.global_position
		for d in [["izq", Vector3(-0.3, 0, 0), 0.0], ["der", Vector3(0.3, 0, 0), 0.0], ["cerca", Vector3(0, 0, -0.8), -0.25], ["lado", Vector3(1.3, 0, -1.0), 0.0], ["enfrente", Vector3(0, 0, -3.4), 0.0]]:
			var q: Vector3 = o + d[1]
			var m: Vector3 = S.VENTANA
			var g: float = atan2(-(m.x - q.x), -(m.z - q.z)) if d[0] in ["lado", "enfrente"] else 0.0
			j.colocar(q, g, c0 + d[2])
			await seguir(1.3)
			print("MALLA %s %s ventana %s cruce %s" % [n, d[0], S.VENTANA, S.cruce()])
			await P.foto("f_%s_%s" % [n, d[0]])
		j.colocar(o, 0.0, c0)
		await seguir(1.0)
		S.vida = 28.0
		while S.mesa and S.presencia > 0.5: await P.esperar(1)
		await P.foto("f_%s_se_cierra" % n)
		await seguir(1.6)
		P.comprobar(S.mesa == null, "mesa", "no se cierra")
		await P.foto("f_%s_despues" % n)
		fuera()

func medida(n: int) -> float:
	var vp := mundo.get_viewport().get_viewport_rid() as RID
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await P.esperar(5)
	var l := []
	for q in n:
		await P.esperar(1)
		l.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	l.sort()
	return l[n / 2]

func t_imagen() -> void:
	if argumento("mesasuave") != "": Ajustes.poner("suavizado", int(argumento("mesasuave")))
	j.primera = true
	await poner(0.0, 0.3, 0.0, -0.7)
	await seguir(6.0)
	var antes: Image = await P.foto("i_antes")
	var g0: float = await medida(40)
	var base := diferencia(antes, await P.foto("i_antes2"))
	await gesto(1.2, 4.8, false, -0.7)
	await seguir(6.0)
	if not P.comprobar(S.mesa != null, "imagen", "no sale"): return
	var g1: float = await medida(40)
	print("MALLA gráfica: cerrada %.2f ms, abierta %.2f ms" % [g0, g1])
	var a: Image = await P.foto("i_abierta")
	var peor := 0.0
	for q in 6:
		await P.esperar(1)
		var b: Image = await P.foto("i_quieta")
		peor = maxf(peor, diferencia(a, b))
		a = b
	print("MALLA de un cuadro a otro, quieta: %.5f; el suelo solo: %.5f" % [peor, base])
	P.comprobar(peor < 0.004, "imagen", "parpadea: %.5f" % peor)
	j.usar_guion = true
	j.guion_mov = Vector3(0.7, 0, 0)
	await seguir(0.5)
	for q in 2:
		await P.foto("i_andando_%d" % q)
		await P.esperar(4)
	j.guion_mov = Vector3.ZERO
	j.usar_guion = false
	await poner(0.0, 0.3, 0.0, -0.7)
	S.vida = 28.0
	await seguir(9.0)
	P.comprobar(S.mesa == null, "imagen", "no se cierra")
	var d := diferencia(antes, await P.foto("i_despues"))
	print("MALLA antes y después: %.5f" % d)
	P.comprobar(d < 0.006, "imagen", "el suelo no queda igual: %.5f" % d)

## Diferencia media de luz en el suelo de delante
func diferencia(a: Image, b: Image) -> float:
	var r := Rect2i(a.get_width() / 5, a.get_height() * 3 / 10, a.get_width() * 3 / 5, a.get_height() / 2)
	var x := a.get_region(r)
	var y := b.get_region(r)
	x.resize(192, 90, Image.INTERPOLATE_BILINEAR)
	y.resize(192, 90, Image.INTERPOLATE_BILINEAR)
	var s := 0.0
	for v in 90: for h in 192: s += absf(x.get_pixel(h, v).get_luminance() - y.get_pixel(h, v).get_luminance())
	return s / (90 * 192)
