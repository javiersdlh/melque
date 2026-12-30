extends Node
## Batería de pruebas automáticas, versión 2. prueba_total.ps1 las pasa todas y resume el resultado.
##
##   Godot --path juego [opciones] -- --prueba=MODO [--salida=CARPETA] [--traza=ARCHIVO.csv]
##   Melque.exe [opciones] -- --prueba=MODO ...      (--ventana=ANCHOxALTO@X,Y la saca de la pantalla completa)
##
## Con ventana:
##   capturas                      los puntos de interés, en primera y tercera persona
##   capturas:tarde,manana         lo mismo con cada luz, en una subcarpeta por hora y sin marcas
##   vista:x,y,z,guiñada,cabeceo,nombre[,3p][;vista:...]
##   resoluciones                  la lista «Resolución»: qué ofrece, tamaño dibujado, calidades, ajuste antiguo y ventana
##   interfaz[:menus,fichas,teclas,calidades,hora,linterna,letreros,secreto,fotos]   entera o por partes, que no dependen unas de otras
##   tirones:hora                  sin --fixed-fps: cuánto se para el juego al pasar el momento del día y al ocultar los letreros
##   paseo | rendimiento[:puntos,peores,sondeo,calidades,paseo]
## Sin ventana (--headless --fixed-fps 60: va lo más deprisa que puede y siempre igual):
##   recorrido[:dentro,fuera,puntos,rampa,explanada,vuelta,junta,limite,presas,cuestas,visita]
##   azar:semilla[:minutos][:edificio]       azar:semilla/episodio repite solo ese episodio
##   bordes:parte:partes[:edificio]          bordes:iN repite solo el punto N
##   limite:parte:partes | obstaculos:parte:partes | suelo:parte:partes     (limite y obstaculos, también iN)
##   empuje:x,y,z,rumbo,corre,segundos[,foto][;...][:edificio]
##   epocas                        viaja varias veces entre todas y mira errores, memoria y dónde queda el personaje
## --calidad=0..3 la hace con esa calidad (de fábrica, 3); 5 es Ultra. --ajuste=clave:valor[,clave:valor] cambia otros ajustes.
## Con --epoca=a770|b820|c950|d1200|e1911 la prueba se hace en esa época: recorrido, azar, bordes, obstaculos, suelo, capturas, rendimiento.
##   fichas                        (con --epoca) presas, cerca y foso enseñan su ficha al mirarlos
##   rayos:x,y,z,x,y,z[;...]       con qué choca cada rayo: para colocar cosas
##   memoria[:vueltas[:épocas]]    viajes de ida y vuelta: qué memoria queda sin soltar
##   coste[:épocas[:puntos,rumbos]] (con ventana) tiempo propio de gráfica y procesador, alternando con hoy
##   gente                         (con --epoca) nadie dentro de un muro, en el aire ni encima de otro
##   escenas[:id,id]               (con --epoca y ventana) una foto de cada escena con gente
##   mesa[:no|sale1|sale3|pausa|fichas|viaje|textos|fotos]   el secreto de la mesa, por trozos de un minuto o menos (guiones/prueba_mesa.gd); fotos, con ventana
##   tela[:épocas]                 la falda y el manto del protagonista, y los de la gente, no tiemblan (guiones/prueba_tela.gd)
##   trampas | fantasmas | autoprueba | canario
## "edificio" quita el paisaje. La variable de entorno TRAZA hace lo mismo que --traza.
## Acaba con RESULTADO|{json} y sale con 0 (bien), 1 (hay fallos, errores o avisos) o 3 (la prueba se ha parado).

const VERSION := 2
const RUTA := [[0.7,17.5],[0.4,14.0],[0.4,12.0],[0.3,10.4],[0.2,8.0],[0.0,3.0],[0.0,0.0],[-6.6,0.3],[-5.0,-1.6],[-4.95,-3.3],[-5.4,-5.4],[-5.2,-6.6],[-3.3,-6.6],[-1.2,-6.6],[0.0,-10.8],[0.0,-4.0],[0.0,0.0],[8.0,0.0],[4.0,0.0],[-5.5,0.6],[-5.6,3.2],[-5.4,8.6],[-5.6,3.2],[-5.5,0.6],[0.0,0.0],[0.2,8.0],[0.3,10.4],[0.4,12.4]]
const FUERA := [[0.4,13.6],[2.2,12.0],[3.2,12.0],[4.6,12.0],[6.4,11.0],[7.0,5.6],[11.0,5.0],[12.2,-1.0],[11.5,-5.0],[8.0,-9.0],[5.6,-13.2],[-2.0,-14.3],[-6.0,-12.4],[-9.0,-9.0],[-12.5,-3.5],[-14.0,2.0],[-12.0,8.5],[-10.5,12.8],[-5.0,13.6]]
const PARTIDAS := [[0.0, 0.0], [0.0, -9.0], [0.0, 6.0], [6.5, 0.0], [-6.5, 0.3], [-5.5, -6.0], [-5.4, 5.0], [-5.4, 8.6], [0.4, 12.4], [0.7, 17.5],
	[7.0, 5.6], [12.2, -1.0], [8.0, -9.0], [-2.0, -14.3], [-9.0, -9.0], [-14.0, 2.0], [-10.5, 12.8], [5.8, -5.0], [5.0, 18.0], [-3.0, 16.0]]
## Vistas más costosas conocidas: x, z del ojo; x, z de lo mirado; altura de lo mirado sobre su suelo (NAN = al frente)
const PEORES := {
	"p0": [5.58, -138.77, 8.88, -129.33, NAN], "p1": [-56.01, -138.49, -46.21, -140.47, NAN], "p2": [-74.31, -57.75, -84.07, -55.60, NAN],
	"p3": [-59.83, -59.42, -57.52, -49.69, NAN], "p4": [38.50, -17.28, 34.43, -26.41, NAN], "p5": [72.48, -82.51, 62.56, -81.30, NAN],
	"p6": [-73.18, -115.36, -68.09, -106.76, NAN], "p7": [-66.43, 5.56, -75.19, 0.74, NAN], "j0": [0.3, -20.2, 0.0, -60.0, 1.2],
	"m0": [0.0, -100.0, 0.0, 0.0, 3.0], "m1": [70.7, -70.7, 0.0, 0.0, 3.0], "c4": [0.0, 34.5, 0.0, 0.0, 2.5],
	"m5": [-70.7, 70.7, 0.0, 0.0, 3.0], "j7": [-17.2, -17.2, -42.4, -42.4, 1.2]}
const NOMBRES := ["Baja", "Media", "Alta", "Muy alta", "Personalizada", "Ultra"]
const ARRIBA := Vector3.UP

var mundo
var orden := ""
var salida := ProjectSettings.globalize_path("res://").get_base_dir().get_base_dir() + "/capturas/juego" if OS.has_feature("editor") else "user://capturas"
var sin_ventana := false
var fps_fijo := 0                   # valor de --fixed-fps; 0 = tiempo real
var paso_f := 1.0 / 120.0           # paso de física del juego

# ------------------------------------------------------------------ resultado

## Recoge todos los errores y avisos del motor y de los guiones, también los que no paran el juego
class Registro extends Logger:
	var cerrojo := Mutex.new()
	var lineas := PackedStringArray()
	var ensayo := false             # la autoprueba los provoca a propósito
	var ensayados := 0
	func _log_error(funcion: String, archivo: String, linea: int, codigo: String, motivo: String, _editor: bool, tipo: int, _pila: Array[ScriptBacktrace]) -> void:
		cerrojo.lock()
		if "Jolt Physics job system exceeded" in motivo + codigo: pass      # equipo muy cargado: el lanzador lo deja como nota
		elif ensayo: ensayados += 1
		else: lineas.append("%s %s (%s:%d %s)" % [["ERROR", "AVISO", "ERROR DE GUION", "ERROR DE SOMBREADOR"][clampi(tipo, 0, 3)], motivo if motivo != "" else codigo, archivo, linea, funcion])
		cerrojo.unlock()

var registro := Registro.new()
var comprobaciones := 0
var fallos := PackedStringArray()
var notas := PackedStringArray()
var datos := {}
var repetir := ""                   # orden que repite exactamente lo que se está probando
var latido := 0
var acabada := false
var ensayo := false                 # autoprueba: los sucesos se apuntan en "cazados" y no cuentan
var cazados := {}
var inicio_ms := 0
var proximo := 0                    # cuándo toca el cuadro siguiente, si se va a velocidad normal

func argumento(n: String, def := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n): return a.substr(n.length() + 3)
	return def

func comprobar(bien: bool, que: String, extra := "") -> bool:
	comprobaciones += 1
	if not bien: fallo(que, extra)
	return bien

func fallo(que: String, extra := "") -> void:
	if ensayo:
		cazados[que] = cazados.get(que, 0) + 1
		return
	var l := que if extra == "" else "%s: %s" % [que, extra]
	fallos.append(l)
	print("FALLO|%s|repetir=%s" % [l, repetir])

func nota(que: String, extra := "") -> void:
	if ensayo: return
	notas.append("%s: %s" % [que, extra])
	print("NOTA|%s: %s" % [que, extra])

func _ready() -> void:
	name = "Prueba"
	process_mode = Node.PROCESS_MODE_ALWAYS
	inicio_ms = Time.get_ticks_msec()
	OS.add_logger(registro)
	salida = argumento("salida", salida)
	DirAccess.make_dir_recursive_absolute(salida)
	repetir = orden.get_slice("=", 1) if "=" in orden else ""
	sin_ventana = DisplayServer.get_name() == "headless"
	paso_f = 1.0 / Engine.physics_ticks_per_second
	q_rayo.collision_mask = 1
	q_forma.collision_mask = 1
	r_forma.max_intersections = 1
	mundo.interfaz.jugar()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	mundo.jugador.controlable = false
	seed(1)
	if argumento("calidad") != "": Ajustes.poner("calidad", int(argumento("calidad")))
	for q in argumento("ajuste").split(",", false): Ajustes.poner(q.get_slice(":", 0), Ajustes.valido(q.get_slice(":", 0), str_to_var(q.get_slice(":", 1))))
	await poner_ventana(argumento("ventana"))
	await mirar_reloj()
	await esperar(2 if sin_ventana else 75)
	print("BATERIA %d prueba=%s fps_fijo=%d paso=1/%d ventana=%s carga=%.1f s" % [VERSION, repetir, fps_fijo, roundi(1.0 / paso_f), "no" if sin_ventana else str(get_window().size), inicio_ms / 1000.0])
	marca("empezada")
	if argumento("sesgo") != "": mundo.epocas.sesgo_sombra = float(argumento("sesgo"))      # 1 = sombras con la malla entera
	await ir_a_epoca(argumento("epoca", "hoy"))
	if argumento("oclusion") == "0": get_viewport().use_occlusion_culling = false
	await hacer(repetir)
	await terminar()

## Archivo vacío con el que el lanzador sabe por dónde va: la salida de texto del ejecutable no se vuelca hasta el final
func marca(n: String) -> void:
	var f := FileAccess.open(salida + "/" + n, FileAccess.WRITE)
	if f: f.close()

## ANCHOxALTO@X,Y: ventana sin bordes en ese sitio. El proyecto arranca a pantalla completa y --windowed no lo cambia; así las
## capturas se hacen a su tamaño fuera de la pantalla, sin tapar lo que se esté haciendo en el equipo.
func poner_ventana(t: String) -> void:
	if t == "" or sin_ventana: return
	var m := t.get_slice("@", 0).split("x")
	var w := get_window()
	w.mode = Window.MODE_WINDOWED
	w.borderless = true
	w.size = Vector2i(int(m[0]), int(m[1]))
	if "@" in t: w.position = Vector2i(int(t.get_slice("@", 1).get_slice(",", 0)), int(t.get_slice("@", 1).get_slice(",", 1)))
	await esperar(8)
	comprobar(w.size == Vector2i(int(m[0]), int(m[1])), "ventana", "mide %s y se pedía %s" % [w.size, t])

## Con --fixed-fps todos los cuadros duran lo mismo y no coinciden con el reloj, salvo que se le ponga freno o el equipo vaya justo a esa velocidad: con ventana, el lanzador avisa con --fijo=0 (sin freno) o --fijo=1 (con freno)
func mirar_reloj() -> void:
	for i in 3: await cuadro()
	var t := Time.get_ticks_usec()
	var s := 0.0
	var a := INF
	var b := 0.0
	for i in 12:
		await cuadro()
		var d := get_process_delta_time()
		s += d
		a = minf(a, d)
		b = maxf(b, d)
	var real := (Time.get_ticks_usec() - t) / 1000000.0
	if b - a < 0.000001 and (sin_ventana or argumento("fijo") != "" or absf(s - real) > 0.15 * s): fps_fijo = roundi(1.0 / a)

func tela(par: PackedStringArray) -> void:
	var m: Node = load("res://guiones/prueba_tela.gd").new()
	m.p = self
	m.mundo = mundo
	mundo.add_child(m)
	await m.probar(self, par)

func mesa(par: PackedStringArray) -> void:
	var m: Node = load("res://guiones/prueba_mesa.gd").new()
	m.mundo = mundo
	mundo.add_child(m)
	await m.probar(self, par)

func hacer(t: String) -> void:
	var par := t.split(":")
	match par[0]:
		"capturas": await capturas(par)
		"recorrido": await recorrido(par)
		"rendimiento": await rendimiento(par)
		"interfaz": await interfaz(par[1].split(",") if par.size() > 1 else PARTES_INTERFAZ)
		"tirones": await tirones_hora()
		"resoluciones": await resoluciones()
		"paseo": await paseo()
		"fotogramas": await fotogramas()
		"vista":
			for v in t.split(";"): await vista(v.get_slice(":", 1).split(","))
		"azar", "bordes", "empuje", "limite", "obstaculos", "suelo", "trampas": await robustez(par)
		"fantasmas": await fantasmas()
		"epocas": await epocas()
		"gente": await gente()
		"rayos":
			await cuadro()
			for q in par[1].split(";"):
				var v := q.split_floats(",")
				var r := espacio().intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), 1))
				print("RAYO ", q, " -> ", "%s %s" % [donde(r.position), r.collider.name] if r else "nada")
			comprobar(true, "rayos", "")
		"fichas": await fichas()
		"memoria": await memoria(par)
		"coste": await coste(par)
		"desglose": await desglose(par)
		"oclusion": await oclusion()
		"escenas": await escenas(par)
		"autoprueba": await autoprueba()
		"canario": await canario(par)
		"mesa": await mesa(par)
		"tela": await tela(par)
		_: fallo("modo", "no existe la prueba «%s»" % t)

## La época que se está probando; "hoy" si no se pide otra
func epoca() -> String:
	return mundo.epocas.actual

func ir_a_epoca(id: String) -> bool:
	if id == mundo.epocas.actual: return true
	accion = "viaje a " + id
	var ok: bool = await mundo.epocas.viajar(id)
	if not comprobar(ok and mundo.epocas.actual == id, "viaje", "no se llega a " + id): return false
	mundo.interfaz.jugar()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	mundo.jugador.controlable = false
	print("EPOCA %s en %.1f s, %d personas y animales, %d luces, avisos %d" % [id, mundo.epocas.tiempos.total / 1000.0, mundo.epocas.gente.size(), mundo.epocas.luces.size(), mundo.epocas.avisos.size()])
	for a in mundo.epocas.avisos: nota("montaje", id + ": " + a)
	return true

## Quien sabe por dónde se puede andar: el paisaje de hoy o el terreno de la época
func recinto() -> Node:
	var e = mundo.epocas.entorno_guion
	return e if epoca() != "hoy" and is_instance_valid(e) and "LIMITE" in e else mundo.paisaje

## Cada persona, en suelo firme, sin meterse en una pared ni en otra persona; los recorridos, igual de punta a punta
func gente() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	esp = espacio()
	var de_pie := CapsuleShape3D.new()
	capsula(de_pie, 0.17, 1.15)
	var bajo := SphereShape3D.new()
	bajo.radius = 0.2
	var cuenta := {}
	for g: Figurante in mundo.epocas.gente:
		var n := "%s/%s" % [g.escena.id, g.datos.p]
		if g.guia: continue
		for h in g.horas: cuenta[h] = cuenta.get(h, 0) + (0 if g.animal else 1)
		var sitios: Array = [Vector2(g.datos.pos[0], g.datos.pos[-1])]
		if g.ruta.size() > 1:
			sitios.clear()
			for k in g.ruta.size() - (0 if g.redonda else 1):
				var a := Vector2(g.ruta[k][0], g.ruta[k][1])
				var b := Vector2(g.ruta[(k + 1) % g.ruta.size()][0], g.ruta[(k + 1) % g.ruta.size()][1])
				var t := maxi(1, int(a.distance_to(b) / 0.35))
				for i in t + 1: sitios.append(a.lerp(b, float(i) / t))
		var y0: float = float(g.datos.pos[1]) if g.datos.pos.size() > 2 else mundo.altura_de(sitios[0].x, sitios[0].y)
		var y: float = g._y_suelo if g.ruta.size() < 2 else g.suelo(sitios[0].x, sitios[0].y, y0)
		var avisado := false
		for q: Vector2 in sitios:
			var s := g.suelo(q.x, q.y, y)
			var hay := rayo(Vector3(q.x, y + 1.3, q.y), Vector3(q.x, y - 1.0, q.y))
			var mal := ""
			if not hay: mal = "sin suelo"
			elif absf(s - y) > 0.45 and not g.datos.get("fijo", false): mal = "escalón de %.2f" % (s - y)
			elif g.animal and choca(bajo, Vector3(q.x, s + maxf(0.3, float(g.ficha.get("altura", 1.0)) * 0.6), q.y)): mal = "dentro de algo"
			elif not g.animal:
				var bajito: bool = String(g.datos.get("actos", [["-"]])[0][0]).begins_with("sentado") or float(g.ficha.get("altura", 1.7)) < 1.4
				if choca(bajo if bajito else de_pie, Vector3(q.x, s + (0.85 if bajito else 1.05), q.y)): mal = "dentro de algo"
			if mal != "" and not avisado:
				avisado = true
				fallo("colocacion", "%s en (%.2f, %.2f, %.2f): %s" % [n, q.x, s, q.y, mal])
			if absf(s - y) < 0.45: y = s
		comprobar(not avisado, "sitio", n)
		print("PERSONA %s (%.2f, %.2f, %.2f) terreno %.2f %s" % [n, g.global_position.x, g.global_position.y, g.global_position.z, mundo.altura_de(g.global_position.x, g.global_position.z), g.clip])
	for i in mundo.epocas.gente.size():
		var a: Figurante = mundo.epocas.gente[i]
		for k in i:
			var b: Figurante = mundo.epocas.gente[k]
			if a.ruta or b.ruta or a.guia or b.guia: continue
			var juntos := false
			for h in a.horas: if h in b.horas: juntos = true
			if juntos: comprobar(a.global_position.distance_to(b.global_position) > (0.4 if a.animal or b.animal else 0.6), "encima", "%s/%s y %s/%s" % [a.escena.id, a.datos.p, b.escena.id, b.datos.p])
	print("GENTE por hora ", cuenta)
	datos.gente = cuenta

## Se busca, dentro de los límites, desde dónde se ve cada presa, la cerca y el foso; al mirarlos debe salir su ficha
func fichas() -> void:
	var j: Jugador = mundo.jugador
	var e = mundo.epocas.entorno_guion
	j.primera = true
	j.set_physics_process(false)
	var sitios: Array[Vector3] = []
	for x in range(-168, 136, 6):
		for z in range(-186, 126, 6):
			if e.dentro_de_limites(Vector3(x, 0, z)): sitios.append(Vector3(x, mundo.altura_de(x, z) + 1.66, z))
	for f in mundo.epocas.datos.get("consulta", []):
		var blancos: Array[Vector3] = []
		if f.que == "Foso": blancos.append(Vector3(13.2, mundo.altura_de(13.2, -7.0), -7.0))
		for n: MeshInstance3D in e.get_node("Muros").get_children():
			var q := String(n.name).split("_")
			if not (String(f.que) == "Cerca de la finca" and q[0].begins_with("cerca") or q[0] == "presa" and String(f.que) == "Presa " + q[1]): continue
			var v := n.mesh.get_faces()
			for i in 9: blancos.append(v[int(v.size() * (i + 0.5) / 9.0)])
		var bien := false
		var pares: Array = []
		for p in sitios: for b in blancos: if p.distance_to(b) < 165.0: pares.append([p.distance_to(b), p, b])
		pares.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for q in pares:
			var o: Vector3 = q[1]
			var dir: Vector3 = (q[2] - o).normalized()
			var r := espacio().intersect_ray(PhysicsRayQueryParameters3D.create(o, o + dir * 40.0, 1))
			if mundo.epocas.mirado_entorno(o, dir, r).get("nombre", "") != f.que: continue
			var d: Vector3 = q[2] - o
			j.colocar(o - ARRIBA * 1.63, atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
			await esperar(4)
			var m: Dictionary = mundo.epocas.mirado()
			if m.get("nombre", "") != f.que or m.certeza != f.certeza or m.nota != f.nota: continue
			bien = true
			print("FICHA %s: %s, %s, a %.0f m desde %s" % [epoca(), m.nombre, m.certeza, q[0], donde(o)])
			await esperar(20)
			await foto("%s_%s" % [epoca(), String(f.que).replace(" ", "_")])
			break
		comprobar(bien, "ficha", "%s no se ve en %s desde ningún sitio transitable (%d probados)" % [f.que, epoca(), pares.size()])

## memoria[:vueltas]   ida a cada época y vuelta a hoy, muchas veces: qué queda sin soltar
func memoria(par: PackedStringArray) -> void:
	var n := int(par[1]) if par.size() > 1 else 4
	var ids: PackedStringArray = par[2].split(",") if par.size() > 2 else PackedStringArray(["a770", "b820", "c950", "d1200", "e1911"])
	var l: Array = []
	for v in n + 1:
		if v > 0:
			for id in ids:
				await ir_a_epoca(id)
				await esperar(20)
				if par.size() > 3: 
					await ir_a_epoca("hoy")
					await esperar(20)
		await ir_a_epoca("hoy")
		await esperar(60)
		var x := [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)]
		l.append(x)
		print("MEMORIA vuelta %d ram=%.0f MB video=%.0f MB nodos=%d objetos=%d recursos=%d" % [v, x[0], x[1], x[2], x[3], x[4]])
	datos.memoria = l
	if n >= 3:
		comprobar(l[-1][0] < l[2][0] * 1.02 + 10.0, "fuga", "la memoria pasa de %.0f a %.0f MB entre la vuelta 2 y la %d" % [l[2][0], l[-1][0], n])
		comprobar(l[-1][1] < l[2][1] * 1.03 + 20.0, "fuga", "la memoria de vídeo pasa de %.0f a %.0f MB" % [l[2][1], l[-1][1]])
		comprobar(absf(l[-1][2] - l[0][2]) <= 12, "fuga", "%d nodos y había %d" % [l[-1][2], l[0][2]])

## coste[:épocas[:puntos,rumbos]]   tiempo propio de gráfica y de procesador, alternando con hoy en el mismo rato. Se queda con los mejores cuadros
## (percentil 10), que son los que otros programas no han estorbado. No sirve con --fixed-fps
func coste(par: PackedStringArray) -> void:
	if not comprobar(not sin_ventana and fps_fijo == 0, "coste", "hace falta ventana y tiempo real"): return
	var ids: PackedStringArray = par[1].split(",") if par.size() > 1 and par[1] != "" else PackedStringArray(["a770", "b820", "c950", "d1200", "e1911"])
	var que := par[2].split(",") if par.size() > 2 else PackedStringArray(["puntos", "rumbos"])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	mundo.jugador.usar_guion = true
	Ajustes.poner("calidad", int(argumento("calidad", "3")))
	Ajustes.poner("hora", int(argumento("hora", "0")))
	var res: Array = []
	var tanda_de: Array = ["hoy"]
	for id in ids: tanda_de += [id, "hoy"]
	for id: String in tanda_de:
		if not await ir_a_epoca(id): continue
		await esperar(90)
		var j: Jugador = mundo.jugador
		if "puntos" in que:
			for i in mundo.puntos.size():
				if id == "hoy" and i % 4: continue
				j.primera = false
				mundo.ir_a(i)
				res.append(await coste_aqui(id, mundo.puntos[i].id, 1.2))
		if "rumbos" in que and id != "hoy":
			var sitios: Array = mundo.epocas.datos.get("ruta", []) + mundo.epocas.datos.get("fuera", [])
			var vistos := {}
			for q in sitios:
				var c := Vector2i(roundi(q[0] / 3.0), roundi(q[1] / 3.0))
				if vistos.has(c): continue
				vistos[c] = true
				var p: Vector3 = mundo.epocas.libre(q[0], q[1])
				for k in 4:
					j.primera = true
					j.colocar(p, k * PI / 2.0 + 0.4, 0.03)
					res.append(await coste_aqui(id, "%.0f,%.0f/%d" % [q[0], q[1], k], 0.5))
	datos.coste = {}
	for id in tanda_de:
		var l: Array = res.filter(func(r: Dictionary) -> bool: return r.epoca == id)
		if datos.coste.has(id) or l.is_empty(): continue
		l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.gpu > b.gpu)
		var pasan := l.filter(func(r: Dictionary) -> bool: return maxf(r.gpu, r.cuadro) > 11.1).size()
		datos.coste[id] = {"vistas": l.size(), "mas_de_11.1": pasan, "peor": l[0]}
		print("COSTE %s: %d vistas, %d por encima de 11,1 ms; peor %s con %.1f ms de gráfica" % [id, l.size(), pasan, l[0].vista, l[0].gpu])
	comprobar(true, "coste", "")
	var f := FileAccess.open(salida + "/coste.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(res, " "))
	f.close()

## Sin gente ni plantas, que se mueven: cada vista de los recorridos con los muros tapando lo de detrás y sin ello debe salir igual
func oclusion() -> void:
	if not comprobar(not sin_ventana, "oclusion", "hace falta ventana"): return
	var en = mundo.epocas.entorno_guion
	for g in mundo.epocas.gente: g.process_mode = Node.PROCESS_MODE_DISABLED
	mundo.epocas.set_process(false)
	for g in mundo.epocas.gente: g.visible = false
	for k in ["Hierba", "Arboles", "Lejanos"]: en.get_node(k).visible = false
	en.set_process(false)
	mundo.interfaz.raiz.visible = false
	mundo.interfaz.set_process(false)
	mundo.atributos.auto_exposure_enabled = false
	var j: Jugador = mundo.jugador
	j.primera = true
	j.set_physics_process(false)
	var n := 0
	for q in mundo.epocas.datos.get("ruta", []) + mundo.epocas.datos.get("fuera", []) + mundo.puntos.map(func(p: Dictionary) -> Array: return [p.pos[0], p.pos[2], p.pos[1]]):
		var p: Vector3 = mundo.epocas.libre(q[0], q[1], q[2] if q.size() > 2 else NAN)
		for k in 6:
			j.colocar(p, k * PI / 3.0 + 0.2, 0.05)
			get_viewport().use_occlusion_culling = true
			await esperar(24)
			var a := await mini_foto()
			get_viewport().use_occlusion_culling = false
			await esperar(16)
			var b := await mini_foto()
			var peor := 0.0
			for y in 45: for x in 80:
				var u: Color = a.get_pixel(x, y)
				var w: Color = b.get_pixel(x, y)
				peor = maxf(peor, absf(u.r - w.r) + absf(u.g - w.g) + absf(u.b - w.b))
			n += 1
			if peor > 0.25:
				await foto("sin_%d" % n)
				get_viewport().use_occlusion_culling = true
				await esperar(16)
				await foto("con_%d" % n)
			comprobar(peor < 0.4, "oclusion", "%s rumbo %d: cambia %.2f (con_%d y sin_%d)" % [donde(p), k, peor, n, n])

func mini_foto() -> Image:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(80, 45, Image.INTERPOLATE_TRILINEAR)
	return im

## desglose:x,z,rumbo[;x,z,rumbo]   (con --epoca y ventana) qué ahorra apagar cada parte en esas vistas; rumbo en cuartos de vuelta, como los de «coste».
## Cada parte se apaga y se vuelve a encender, para descontar lo que varíe la carga de otros programas
func desglose(par: PackedStringArray) -> void:
	if not comprobar(not sin_ventana and fps_fijo == 0, "desglose", "hace falta ventana y tiempo real"): return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	mundo.jugador.usar_guion = true
	Ajustes.poner("calidad", int(argumento("calidad", "3")))
	Ajustes.poner("hora", int(argumento("hora", "0")))
	var j: Jugador = mundo.jugador
	var en = mundo.epocas.entorno_guion
	var obra: Array = mundo.epocas.raiz.get_children().filter(func(n: Node) -> bool: return n is Node3D and n != en and n != mundo.epocas.escaneo and not n is ReflectionProbe and not n is StaticBody3D and n.name != "Propio")
	var ver := func(l: Array) -> Callable: return func(si: bool) -> void: for n in l: n.visible = si
	var somb := func(l: Array) -> Callable:
		var g: Array = []
		for n in l: g += n.find_children("*", "GeometryInstance3D", true, false)
		g = g.map(func(x: GeometryInstance3D) -> Array: return [x, x.cast_shadow]).filter(func(x: Array) -> bool: return x[1] != 0)
		return func(si: bool) -> void: for x in g: x[0].cast_shadow = x[1] if si else 0
	var env: Environment = mundo.entorno
	var P := {"nada": func(_s: bool) -> void: pass,
		"sin_oclusion": func(s: bool) -> void: get_viewport().use_occlusion_culling = s,
		"sin_ligeras": func(s: bool) -> void: for g in mundo.epocas.solo_sombra: g.lod_bias = mundo.epocas.sesgo_sombra if s else 1.0,
		"sesgo_0.04": func(s: bool) -> void: for g in mundo.epocas.solo_sombra: g.lod_bias = mundo.epocas.sesgo_sombra if s else 0.04,
		"visible_0.3": func(s: bool) -> void: for n in obra: for g in n.find_children("*", "MeshInstance3D", true, false): if not g in mundo.epocas.solo_sombra: g.lod_bias = 0.6 if s else 0.3,
		"mezcla": func(s: bool) -> void: mundo.sol.directional_shadow_blend_splits = s,
		"alcance_90": func(s: bool) -> void: mundo.sol.directional_shadow_max_distance = 160.0 if s else 90.0,
		"filtro_3": func(s: bool) -> void: RenderingServer.directional_soft_shadow_filter_set_quality(4 if s else 3),
		"tramos_2": func(s: bool) -> void: mundo.sol.directional_shadow_mode = 2 if s else 1,
		"sombra sol": func(s: bool) -> void: mundo.sol.shadow_enabled = s, "sombra obra": somb.call(obra), "sombra entorno": somb.call([en]), "sombra escaneo": somb.call([mundo.epocas.escaneo]),
		"obra": ver.call(obra), "gente": ver.call(mundo.epocas.gente), "luces": ver.call(mundo.epocas.luces.map(func(l: Dictionary) -> Node: return l.nodo)), "sondas": ver.call(mundo.epocas.sondas), "sondas hoy": ver.call(mundo.sondas),
		"entorno": ver.call([en]), "hierba": ver.call([en.get_node("Hierba")]), "arboles": ver.call([en.get_node("Arboles"), en.get_node("Lejanos")]), "suelo": ver.call([en.get_node("Suelo")]), "rocas": ver.call([en.get_node("Rocas")]),
		"ssil": func(s: bool) -> void: env.ssil_enabled = s, "ssao": func(s: bool) -> void: env.ssao_enabled = s, "ssr": func(s: bool) -> void: env.ssr_enabled = s, "niebla": func(s: bool) -> void: env.volumetric_fog_enabled = s}
	if par.size() > 2 and par[2] != "piezas":
		for k in P.keys(): if not k in par[2].split(","): P.erase(k)
	elif par.size() > 2:
		P = {"nada": P.nada}
		for n in obra: P[String(n.name)] = ver.call([n])
	for v in par[1].split(";"):
		var a := v.split(",")
		j.primera = true
		j.colocar(mundo.epocas.libre(float(a[0]), float(a[1])), float(a[2]) * PI / 2.0 + 0.4, 0.03)
		await esperar(120)
		print("COSTE de ", v)
		var base: Dictionary = await coste_aqui(epoca(), v, 1.0)
		for k: String in P:
			P[k].call(false)
			var r: Dictionary = await coste_aqui(epoca(), "sin " + k, 0.5)
			P[k].call(true)
			var b: Dictionary = await coste_aqui(epoca(), "con " + k, 0.5)
			print("COSTE-D %-24s ahorra %5.2f ms   %.1f Mtri  %d llamadas" % [k, (base.gpu + b.gpu) * 0.5 - r.gpu, b.Mtri - r.Mtri, b.llamadas - r.llamadas])
			base = b
	comprobar(true, "desglose", "")

func coste_aqui(id: String, nombre: String, seg: float) -> Dictionary:
	await esperar(30)
	var g := PackedFloat32Array()
	var m := PackedFloat32Array()
	var c := PackedFloat32Array()
	var t0 := Time.get_ticks_usec()
	var a := t0
	while a - t0 < seg * 1000000.0:
		await cuadro()
		var b := Time.get_ticks_usec()
		m.append((b - a) / 1000.0)
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		c.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 + RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		a = b
	for l in [g, m, c]: l.sort()
	var r := {"epoca": id, "vista": nombre, "gpu": snappedf(percentil(g, 0.1), 0.01), "gpu50": snappedf(percentil(g, 0.5), 0.01), "cuadro": snappedf(percentil(m, 0.1), 0.01), "cuadro50": snappedf(percentil(m, 0.5), 0.01), "cpu": snappedf(percentil(c, 0.1), 0.01),
		"llamadas": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "Mtri": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1.0e6, 0.1),
		"sombra": snappedf(RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1.0e6, 0.1)}
	print("COSTE-V %s %-22s gpu %5.2f (%5.2f)  cuadro %5.2f (%5.2f)  cpu %4.2f  llamadas %d  %.1f Mtri (sombra %.1f)" % [id, nombre, r.gpu, r.gpu50, r.cuadro, r.cuadro50, r.cpu, r.llamadas, r.Mtri, r.sombra])
	return r

## Una foto de cada escena con gente a la altura de los ojos, desde donde se la ve
func escenas(par: PackedStringArray) -> void:
	var quiero := par[1].split(",") if par.size() > 1 else PackedStringArray()
	var j: Jugador = mundo.jugador
	mundo.interfaz.raiz.visible = false
	j.primera = true
	j.set_physics_process(false)
	esp = espacio()
	var hechas := {}
	for g0: Figurante in mundo.epocas.gente.duplicate():
		var e: String = g0.escena.id
		if hechas.has(e) or quiero and not e in quiero: continue
		hechas[e] = true
		var grupo: Array = mundo.epocas.gente.filter(func(g: Figurante) -> bool: return g.escena.id == e)
		Ajustes.poner("hora", {"tarde": 0, "manana": 1, "noche": 2}[g0.horas[0]])
		await esperar(5)
		var c := Vector3.ZERO
		var de: Array = grupo.filter(func(g: Figurante) -> bool: return not g.animal)
		if de.is_empty(): de = grupo
		for g in de.slice(0, 4): c += g.global_position / mini(4, de.size())
		c.y = de[0].global_position.y
		var mejor := Vector3.INF
		var nota_m := -1.0
		for r: float in [3.2, 4.2, 5.5, 2.4, 7.5, 1.8]:
			for k in 24:
				var p := c + Vector3(sin(k * TAU / 24), 0, cos(k * TAU / 24)) * r
				var s: float = g0.suelo(p.x, p.z, c.y + 0.2)
				if absf(s - c.y) > 1.2: continue
				p.y = s
				var ojo := p + ARRIBA * 1.66
				bola.radius = 0.15
				if choca(bola, ojo) or rayo(p + ARRIBA * 0.6, ojo): continue
				var v := 0.0
				for g in de:
					var alto: Vector3 = g.global_position + ARRIBA * 1.1
					if ojo.distance_to(alto) > 1.4 and not rayo(ojo, alto): v += 1.0 + 0.35 * Vector3(sin(g.rumbo), 0, cos(g.rumbo)).dot((ojo - alto).normalized())
				v -= absf(r - 3.8) * 0.12
				if v > nota_m:
					nota_m = v
					mejor = p
		if mejor == Vector3.INF:
			nota("escena", "no hay desde dónde ver «%s»" % e)
			continue
		var d := c + ARRIBA * 0.95 - (mejor + ARRIBA * 1.66)
		j.colocar(mejor, atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		await esperar(70)
		print("ESCENA %s desde %s" % [e, donde(mejor)])
		await foto("%s_%s" % [epoca(), e])
		comprobar(true, "escena", e)

func numero_de_puntos() -> bool:
	return mundo.puntos.size() == 18 if epoca() == "hoy" else mundo.puntos.size() >= 7 and mundo.puntos.size() <= 10

## Varias vueltas por todas las épocas: ni errores, ni memoria que crezca, ni personaje que se caiga
func epocas() -> void:
	var j: Jugador = mundo.jugador
	var medidas_hoy: Array = []
	j.primera = true
	for id in ["hoy", "a770", "b820", "hoy", "c950", "d1200", "e1911", "hoy", "a770", "e1911", "b820", "d1200", "c950", "hoy"]:
		if not await ir_a_epoca(id): continue
		var p: Vector3 = mundo.inicio
		await esperar(90)
		comprobar(j.global_position.distance_to(p) < 0.6 and j.is_on_floor(), "caida", "en %s acaba en %s y se le puso en %s" % [id, donde(j.global_position), donde(p)])
		for h in [2, 1, 0]:
			Ajustes.poner("hora", h)
			await esperar(20)
		var n := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		var m := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		var v := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
		print("MEMORIA %s nodos=%d ram=%.0f MB video=%.0f MB" % [id, n, m, v])
		datos[id] = [n, roundi(m), roundi(v), mundo.epocas.tiempos.get("total", 0)]
		if id == "hoy": medidas_hoy.append([n, m, v])
		else:
			comprobar(numero_de_puntos(), "puntos", "%s tiene %d" % [id, mundo.puntos.size()])
			comprobar(mundo.interfaz.marcas.size() == mundo.puntos.size(), "marcas", id)
			comprobar(mundo.epocas.gente.size() > 0, "gente", id + " está vacía")
		await foto("ep_%s_%d" % [id, medidas_hoy.size()])
	var a: Array = medidas_hoy[2]      # con todas las épocas ya cargadas una vez
	var b: Array = medidas_hoy[-1]
	comprobar(absf(b[0] - medidas_hoy[0][0]) <= 12, "fuga", "al volver a hoy hay %d nodos y había %d" % [b[0], medidas_hoy[0][0]])
	comprobar(b[1] < a[1] * 1.03 + 20.0, "fuga", "la memoria pasa de %.0f a %.0f MB" % [a[1], b[1]])
	comprobar(b[2] < a[2] * 1.06 + 40.0, "fuga", "la memoria de vídeo pasa de %.0f a %.0f MB" % [a[2], b[2]])

func terminar() -> void:
	if acabada: return
	acabada = true
	normalizar()
	mundo.jugador.guion_mov = Vector3.ZERO
	# los pasos que aún suenan se cortan y se da tiempo al hilo de audio, para salir sin dejar nada a medias
	mundo.sonido.process_mode = Node.PROCESS_MODE_DISABLED
	mundo.epocas.process_mode = Node.PROCESS_MODE_DISABLED
	for a in mundo.find_children("*", "AudioStreamPlayer", true, false) + mundo.find_children("*", "AudioStreamPlayer3D", true, false):
		a.stop()
		a.stream = null
	for i in 6:
		await get_tree().process_frame
		OS.delay_msec(30)
	OS.remove_logger(registro)
	for l in registro.lineas.slice(0, 20): print("REGISTRO|", l)
	if comprobaciones == 0: fallo("vacia", "la prueba no ha comprobado nada")
	var mal := fallos.size() + registro.lineas.size()
	print("RESULTADO|", JSON.stringify({"version": VERSION, "prueba": orden.get_slice("=", 1), "fps_fijo": fps_fijo, "comprobaciones": comprobaciones, "fallos": fallos.size(),
		"registro": registro.lineas.size(), "notas": notas.size(), "simulados": snappedf(reloj, 0.1), "metros": snappedf(recorrida, 0.1),
		"segundos": snappedf((Time.get_ticks_msec() - inicio_ms) / 1000.0, 0.1), "datos": datos}))
	print("PRUEBA TERMINADA")
	mundo.sonido.free()      # si se sale con algo sonando, Godot avisa a veces de recursos sin soltar
	mundo.jugador.pasos = Callable()
	for i in 6: await get_tree().process_frame
	get_tree().quit(1 if mal else 0)

## Si una prueba se rompe a medias deja de latir: en vez de quedarse esperando para siempre, falla y sale
func _process(_dt: float) -> void:
	if mundo.epocas.ocupada: latido = Engine.get_process_frames()
	if argumento("fijo") == "1":
		# con --fixed-fps el motor no hace caso de --max-fps: para verlo a velocidad normal se espera aquí
		var t := Time.get_ticks_usec()
		if proximo > t: OS.delay_usec(proximo - t)
		proximo = maxi(proximo, t - 50000) + 16667
	if acabada or Engine.get_process_frames() - latido < 900 or Time.get_ticks_msec() - inicio_ms < 20000: return
	fallo("parada", "la prueba se ha quedado parada en: %s" % accion)
	acabada = true
	OS.remove_logger(registro)
	for l in registro.lineas.slice(0, 20): print("REGISTRO|", l)
	print("PRUEBA PARADA")
	get_tree().quit(3)

func cuadro() -> void:
	await get_tree().process_frame
	latido = Engine.get_process_frames()

func esperar(n: int) -> void:
	for i in n: await cuadro()

# ------------------------------------------------------------------ imagen

func foto(n: String) -> Image:
	if sin_ventana: return null
	await RenderingServer.frame_post_draw
	latido = Engine.get_process_frames()
	var im := get_viewport().get_texture().get_image()
	im.save_jpg("%s/%s.jpg" % [salida, n], 0.92)
	return im

func vista(a: PackedStringArray) -> void:
	if not comprobar(a.size() >= 6, "vista", "faltan datos: x,y,z,guiñada,cabeceo,nombre"): return
	var j: Jugador = mundo.jugador
	j.primera = a.size() < 7
	j.set_physics_process(false)
	j.colocar(Vector3(float(a[0]), float(a[1]), float(a[2])), deg_to_rad(float(a[3])), deg_to_rad(float(a[4])))
	var h := argumento("hora")      # 0 tarde, 1 mañana, 2 noche; sin poner, la que haya
	if h != "" and int(h) != int(Ajustes.v.hora):
		Ajustes.poner("hora", int(h))
		await esperar(150)          # las sondas de reflejo tardan varios cuadros en rehacerse
	await esperar(150)
	print("VISTA|%s|hora=%d|camara %s|dist %.2f" % [a[5], int(Ajustes.v.hora), j.camara.global_position, j.dist_real])
	await foto(a[5])

## Luz media, contraste, parte quemada y parte negra de una imagen, y una miniatura para comparar
func medir_imagen(im: Image) -> Dictionary:
	var m: Image = im.duplicate()
	m.resize(64, 36, Image.INTERPOLATE_BILINEAR)
	var l := PackedFloat32Array()
	var s := 0.0
	var claro := 0
	var negro := 0
	for y in 36:
		for x in 64:
			var v := m.get_pixel(x, y).get_luminance()
			l.append(v)
			s += v
			if v > 0.97: claro += 1
			if v < 0.012: negro += 1
	var media := s / l.size()
	var des := 0.0
	for v in l: des += (v - media) * (v - media)
	return {"media": media, "contraste": sqrt(des / l.size()), "claro": claro / float(l.size()), "negro": negro / float(l.size()), "mini": l}

func distintas(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var s := 0.0
	for i in a.size(): s += absf(a[i] - b[i])
	return s / a.size()

func capturas(par: PackedStringArray) -> void:
	if not comprobar(not sin_ventana, "capturas", "hace falta ventana"): return
	mundo.interfaz.raiz.visible = false
	if par.size() < 2:
		await tanda("")
		return
	mundo.interfaz.set_process(false)
	for m in mundo.interfaz.marcas: m.visible = false
	var raiz := salida
	var luces := {}
	for h in par[1].split(","):
		var i: int = {"tarde": 0, "manana": 1, "noche": 2}.get(h, -1)
		if not comprobar(i >= 0, "capturas", "hora desconocida: " + h): continue
		salida = raiz + "/" + h
		DirAccess.make_dir_recursive_absolute(salida)
		Ajustes.poner("hora", i)
		await esperar(100)          # las sondas de reflejo tardan varios cuadros en rehacerse
		luces[h] = await tanda(h)
	salida = raiz
	if luces.has("tarde") and luces.has("manana"):
		# fuera el sol cambia de lado; dentro solo entra por los vanos y casi todo es luz de los focos
		var casi := PackedStringArray()
		for k: String in luces.tarde:
			var d := distintas(luces.tarde[k], luces.manana[k])
			var dentro: bool = mundo.puntos[int(k.left(2)) - 1].interior
			comprobar(d > (0.0004 if dentro else 0.015), "capturas", "%s sale igual por la tarde que por la mañana (%.4f)" % [k, d])
			if d < 0.004: casi.append(k)
		if casi.size() > 0: nota("luz", "casi no cambia entre la tarde y la mañana: " + " ".join(casi))

func tanda(h: String) -> Dictionary:
	var r := {}
	var vel: float = mundo.atributos.auto_exposure_speed
	var peor_t := ""
	comprobar(numero_de_puntos(), "puntos", "hay %d puntos de interés" % mundo.puntos.size())
	for i in mundo.puntos.size():
		var ant_mini := PackedFloat32Array()
		for pri in [true, false]:
			var j: Jugador = mundo.jugador
			var n := "%02d_%s%s" % [i + 1, String(mundo.puntos[i].id).replace("/", "_"), "" if pri else "_3p"]
			j.primera = pri
			mundo.ir_a(i)
			mundo.atributos.auto_exposure_speed = 40.0      # la exposición llega enseguida a su sitio
			await esperar(50)
			mundo.atributos.auto_exposure_speed = vel
			await esperar(25)
			var m := medir_imagen(await foto(n))
			r[n] = m.mini
			var t := "%s media=%.3f contraste=%.3f quemado=%.0f%% negro=%.0f%%" % [n, m.media, m.contraste, m.claro * 100, m.negro * 100]
			print("CAPTURA|%s|%s" % [h, t])
			comprobar(m.media > 0.03 and m.media < 0.85 and m.contraste > 0.025 and m.claro < 0.45 and m.negro < 0.7, "imagen", h + " " + t)
			comprobar(FileAccess.file_exists("%s/%s.jpg" % [salida, n]), "imagen", "no se ha guardado " + n)
			if not pri:
				comprobar(distintas(ant_mini, m.mini) > 0.004, "imagen", n + " es igual que la de primera persona")
				var c := j.camara.global_position
				var pecho := j.global_position + ARRIBA * 1.2
				var ve: bool = j.dist_real > 0.55 and j.camara.is_position_in_frustum(pecho) and espacio().intersect_ray(PhysicsRayQueryParameters3D.create(c, pecho, 1)).is_empty()
				if not ve: peor_t += " " + mundo.puntos[i].id
			ant_mini = m.mini
	if peor_t != "": nota("personaje", "en tercera persona no se le ve el pecho en:" + peor_t)
	return r

# ------------------------------------------------------------------ rendimiento

## Uso de la gráfica por otros programas (%) a partir del cual una medida no es de fiar: con un 5 % los cuadros malos ya empeoran a la mitad
const AJENO_MAX := 3.0
const MUY_OCUPADA := 20.0            # por encima de esto ni siquiera se empieza a medir
var paciencia := 60.0                # segundos que quedan para esperar a que otros la suelten
var saturada := false                # no la han soltado: se deja de medir
var vp: RID
var t_dibujo := 0
var medidas: Array[Dictionary] = []

## Lo más que otros programas usaron la gráfica entre dos instantes, según apunta el lanzador cada segundo en ajeno.txt; -1 si no se sabe
func ajeno(ini: float, fin: float) -> float:
	var m := -1.0
	if FileAccess.file_exists(salida + "/ajeno.txt"):
		for l in FileAccess.get_file_as_string(salida + "/ajeno.txt").split("\n", false):
			var c := l.split(";")
			if c.size() > 1 and float(c[0]) >= ini and float(c[0]) <= fin + 1.3: m = maxf(m, float(c[1]))
	return m

func sucia(r: Dictionary) -> bool:
	return not r.foco or r.ajeno > AJENO_MAX

## Espera a que ningún otro programa use la gráfica. Mientras tanto el juego va a 20 cuadros, para dejarles acabar.
func grafica_libre(segundos: float) -> bool:
	Engine.max_fps = 20
	var t0 := Time.get_ticks_msec()
	var libre := false
	while not libre and Time.get_ticks_msec() - t0 < segundos * 1000.0:
		var ini := Time.get_unix_time_from_system()
		while Time.get_unix_time_from_system() - ini < 3.0: await cuadro()
		var a := ajeno(ini + 1.0, ini + 1.7)
		libre = a >= 0.0 and a <= AJENO_MAX and get_window().has_focus()
	Engine.max_fps = 0
	return libre

## Antes de medir: si otro programa tiene la gráfica muy ocupada se le espera un rato, y si no la suelta se deja de medir.
## Seguir solo daría números falsos y estorbaría a los dos.
func turno() -> bool:
	while not saturada:
		var t := Time.get_unix_time_from_system()
		if ajeno(t - 2.2, t) <= MUY_OCUPADA: return true
		paciencia -= 3.0
		if paciencia < 0.0: saturada = true
		else: await grafica_libre(2.9)
	return false

## Repite lo que se midió mientras otro programa usaba la gráfica o la ventana no estaba delante
func repasar(seg: float) -> void:
	await grafica_libre(3.0)      # da tiempo a que el lanzador apunte el último segundo
	var rehechas := 0
	for ronda in 4:
		if saturada: break
		var malas: Array[Dictionary] = []
		for r in medidas:
			r.ajeno = ajeno(r.ini, r.fin)
			if sucia(r) and not r.vista.begins_with("referencia"): malas.append(r)
		if malas.is_empty(): break
		malas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.calidad > b.calidad)
		print("REPASO %d medidas tomadas con la gráfica ocupada por otros" % malas.size())
		if not await grafica_libre(float(argumento("espera", "30"))): break
		for r in malas:
			if Ajustes.v.calidad != r.calidad:
				Ajustes.poner("calidad", r.calidad)
				await esperar(60)
			if not ir_a_vista(r.vista): continue
			if (await medir(r.vista, seg)).is_empty(): break
			medidas.erase(r)
			rehechas += 1
		await grafica_libre(3.0)
	for r in medidas: r.ajeno = ajeno(r.ini, r.fin)
	datos.repetidas = rehechas
	if Ajustes.v.calidad != 3:
		Ajustes.poner("calidad", 3)
		await esperar(60)

func antes_de_dibujar() -> void:
	t_dibujo = Time.get_ticks_usec()

func ojo_en(nombre: String, x: float, z: float, mx: float, mz: float, my: float) -> void:
	var j: Jugador = mundo.jugador
	j.primera = true
	j.zoom = 1.0
	var y := suelo_del_mundo(x, z)
	var d := Vector2(mx - x, mz - z)
	var c := 0.03 if is_nan(my) else atan2(suelo_del_mundo(mx, mz) + my - y - 1.62, d.length())
	j.colocar(Vector3(x, y + 0.03, z), atan2(-d.x, -d.y), c)
	accion = "vista %s" % nombre

func suelo_del_mundo(x: float, z: float) -> float:
	var y := 0.0
	if mundo.paisaje:
		var a: float = mundo.altura_de(x, z)
		if not is_nan(a): y = a
	var r := espacio().intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y + 4.0, z), Vector3(x, y - 6.0, z), 1))
	return r.position.y if r else y

func percentil(l: PackedFloat32Array, p: float) -> float:
	return l[clampi(int(l.size() * p), 0, l.size() - 1)]

## Mide cuadros reales en la vista actual. Vacío si la gráfica está demasiado ocupada por otros.
func medir(nombre: String, segundos: float, previos := 45) -> Dictionary:
	if not await turno(): return {}
	await esperar(previos)
	var ms := PackedFloat32Array()
	var g := PackedFloat32Array()
	var cpu := 0.0
	var cpu_dibujo := 0.0
	var ini := Time.get_unix_time_from_system()
	var a := Time.get_ticks_usec()
	var t0 := a
	var tub := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
	while a - t0 < segundos * 1000000.0 or ms.size() < 60:
		await cuadro()
		var b := Time.get_ticks_usec()
		ms.append((b - a) / 1000.0)
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		if t_dibujo > a: cpu += (t_dibujo - a) / 1000.0
		cpu_dibujo += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		a = b
	var total := (a - t0) / 1000.0
	var n := ms.size()
	var o := ms.duplicate()
	o.sort()
	g.sort()
	var med := percentil(o, 0.5)
	var malos := o.slice(n - maxi(1, roundi(n * 0.01)))
	var s := 0.0
	for x in malos: s += x
	var tirones := 0
	for x in ms:
		if x > maxf(med * 2.0, med + 8.0): tirones += 1
	var r := {"vista": nombre, "calidad": Ajustes.v.calidad, "ini": ini, "fin": Time.get_unix_time_from_system(), "cuadros": n, "fps": 1000.0 * n / total, "media": total / n, "mediana": med,
		"p99": percentil(o, 0.99), "peor1": s / malos.size(), "maximo": o[n - 1], "tirones": tirones, "gpu": percentil(g, 0.5), "gpu99": percentil(g, 0.99), "cpu": cpu / n, "fisica": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, "cpu_dibujo": cpu_dibujo / n,
		"tuberias": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) - tub,
		"llamadas": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"triangulos": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"vram": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, "foco": get_window().has_focus(), "ajeno": -1.0}
	medidas.append(r)
	print("%-20s %.0f fps  media %.2f ms  peor %.2f ms  gpu %.2f ms  1%%peor %.0f fps  p99 %.2f ms  tirones %d  cpu %.2f+%.2f ms  %s  llamadas %d  %.1f Mtri" % [nombre, r.fps, r.media, r.maximo, r.gpu,
		1000.0 / r.peor1, r.p99, tirones, r.cpu, r.cpu_dibujo, NOMBRES[r.calidad], r.llamadas, r.triangulos / 1.0e6])
	return r

## Fluidez a la resolución de la pantalla. Umbrales: --min-fps (media) y --min-peor (1 % peor)
func rendimiento(par: PackedStringArray) -> void:
	if not comprobar(not sin_ventana, "rendimiento", "hace falta ventana"): return
	if not comprobar(fps_fijo == 0, "rendimiento", "con --fixed-fps no se puede medir la fluidez"): return
	var partes := par[1].split(",") if par.size() > 1 else PackedStringArray(["puntos", "peores", "sondeo", "calidades", "paseo"])
	var seg := float(argumento("segundos", "2.0"))
	var min_fps := float(argumento("min-fps", "60"))
	var min_peor := float(argumento("min-peor", "45"))
	paciencia = 2.0 * float(argumento("espera", "30"))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	RenderingServer.frame_pre_draw.connect(antes_de_dibujar)
	mundo.jugador.usar_guion = true
	Ajustes.poner("calidad", 3)
	await esperar(60)
	var tam := get_window().size
	print("ventana ", tam, " 3D x", get_viewport().scaling_3d_scale, "  vsync ", DisplayServer.window_get_vsync_mode(), "  pantalla ", DisplayServer.screen_get_refresh_rate(), " Hz  ", RenderingServer.get_video_adapter_name())
	datos.ventana = "%dx%d" % [tam.x, tam.y]
	var pedida := argumento("tamano", "")
	if pedida != "": comprobar(datos.ventana == pedida, "resolucion", "la ventana mide %s y se pedía %s" % [datos.ventana, pedida])
	comprobar(DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED, "vsync", "la sincronización vertical sigue puesta")
	# la primera vista se repite al final: si cambia mucho, algo ajeno al juego ha estorbado
	var j: Jugador = mundo.jugador
	j.primera = false
	mundo.ir_a(8)
	var ref: Dictionary = await medir("referencia_antes", seg)
	if "puntos" in partes:
		for i in mundo.puntos.size():
			if saturada: break
			j.primera = false
			mundo.ir_a(i)
			await medir(mundo.puntos[i].id, seg)
	if "peores" in partes and mundo.paisaje:
		for k in PEORES:
			if saturada: break
			ojo_en.callv([k] + PEORES[k])
			await medir(k, seg)
	if "sondeo" in partes and not saturada: await sondeo(seg)
	if "calidades" in partes and medidas.size() < 2:
		for n in ["p0", "columnas", "canceles", "m1"]:
			if ir_a_vista(n): await medir(n, seg)
	var orden_c := medidas.filter(func(r: Dictionary) -> bool: return r.calidad == 3 and not r.vista.begins_with("referencia"))
	orden_c.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.gpu > b.gpu)
	var elegidas := PackedStringArray()
	if "calidades" in partes and not saturada:
		# en cada calidad: las cuatro vistas más costosas, una de dentro y otra de fuera
		for r in orden_c.slice(0, 4): elegidas.append(r.vista)
		for n in ["estucos", "torre"]:
			if not n in elegidas: elegidas.append(n)
		for c in [2, 1, 0]:
			if saturada: break
			Ajustes.poner("calidad", c)
			await esperar(60)
			comprobar(is_equal_approx(get_viewport().scaling_3d_scale, Ajustes.escala_real()) and Ajustes.v.escala == Ajustes.CALIDADES[c].escala, "calidad", "la escala 3D no cambia al poner %s" % NOMBRES[c])
			for n in elegidas:
				if ir_a_vista(n): await medir(n, seg)
		Ajustes.poner("calidad", 3)
		await esperar(60)
	await repasar(seg)
	for n in elegidas:
		var a := buscar_medida(n, 3)
		var b := buscar_medida(n, 0)
		if a and b and not sucia(a) and not sucia(b): comprobar(b.gpu < a.gpu * 0.85, "calidad", "%s: la calidad Baja apenas alivia la gráfica (%.2f ms frente a %.2f)" % [n, b.gpu, a.gpu])
	if "paseo" in partes: await tirones()
	j.primera = false
	mundo.ir_a(8)
	var ref2: Dictionary = await medir("referencia_despues", seg)
	await grafica_libre(3.0)
	for r in medidas: r.ajeno = ajeno(r.ini, r.fin)
	if ref and ref2:
		datos.deriva = snappedf(ref2.gpu / maxf(ref.gpu, 0.01), 0.001)
		if absf(ref2.gpu / maxf(ref.gpu, 0.01) - 1.0) > 0.12: nota("deriva", "la misma vista ha pasado de %.2f a %.2f ms de gráfica" % [ref.gpu, ref2.gpu])
	# una medida mala tomada con la gráfica ocupada por otros no prueba nada: se dice, pero no es un fallo del juego
	var sucias := 0
	var dudosas := 0
	for r in medidas:
		if r.vista.begins_with("referencia"): continue
		var t := "%s en %s: media %.0f fps, 1 %% peor %.0f fps (se piden %.0f y %.0f)" % [r.vista, NOMBRES[r.calidad], r.fps, 1000.0 / r.peor1, min_fps, min_peor]
		var bien: bool = r.fps >= min_fps and 1000.0 / r.peor1 >= min_peor
		sucias += int(sucia(r))
		if not bien and sucia(r):
			dudosas += 1
			nota("dudosa", "%s, con la gráfica ocupada al %.0f %% por otros%s" % [t, maxf(r.ajeno, 0.0), "" if r.foco else " y la ventana detrás"])
		else: comprobar(bien, "fluidez", t)
	if saturada:
		dudosas += 1
		nota("ocupada", "otros programas no han soltado la gráfica: se ha dejado de medir con %d medidas hechas" % medidas.size())
	datos.sucias = sucias
	datos.dudosas = datos.get("dudosas", 0) + dudosas
	datos.sin_vigilar = ajeno(0.0, INF) < 0.0
	if datos.sin_vigilar: nota("ajeno", "sin el lanzador no se sabe si otro programa usaba la gráfica")
	var lenta := {}
	var vram := 0
	for r in medidas:
		if not r.vista.begins_with("referencia") and (lenta.is_empty() or r.fps < lenta.fps): lenta = r
		vram = maxi(vram, r.vram)
	datos.vistas = medidas.size()
	datos.peor = "%s %s %.0f fps" % [lenta.vista, NOMBRES[lenta.calidad], lenta.fps] if lenta else "ninguna"
	datos.vram = vram
	datos.ram = int(OS.get_static_memory_usage() / 1048576.0)
	print("VRAM MB ", vram)
	var f := FileAccess.open(salida + "/rendimiento.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"ventana": datos.ventana, "adaptador": RenderingServer.get_video_adapter_name(), "medidas": medidas}, " "))
	f.close()
	RenderingServer.frame_pre_draw.disconnect(antes_de_dibujar)

func buscar_medida(n: String, c: int) -> Dictionary:
	for r in medidas:
		if r.vista == n and r.calidad == c: return r
	return {}

var vistas_s := {}       # vistas encontradas por el sondeo: [posición, guiñada]
func ir_a_vista(n: String) -> bool:
	if PEORES.has(n): ojo_en.callv([n] + PEORES[n])
	elif vistas_s.has(n):
		mundo.jugador.primera = true
		mundo.jugador.colocar(vistas_s[n][0], vistas_s[n][1], 0.03)
	else:
		for i in mundo.puntos.size():
			if mundo.puntos[i].id == n:
				mundo.jugador.primera = false
				mundo.ir_a(i)
				return true
		return false
	return true

## Busca vistas peores que las conocidas: muchas posiciones, ocho rumbos, pocos cuadros; luego mide bien las peores
func sondeo(seg: float) -> void:
	var j: Jugador = mundo.jugador
	j.primera = true
	var a := RandomNumberGenerator.new()
	a.seed = int(argumento("semilla", "7"))
	var sitios: Array[Vector3] = []
	for p in RUTA.slice(0, 20, 3) + FUERA.slice(0, 19, 3): sitios.append(Vector3(p[0], suelo_en(p[0], p[1], 1.0) + 0.03, p[1]))
	if mundo.paisaje:
		while sitios.size() < 60:
			var x := a.randf_range(-110, 130)
			var z := a.randf_range(-185, 125)
			if dentro(Vector3(x, 0, z)): sitios.append(Vector3(x, suelo_del_mundo(x, z) + 0.03, z))
	var l: Array = []
	for p in sitios:
		if not await turno(): return
		for k in 8:
			var g := k * TAU / 8.0
			j.colocar(p, g, 0.03)
			for i in 4: await cuadro()
			var s := 0.0
			for i in 3:
				await cuadro()
				s += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 3.0
			l.append([s, p, g])
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var puestas: Array[Vector3] = []
	for e in l:
		if puestas.size() >= 5: break
		if puestas.any(func(q: Vector3) -> bool: return q.distance_to(e[1]) < 6.0): continue
		puestas.append(e[1])
		var n := "s%d" % puestas.size()
		vistas_s[n] = [e[1], e[2]]
		print("SONDEO %s vista:%.2f,%.2f,%.2f,%.0f,2,%s" % [n, e[1].x, e[1].y, e[1].z, rad_to_deg(e[2]), n])
		ir_a_vista(n)
		await medir(n, seg)
	datos.sondeadas = l.size()

## Corre de fuera adentro y otra vez al exterior y cuenta los tirones. Si otro programa estorba, se repite hasta dos veces.
func tirones() -> void:
	var tope := int(argumento("max-tirones", "3"))
	for vez in 3:
		if not await turno(): return
		var cuenta := await carrera()
		await grafica_libre(3.0)
		datos.paseo.ajeno = ajeno(datos.paseo.ini, datos.paseo.fin)
		var t := "%d cuadros de más de 25 ms corriendo por la iglesia" % cuenta
		if cuenta <= tope or not sucia(datos.paseo):
			comprobar(cuenta <= tope, "tirones", t)
			comprobar(datos.paseo.sin_llegar == 0 or sucia(datos.paseo), "tirones", "el paseo no llega a %d de sus puntos" % datos.paseo.sin_llegar)
			return
		if vez == 2 or not await grafica_libre(float(argumento("espera", "30"))):
			datos.dudosas = datos.get("dudosas", 0) + 1
			nota("dudosa", "%s, con la gráfica ocupada al %.0f %% por otros" % [t, maxf(datos.paseo.ajeno, 0.0)])
			return

func carrera() -> int:
	var j: Jugador = mundo.jugador
	j.primera = false
	j.usar_guion = true
	j.guion_corre = true
	j.colocar(mundo.inicio, 0.0)
	await esperar(60)
	var ms := PackedFloat32Array()
	var malos: Array = []
	var a := Time.get_ticks_usec()
	var ini := Time.get_unix_time_from_system()
	var tub := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
	var sin_llegar := 0
	for p in RUTA.slice(1, 8) + [[0.0, 0.0], [0.2, 8.0], [0.3, 10.4], [0.4, 12.4]] + FUERA.slice(1):
		var m := Vector2(p[0], p[1])
		var t := 0.0
		while t < 12.0:
			await cuadro()
			var b := Time.get_ticks_usec()
			ms.append((b - a) / 1000.0)
			if (b - a) > 25000: malos.append([(b - a) / 1000.0, j.global_position])
			a = b
			t += get_process_delta_time()
			var d := m - Vector2(j.global_position.x, j.global_position.z)
			if d.length() < 0.35: break
			j.guion_mov = Vector3(d.x, 0, d.y).normalized()
			j.guinada = lerp_angle(j.guinada, atan2(-d.x, -d.y), 1.0 - exp(-get_process_delta_time() * 5.0))
		if t >= 12.0: sin_llegar += 1
	j.guion_mov = Vector3.ZERO
	j.guion_corre = false
	var o := ms.duplicate()
	o.sort()
	var med := percentil(o, 0.5)
	var cuenta := 0
	for x in ms:
		if x > maxf(25.0, med * 2.5): cuenta += 1
	malos.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	tub = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) - tub
	var s := 0.0
	for x in ms: s += x
	datos.paseo = {"ini": ini, "fin": Time.get_unix_time_from_system(), "cuadros": ms.size(), "fps": 1000.0 * ms.size() / s, "p99": percentil(o, 0.99), "maximo": o[-1], "tirones": cuenta, "tuberias": tub, "sin_llegar": sin_llegar, "foco": get_window().has_focus()}
	print("PASEO REAL %d cuadros, %.0f fps de media, p99 %.1f ms, peor %.1f ms, tirones %d, sombreadores compilados al dibujar %d" % [ms.size(), 1000.0 * ms.size() / s, percentil(o, 0.99), o[-1], cuenta, tub])
	for e in malos.slice(0, 5): print("   tirón de %.0f ms en %s" % [e[0], e[1].snapped(Vector3.ONE * 0.1)])
	return cuenta

# ------------------------------------------------------------------ interfaz

func pulsar(a: String) -> void:
	for s in [true, false]:
		var e := InputEventAction.new()
		e.action = a
		e.pressed = s
		Input.parse_input_event(e)
		await esperar(3)

func cabe_en_pantalla(que: String) -> void:
	var u = mundo.interfaz
	var c: Control = u.pagina
	var r := c.get_global_rect()
	comprobar(r.position.y >= -0.5 and r.position.x >= -0.5 and r.end.y <= u.raiz.size.y + 0.5 and r.end.x <= u.raiz.size.x + 0.5, "pantalla", "%s se sale: %s en %s" % [que, r, u.raiz.size])

const PARTES_INTERFAZ: PackedStringArray = ["menus", "fichas", "teclas", "calidades", "hora", "linterna", "letreros", "secreto", "fotos"]
const PAGINAS := ["menu_principal", "opciones", "controles", "secreto", "creditos", "mapa", "viaje", "pausa"]

func interfaz(partes: PackedStringArray) -> void:
	for p in partes:
		match p:
			"menus": await i_menus()
			"fichas": await i_fichas()
			"teclas": await i_teclas()
			"calidades": await i_calidades()
			"hora": await i_hora()
			"linterna": await i_linterna()
			"letreros": await i_letreros()
			"secreto": await i_secreto()
			"fotos": await i_fotos()
			_: fallo("modo", "interfaz no tiene la parte «%s»" % p)
		mundo.interfaz.jugar()
		mundo.jugador.controlable = false
	print("INTERFAZ probada: ", ", ".join(partes))

func textos_de(o: OptionButton) -> Array:
	var l := []
	for i in o.item_count: l.append(o.get_item_text(i))
	return l

## Abre cada pantalla, la fotografía y comprueba los botones de volver, que todo cabe y en qué orden van las listas
func i_menus() -> void:
	var u = mundo.interfaz
	for n in PAGINAS:
		u.call(n)
		await esperar(40)
		await foto("i_" + n)
		cabe_en_pantalla(n)
		var f := get_viewport().gui_get_focus_owner()
		comprobar(f != null and u.pagina.is_ancestor_of(f), "foco", "%s se abre sin ningún botón elegido: con mando no se puede manejar" % n)
		if n == "opciones": orden_de_listas()
		if n == "viaje":
			var anios := []
			for b: Button in u.pagina.find_children("*", "Button", true, false): if " · " in b.text: anios.append(b.text.get_slice(" · ", 0))
			comprobar(anios == Epocas.POR_TIEMPO.filter(Epocas.hay).map(func(id: String) -> String: return Epocas.ficha(id).anio) and anios.size() == 6 and anios[-1] == "Hoy", "orden", "las épocas salen así: %s" % [anios])
			print("ORDEN épocas ", anios)
		if n != "menu_principal" and n != "pausa":
			u.volver()
			await esperar(3)
			comprobar(u.estado == "inicio", "volver", "desde %s se va a «%s»" % [n, u.estado])
	comprobar(Epocas.POR_TIEMPO.size() == Epocas.ORDEN.size() and Epocas.ORDEN.all(func(x: String) -> bool: return x in Epocas.POR_TIEMPO), "orden", "no están las mismas épocas en las dos listas")
	u.jugar()
	await esperar(5)
	var antes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for k in 3:
		for n in PAGINAS:
			u.call(n)
			await esperar(2)
	u.jugar()
	await esperar(5)
	var despues := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	comprobar(despues <= antes + 12, "fuga", "abrir y cerrar menús deja %d nodos de más" % (despues - antes))
	datos.nodos = [antes, despues]

## Con Opciones abiertas: de menos a más, y cada renglón guarda el número de siempre
func orden_de_listas() -> void:
	var de := {"calidad": ["Baja", "Media", "Alta", "Muy alta", "Ultra", "Personalizada"], "suavizado": ["FXAA", "MSAA 4×", "FSR 2 temporal"], "sombras": ["Bajas", "Medias", "Altas", "Muy altas", "Ultra"], "detalle": ["Normal", "Alto", "Ultra"],
		"oclusion": ["No", "Sí", "Con luz indirecta", "Ultra"], "vegetacion": ["Baja", "Media", "Alta", "Ultra"], "hora": ["Mañana", "Tarde", "Noche"],
		"limite_fps": ["30 por segundo", "60 por segundo", "72 por segundo", "90 por segundo", "120 por segundo", "144 por segundo", "Sin límite"]}
	var valores := {"suavizado": [2, 0, 1], "hora": [1, 0, 2], "limite_fps": [1, 2, 3, 4, 5, 6, 0]}
	var u = mundo.interfaz
	for k: String in de:
		var o: OptionButton = u.pagina.find_child("Lista_" + k, true, false)
		if not comprobar(o != null, "orden", "no está la lista de " + k): continue
		comprobar(textos_de(o) == de[k], "orden", "%s sale así: %s" % [k, textos_de(o)])
		comprobar(o.get_selected_id() == int(Ajustes.v[k]), "orden", "%s enseña %d y vale %d" % [k, o.get_selected_id(), Ajustes.v[k]])
		if k == "calidad": continue      # al elegirla se rehace la página
		var antes: Dictionary = Ajustes.v.duplicate()
		for i in o.item_count:
			o.item_selected.emit(i)
			comprobar(int(Ajustes.v[k]) == int(valores.get(k, range(o.item_count))[i]), "orden", "%s: «%s» guarda %d" % [k, o.get_item_text(i), Ajustes.v[k]])
		Ajustes.v = antes
		Ajustes.cambiado.emit()
	var r: OptionButton = u.pagina.find_child("Resolucion", true, false)
	var altos := textos_de(r).map(func(t: String) -> int: return int(t.get_slice(" × ", 0)))
	var bien := altos.duplicate()
	bien.sort()
	comprobar(altos == bien and r.get_item_text(r.item_count - 1).ends_with("(su pantalla)"), "orden", "las resoluciones salen así: %s" % [textos_de(r)])
	print("ORDEN resoluciones ", textos_de(r))

func i_fichas() -> void:
	var u = mundo.interfaz
	for i in mundo.puntos.size():
		mundo.ir_a(i)
		await esperar(4)
		comprobar(u.cercano == i, "ofrece", "en %s se ofrece %s" % [mundo.puntos[i].id, mundo.puntos[u.cercano].id if u.cercano >= 0 else "nada"])
		await pulsar("usar")
		comprobar(u.estado == "ficha", "ficha", "la tecla no abre la ficha de %s (%s)" % [mundo.puntos[i].id, u.estado])
		u.ficha(i)
		await esperar(8)
		cabe_en_pantalla("ficha " + mundo.puntos[i].id)
		if i in [4, 10] or mundo.puntos[i].has("imagen"): await foto("i_ficha_%d" % i)
		if mundo.puntos[i].has("imagen"): comprobar(u.pagina.find_child("Foto", true, false) != null, "foto", "la ficha de %s no enseña su foto" % mundo.puntos[i].id)
		await pulsar("usar")
		comprobar(u.estado == "", "ficha", "la tecla no cierra la ficha de %s" % mundo.puntos[i].id)
		u.jugar()
	comprobar(mundo.interfaz.vistos_aqui() == mundo.puntos.size(), "vistos", "%d de %d" % [mundo.interfaz.vistos_aqui(), mundo.puntos.size()])

func i_teclas() -> void:
	var u = mundo.interfaz
	u.jugar()
	for t in [["pausa", "pausa"], ["pausa", ""], ["mapa", "mapa"], ["mapa", ""], ["pausa", "pausa"], ["ui_cancel", ""], ["mapa", "mapa"], ["ui_cancel", ""], ["viajar", "viaje"], ["viajar", ""], ["viajar", "viaje"], ["ui_cancel", ""]]:
		await pulsar(t[0])
		comprobar(u.estado == t[1], "tecla", "%s lleva a «%s» y debía llevar a «%s»" % [t[0], u.estado, t[1]])
	comprobar(not get_tree().paused, "pausa", "el juego se queda parado al volver")
	# ninguna tecla ni botón del mando hace dos cosas a la vez
	var usadas := {}
	for a in ["adelante", "atras", "izquierda", "derecha", "correr", "vista", "usar", "mapa", "pausa", "linterna", "viajar", "hora", "letreros"]:
		for e in InputMap.action_get_events(a):
			var n := ("tecla %d" % e.physical_keycode) if e is InputEventKey else (("botón %d" % e.button_index) if e is InputEventJoypadButton else "")
			if n == "": continue
			comprobar(not usadas.has(n), "tecla", "%s está en %s y en %s" % [n, a, usadas.get(n, "")])
			usadas[n] = a

func i_calidades() -> void:
	var u = mundo.interfaz
	# cada nombre de la lista pone su nivel, también los que no van por orden de número
	for i in Ajustes.ORDEN_CALIDADES.size():
		u.opciones()
		await esperar(4)
		u.sel_calidad.item_selected.emit(i)
		await esperar(4)
		comprobar(Ajustes.v.calidad == Ajustes.ORDEN_CALIDADES[i] and u.sel_calidad.get_item_text(u.sel_calidad.selected) == Ajustes.NOMBRES_CALIDADES[Ajustes.v.calidad], "calidad", "la opción %d de la lista pone %s" % [i, Ajustes.v.calidad])
		if Ajustes.v.calidad == Ajustes.ULTRA:      # en Ultra todo va en lo más alto de su lista
			for q in ["suavizado", "sombras", "oclusion", "vegetacion", "detalle"]:
				var o: OptionButton = u.pagina.find_child("Lista_" + q, true, false)
				comprobar(o != null and o.selected == o.item_count - 1, "ultra", "con Ultra, %s no está en lo más alto" % q)
			comprobar(Ajustes.v.reflejos and Ajustes.v.niebla and is_equal_approx(Ajustes.v.escala, 1.0), "ultra", "con Ultra hay algo apagado o menos resolución")
	# el menú de viajar: una sola ficha a la vista y siempre el mismo tamaño
	u.viaje()
	for q in 4: await get_tree().process_frame
	var pila: Control = u.pagina.find_child("Detalles", true, false)
	if comprobar(pila != null and pila.get_child_count() > 1, "viaje", "faltan las fichas de las épocas"):
		var tam: Vector2 = u.pagina.size
		var alto: float = pila.size.y
		for b: Node in u.pagina.find_children("*", "Button", true, false):
			b.grab_focus()
			for q in 3: await get_tree().process_frame
			comprobar(u.pagina.size == tam and pila.size.y == alto, "viaje", "el menú cambia de tamaño en «%s»" % b.text)
			comprobar(pila.get_children().filter(func(x: Control) -> bool: return x.modulate.a > 0.5).size() == 1, "viaje", "no hay justo una ficha a la vista en «%s»" % b.text)
	u.jugar()
	for k in [0, 1, 2, 3, 5, 3]:
		Ajustes.poner("calidad", k)
		await esperar(40)
		await foto("i_calidad_%d" % k)
		comprobar(is_equal_approx(get_viewport().scaling_3d_scale, Ajustes.escala_real()) and Ajustes.v.escala == Ajustes.CALIDADES[k].escala, "calidad", "la escala 3D no cambia al poner %s" % NOMBRES[k])

## Espera a que se haya puesto la hora pedida con la tecla
func hora_lista() -> void:
	for i in 600:
		await cuadro()
		if mundo.hora_pedida < 0: return
	fallo("hora", "la hora pedida no llega a ponerse")

func i_hora() -> void:
	var u = mundo.interfaz
	Ajustes.poner("hora", 0)
	await esperar(10)
	var sol_antes: Vector3 = mundo.sol.global_basis.z
	Ajustes.poner("hora", 1)
	await esperar(60)
	await foto("i_manana")
	comprobar(sol_antes.distance_to(mundo.sol.global_basis.z) > 0.2, "hora", "el sol no se mueve al elegir la mañana")
	Ajustes.poner("hora", 2)
	await esperar(60)
	await foto("i_noche")
	comprobar(mundo.sol.light_energy < 0.2, "hora", "de noche sigue habiendo sol")
	# con la tecla y con el mando: mañana, tarde, noche y vuelta a empezar
	Ajustes.poner("hora", 1)
	u.jugar()
	await esperar(5)
	for q in [["hora", 0, "Tarde"], ["hora", 2, "Noche"], ["", 1, "Mañana"], ["", 0, "Tarde"]]:
		if q[0] != "": await pulsar(q[0])
		else:
			var e := InputEventJoypadButton.new()
			e.button_index = JOY_BUTTON_DPAD_RIGHT
			await suceso(e)
		comprobar(u.momento.visible and u.momento.text.ends_with(q[2]), "hora", "el aviso dice «%s» y debía decir %s" % [u.momento.text, q[2]])
		await hora_lista()
		comprobar(int(Ajustes.v.hora) == q[1] and mundo.hora_puesta == q[1], "hora", "se pide %s y queda %d" % [q[2], Ajustes.v.hora])
		var luz: Texture2D = mundo.materiales[0].get_shader_parameter("luz_tex")
		comprobar(luz != null and luz.resource_path.contains("/%s0" % mundo.HORAS[q[1]].luz), "hora", "la luz de los muros es %s" % (luz.resource_path if luz else "ninguna"))
		await esperar(20)
		await foto("i_tecla_" + String(mundo.HORAS[q[1]].luz))
	for i in 200: if u.momento.visible: await cuadro()
	comprobar(not u.momento.visible, "hora", "el aviso no se va")
	# dos toques seguidos: vale el último. Y si mientras tanto se elige otra en Opciones, manda esa
	Ajustes.poner("hora", 1)
	mundo.pasar_hora()
	mundo.pasar_hora()
	await hora_lista()
	comprobar(int(Ajustes.v.hora) == 2, "hora", "con dos toques desde la mañana queda %d" % Ajustes.v.hora)
	mundo.pasar_hora()
	Ajustes.poner("hora", 0)
	await hora_lista()
	comprobar(int(Ajustes.v.hora) == 0, "hora", "lo elegido en Opciones se pierde: queda %d" % Ajustes.v.hora)
	u.opciones()
	await pulsar("hora")
	comprobar(mundo.hora_pedida < 0 and int(Ajustes.v.hora) == 0, "hora", "la tecla cambia la hora con un menú abierto")
	u.jugar()

## Hacia dónde alumbra, con la cámara detrás, de lado y delante de quien la lleva, y desde dónde sale la luz
func i_linterna() -> void:
	var u = mundo.interfaz
	var j: Jugador = mundo.jugador
	var hoy: bool = mundo.epocas.actual == "hoy"
	Ajustes.poner("hora", 2)
	u.jugar()
	j.colocar(mundo.inicio, mundo.guinada_inicio)
	await esperar(60)
	await pulsar("linterna")
	await esperar(20)
	comprobar(mundo.linterna.visible, "linterna", "la tecla no enciende la linterna")
	await foto("i_linterna")
	await pulsar("linterna")
	comprobar(not mundo.linterna.visible, "linterna", "la tecla no apaga la linterna")
	j.set_physics_process(false)
	await pulsar("linterna")
	for pri in [false, true]:
		j.primera = pri
		for q in [["espaldas", 0.0], ["sesgo", 45.0], ["lado", 90.0], ["frente", 180.0], ["otro_lado", -90.0]]:
			if pri and q[0] != "espaldas": continue
			j.guinada = mundo.guinada_inicio + deg_to_rad(q[1])
			for c in [["", -0.08], ["_arriba", 1.25]]:
				if c[0] != "" and q[0] in ["sesgo", "otro_lado"]: continue
				j.cabeceo = c[1]
				await esperar(70)
				var cam := j.camara.global_transform
				var haz: Vector3 = -mundo.linterna.global_basis.z
				var cuerpo := j.modelo.global_basis.z
				var g := rad_to_deg(Vector2(haz.x, haz.z).angle_to(Vector2(cuerpo.x, cuerpo.z)))
				var que := "%s%s" % ["primera" if pri else String(q[0]), c[0]]
				print("LINTERNA|%s|%s|haz %s|cuerpo %s|se aparta %.0f|sale de %s" % [epoca(), que, haz.snappedf(0.01), cuerpo.snappedf(0.01), g, (mundo.linterna.global_position - j.global_position).snappedf(0.01)])
				if pri: comprobar(haz.dot(-cam.basis.z) > 0.99, "linterna", "en primera persona no alumbra donde se mira")
				else:
					comprobar(absf(g) < 22.0 and (absf(g) < 1.0 or q[0] in ["espaldas", "sesgo"]), "linterna", "%s: el haz se aparta %.0f grados del cuerpo" % [que, g])
					if q[0] == "frente" and c[0] == "":
						var h: Vector3 = cam.origin - mundo.linterna.global_position
						h.y = 0.0
						comprobar(Vector3(haz.x, 0, haz.z).normalized().dot(h.normalized()) > 0.9, "linterna", "con la cámara delante, el haz no viene hacia ella")
				comprobar(absf(haz.y - sin(clampf(j.cabeceo, -0.7, 1.45))) < 0.1, "linterna", "%s: arriba y abajo no sigue a la vista (%.2f)" % [que, haz.y])
				if hoy and not pri: comprobar(mundo.linterna.global_position.distance_to(mundo.protagonista._tubo.global_position) < 0.12, "linterna", "la luz no sale de la linterna que lleva en la mano")
				if not hoy:
					var p = mundo.protagonista
					comprobar(p.luz.visible and p.luz.global_position.distance_to(p._punto.global_position) < (0.25 if pri else 0.08), "linterna", "la luz de la llama no nace del %s" % p.nombre_luz())
					if not pri: comprobar(p.luz.global_position.distance_to(j.global_position + ARRIBA * 1.2) < 0.9, "linterna", "el %s no va con el personaje" % p.nombre_luz())
				await foto("i_linterna_" + que)
	j.primera = false
	# al volverse el cuerpo, el haz va con él, sin saltos
	j.guinada = mundo.guinada_inicio + PI
	j.cabeceo = -0.08
	var ant: Vector3 = -mundo.linterna.global_basis.z
	var salto := 0.0
	for i in 120:
		j.modelo.rotation.y += PI / 120.0
		await cuadro()
		var z: Vector3 = -mundo.linterna.global_basis.z
		if i > 1: salto = maxf(salto, rad_to_deg(z.angle_to(ant)))
		ant = z
	comprobar(salto < 6.0, "linterna", "al volverse, el haz salta %.1f grados en un cuadro" % salto)
	# y al dar la vuelta la cámara tampoco salta
	salto = 0.0
	for i in 180:
		j.guinada += TAU / 180.0
		await cuadro()
		var z: Vector3 = -mundo.linterna.global_basis.z
		if i > 1: salto = maxf(salto, rad_to_deg(z.angle_to(ant)))
		ant = z
	comprobar(salto < 6.0, "linterna", "al girar la cámara, el haz salta %.1f grados en un cuadro" % salto)
	if hoy:      # el secreto de la mesa mira si el haz da en la cúpula: también en tercera persona, con el cuerpo vuelto a cualquier lado
		var s = mundo.get_children().filter(func(n: Node) -> bool: return n.has_method("alumbra_cupula"))
		if s:
			j.colocar(Vector3(0, 0.6, 0), 0.0)
			for q in [0.0, 90.0, 180.0]:
				j.guinada = deg_to_rad(q)
				j.cabeceo = 1.35
				await esperar(50)
				comprobar(s[0].alumbra_cupula(), "linterna", "en tercera persona, mirando arriba con la cámara a %d grados, no alumbra la cúpula" % q)
			await foto("i_linterna_cupula")
		# de cara a un pilar y pegado a él, la luz no queda dentro de la piedra
		j.colocar(Vector3(2.01, 0.05, -2.01), deg_to_rad(315.0))
		await esperar(50)
		var luz_en: Vector3 = mundo.linterna.global_position
		var de := Vector3(j.global_position.x, luz_en.y, j.global_position.z)
		comprobar(mundo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, luz_en, 1)).is_empty(), "linterna", "pegado a un pilar, la luz sale de dentro de la piedra")
	j.set_physics_process(true)
	await pulsar("linterna")
	Ajustes.poner("hora", 0)

## Lo que hay sobre la imagen mientras se juega
func a_la_vista() -> Array:
	var u = mundo.interfaz
	var l := []
	for n in ["aviso", "ayuda", "marca", "fps", "mira", "rotulo_obra", "momento", "recordatorio"]:
		if u.get(n).is_visible_in_tree() and u.get(n).modulate.a > 0.01: l.append(n)
	if u.marcas.any(func(m: Node3D) -> bool: return m.visible): l.append("marcas")
	return l

func letrero_dentro(n: String) -> void:
	var u = mundo.interfaz
	var c: Control = u.get(n)
	if not c.is_visible_in_tree(): return
	var r := c.get_global_rect()
	comprobar(r.position.x >= -0.5 and r.position.y >= -0.5 and r.end.x <= u.raiz.size.x + 0.5 and r.end.y <= u.raiz.size.y + 0.5, "letrero", "%s se sale: %s en %s" % [n, r, u.raiz.size])

func i_letreros() -> void:
	var u = mundo.interfaz
	var j: Jugador = mundo.jugador
	u.jugar()
	for pri in [false, true]:
		j.primera = pri
		mundo.ir_a(1)
		await esperar(40)
		for mando in [false, true]:
			u.con_mando = mando
			await esperar(8)
			var l := a_la_vista()
			comprobar("ayuda" in l and "marca" in l and "aviso" in l and ("mira" in l) == pri and not "recordatorio" in l, "letreros", "se ven %s" % [l])
			for n in ["aviso", "ayuda", "marca", "rotulo_obra"]: letrero_dentro(n)
			for par in [["ayuda", "aviso"], ["ayuda", "rotulo_obra"], ["aviso", "rotulo_obra"]]:
				if par[0] in l and par[1] in l: comprobar(not u.get(par[0]).get_global_rect().intersects(u.get(par[1]).get_global_rect()), "letreros", "%s y %s se pisan (%s persona, %s)" % [par[0], par[1], "primera" if pri else "tercera", "mando" if mando else "teclado"])
			await foto("i_letreros_%s_%s" % ["1p" if pri else "3p", "mando" if mando else "teclado"])
		u.con_mando = false
		await pulsar("letreros")
		await esperar(8)
		comprobar(not Ajustes.v.letreros and a_la_vista() == ["recordatorio"], "letreros", "ocultos, aún se ven %s" % [a_la_vista()])
		letrero_dentro("recordatorio")
		await foto("i_ocultos_%s" % ["1p" if pri else "3p"])
		Ajustes.poner("mostrar_fps", true)
		await esperar(3)
		comprobar(a_la_vista() == ["fps", "recordatorio"], "letreros", "con los fotogramas pedidos se ven %s" % [a_la_vista()])
		Ajustes.poner("mostrar_fps", false)
		comprobar(u.cercano == 1, "letreros", "ocultos, no se ofrece el punto de al lado")
		await pulsar("usar")
		comprobar(u.estado == "ficha", "letreros", "ocultos, la tecla no abre la ficha")
		await pulsar("usar")
		comprobar(u.estado == "", "letreros", "ocultos, la tecla no cierra la ficha")
		# lo que ponga otro guion en el aviso tampoco sale
		u.aviso.visible = true
		comprobar(not "aviso" in a_la_vista(), "letreros", "el aviso puesto por otro guion se ve")
		if pri:      # con el mando
			var e := InputEventJoypadButton.new()
			e.button_index = JOY_BUTTON_DPAD_DOWN
			await suceso(e)
			u.con_mando = false
		else: await pulsar("letreros")
		await esperar(8)
		comprobar(Ajustes.v.letreros and "ayuda" in a_la_vista() and not "recordatorio" in a_la_vista(), "letreros", "la misma tecla no los devuelve: %s" % [a_la_vista()])
	j.primera = false
	# se guarda, y un archivo de antes, que no lo trae, los deja puestos
	var cfg := salida + "/ajustes_letreros.cfg"
	var guardada: Dictionary = Ajustes.v.duplicate()
	Ajustes.v.letreros = false
	Ajustes.guardar(cfg)
	Ajustes.v = Ajustes.DEFECTO.duplicate()
	Ajustes.leer(cfg)
	comprobar(Ajustes.v.letreros == false, "letreros", "no se guarda")
	var f := FileAccess.open(cfg, FileAccess.WRITE)
	f.store_string("[ajustes]\n\ncalidad=4\nhora=2\nsuavizado=0\nlimite_fps=0\nepoca=1\n")
	f.close()
	Ajustes.leer(cfg)
	comprobar(Ajustes.v.letreros == true and Ajustes.v.hora == 2 and Ajustes.v.suavizado == 0 and Ajustes.v.limite_fps == 0 and Epocas.ORDEN[Ajustes.v.epoca] == "a770", "antiguo", "un archivo de antes se lee mal: %s" % [Ajustes.v])
	DirAccess.remove_absolute(cfg)
	Ajustes.v = guardada
	Ajustes.poner("letreros", true)

func i_secreto() -> void:
	var u = mundo.interfaz
	var textos: Dictionary = load("res://guiones/secreto_mesa.gd").get_script_constant_map()
	if not comprobar(textos.get("PISTA") is String and textos.get("SOLUCION") is Array and textos.get("SOLUCION", []).size() > 0, "secreto", "faltan PISTA y SOLUCION en secreto_mesa.gd"): return
	for desde in ["menu_principal", "pausa"]:
		u.call(desde)
		await esperar(4)
		var b: Array = u.pagina.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == "Un secreto")
		if not comprobar(b.size() == 1, "secreto", "no está en " + desde): continue
		b[0].pressed.emit()
		await esperar(12)
		var pasos: Control = u.pagina.find_child("Pasos", true, false)
		var ver: Button = u.pagina.find_child("Mostrar", true, false)
		comprobar(u.estado == "secreto" and pasos and not pasos.is_visible_in_tree() and ver.is_visible_in_tree(), "secreto", "los pasos se ven sin pedirlos")
		cabe_en_pantalla("secreto")
		ver.grab_focus()
		await pulsar("ui_accept")
		await esperar(12)
		comprobar(pasos.is_visible_in_tree() and not ver.is_visible_in_tree(), "secreto", "el botón no enseña los pasos")
		var f := get_viewport().gui_get_focus_owner()
		comprobar(f != null and u.pagina.is_ancestor_of(f) and f.is_visible_in_tree(), "foco", "tras enseñar los pasos no queda ningún botón elegido")
		cabe_en_pantalla("secreto con los pasos")
		await foto("i_secreto_pasos")
		u.volver()
		await esperar(3)
		comprobar(u.estado == ("inicio" if desde == "menu_principal" else "pausa"), "secreto", "al volver se va a «%s»" % u.estado)
		u.secreto()
		await esperar(3)
		comprobar(not u.pagina.find_child("Pasos", true, false).is_visible_in_tree(), "secreto", "al abrirlo otra vez los pasos ya se ven")

## Fichas con foto: apaisada, de pie, cuadrada, sin pie y con el texto más largo. Las de verdad ya se miran en «fichas»
func i_fotos() -> void:
	var u = mundo.interfaz
	var largo := 0
	for i in mundo.puntos.size():
		if String(mundo.puntos[i].texto + mundo.puntos[i].desacuerdo).length() > String(mundo.puntos[largo].texto + mundo.puntos[largo].desacuerdo).length(): largo = i
	var de_antes: Dictionary = mundo.puntos[largo]
	for q in [["apaisada", Vector2i(1500, 1000)], ["de_pie", Vector2i(900, 1400)], ["muy_ancha", Vector2i(2400, 700)], ["pequena", Vector2i(300, 220)]]:
		var im := Image.create(q[1].x, q[1].y, false, Image.FORMAT_RGB8)
		im.fill(Color(0.55, 0.5, 0.42))
		im.fill_rect(Rect2i(q[1] / 4, q[1] / 2), Color(0.3, 0.27, 0.22))
		var ruta: String = salida + "/foto_%s.res" % q[0]
		ResourceSaver.save(ImageTexture.create_from_image(im), ruta)
		var p := de_antes.duplicate()
		p.imagen = {"archivo": ruta, "pie": "" if q[0] == "pequena" else "Imagen de ensayo, solo para esta prueba. Autor, año y licencia de la foto, con un pie bastante largo para ver que baja de renglón y que no se sale por ningún lado."}
		mundo.puntos[largo] = p
		u.ficha(largo)
		await esperar(12)
		cabe_en_pantalla("ficha con foto " + q[0])
		var f: TextureRect = u.pagina.find_child("Foto", true, false)
		if comprobar(f != null, "foto", "no sale la foto " + q[0]):
			comprobar(absf(f.size.x / f.size.y - float(q[1].x) / q[1].y) < 0.02 and maxf(f.size.x, f.size.y) >= 250.0, "foto", "%s mide %s" % [q[0], f.size])
		await foto("i_foto_" + q[0])
		u.jugar()
		DirAccess.remove_absolute(ruta)
	mundo.puntos[largo] = de_antes

## Lo que tarda el peor cuadro al pasar el momento del día y al ocultar los letreros, a velocidad normal
func tirones_hora() -> void:
	if not comprobar(fps_fijo == 0, "tirones", "con --fixed-fps no se puede medir"): return
	var u = mundo.interfaz
	u.jugar()
	await esperar(200)
	for q in ["nada", "hora", "hora", "hora", "hora", "hora", "hora", "letreros", "letreros"]:
		var peor := 0
		var t0 := Time.get_ticks_usec()
		var ant := t0
		var puesta := 0
		if q == "hora": mundo.pasar_hora()
		elif q == "letreros": Ajustes.poner("letreros", not Ajustes.v.letreros)
		for i in 240:
			await cuadro()
			var a := Time.get_ticks_usec()
			peor = maxi(peor, a - ant)
			ant = a
			if puesta == 0 and mundo.hora_pedida < 0: puesta = a - t0
		print("TIRON|%s|%s|%s|peor cuadro %.0f ms|puesta en %.0f ms" % [epoca(), q, mundo.HORAS[Ajustes.v.hora].nombre, peor / 1000.0, puesta / 1000.0])
		comprobar(peor < 250000, "tirones", "%s para el juego %.0f ms" % [q, peor / 1000.0])

## Apunta a qué tamaño dibuja de verdad la gráfica la imagen 3D
class Medidor extends CompositorEffect:
	var tam := Vector2i.ZERO
	var salida := Vector2i.ZERO
	func _init() -> void: effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	func _render_callback(_tipo: int, d: RenderData) -> void:
		var b := d.get_render_scene_buffers() as RenderSceneBuffersRD
		if b:
			tam = b.get_internal_size()
			salida = b.get_target_size()

func suceso(e: InputEvent) -> void:
	for s in [true, false]:
		var c := e.duplicate()
		c.pressed = s
		Input.parse_input_event(c)
		await esperar(4)

func lista_resolucion() -> OptionButton:
	var u = mundo.interfaz
	u.volver_a = "pausa"
	u.opciones()
	await esperar(6)
	return u.pagina.find_child("Resolucion", true, false)

## La lista «Resolución» de Opciones. La ventana de la prueba hace de pantalla
func resoluciones() -> void:
	var de := {Vector2i(2560, 1440): [1920, 1600, 1366, 1280], Vector2i(1920, 1080): [1600, 1366, 1280, 1024, 960], Vector2i(3840, 2160): [3200, 2560, 1920, 1600, 1366, 1280],
		Vector2i(2560, 1600): [1920, 1680, 1440, 1280], Vector2i(1920, 1200): [1680, 1440, 1280, 1024, 960], Vector2i(3440, 1440): [2560, 1920, 1720], Vector2i(1366, 768): [1280, 1024, 960],
		Vector2i(5120, 1440): [3840, 2560], Vector2i(1280, 1024): [960, 854, 640], Vector2i(1080, 1920): [810, 720, 540]}
	for p: Vector2i in de:
		var l: Array[Vector2i] = Ajustes.resoluciones(p)
		comprobar(l[0] == p and l.slice(1).map(func(r: Vector2i) -> int: return r.x) == de[p], "lista", "%s ofrece %s" % [p, l])
		for i in l.size():
			comprobar(Ajustes.escala_de(l[i], p) >= 0.333 and (i == 0 or (l[i].x < l[i - 1].x and l[i].y < l[i - 1].y)), "lista", "%s no vale en %s" % [l[i], p])
		# cualquier porcentaje antiguo cae en una de la lista, sin otra más cerca
		for c in range(50, 101):
			Ajustes.v.escala = c / 100.0
			var r: Vector2i = Ajustes.resolucion(p)
			comprobar(r in l and l.all(func(q: Vector2i) -> bool: return absf(Ajustes.escala_de(q, p) - c / 100.0) >= absf(Ajustes.escala_de(r, p) - c / 100.0) - 0.001), "antiguo", "%d %% en %s da %s" % [c, p, r])
		# las calidades, de menos a más
		var antes := 0
		for c in 4:
			Ajustes.v.escala = Ajustes.CALIDADES[c].escala
			var r: Vector2i = Ajustes.resolucion(p)
			comprobar(r in l and r.y >= antes and (c < 2 or r == p), "calidad", "%s en %s da %s" % [NOMBRES[c], p, r])
			antes = r.y
			print("RESOLUCION|%s|%s|%s" % [p, NOMBRES[c], r])
	# en ventana nunca se sale, y mantiene la proporción
	for q in [[Vector2i(1920, 1080), Vector2i(2544, 1353), Vector2i(1920, 1080)], [Vector2i(1366, 768), Vector2i(1264, 641), Vector2i(1140, 641)]]:
		comprobar(Ajustes.encajar(q[0], q[1]) == q[2], "encajar", "%s en %s da %s" % [q[0], q[1], Ajustes.encajar(q[0], q[1])])
	# guardar y volver a leer, en un archivo de la prueba; y uno antiguo con el porcentaje
	var guardada: Dictionary = Ajustes.v.duplicate()
	var cfg := salida + "/ajustes_prueba.cfg"
	Ajustes.v.escala = 0.625
	Ajustes.v.calidad = 4
	Ajustes.guardar(cfg)
	Ajustes.v = Ajustes.DEFECTO.duplicate()
	Ajustes.leer(cfg)
	comprobar(is_equal_approx(Ajustes.v.escala, 0.625) and Ajustes.v.calidad == 4 and Ajustes.resolucion(Vector2i(2560, 1440)) == Vector2i(1600, 900), "reinicio", "vuelve con %s" % Ajustes.v.escala)
	for par in [["0.77", Vector2i(1920, 1080)], ["0.5", Vector2i(1280, 720)], ["1.0", Vector2i(2560, 1440)], ["0.0", Vector2i(1280, 720)], ["nan", Vector2i(2560, 1440)], ['"grande"', Vector2i(2560, 1440)]]:
		var f := FileAccess.open(cfg, FileAccess.WRITE)
		f.store_string("[ajustes]\n\ncalidad=4\nescala=%s\n" % par[0])
		f.close()
		Ajustes.leer(cfg)
		comprobar(Ajustes.resolucion(Vector2i(2560, 1440)) == par[1], "antiguo", "escala=%s da %s" % [par[0], Ajustes.resolucion(Vector2i(2560, 1440))])
	DirAccess.remove_absolute(cfg)
	Ajustes.v = guardada
	Ajustes.poner("calidad", 3)
	# en el menú, con teclado, mando y ratón, y mirando el tamaño dibujado
	var medidor := Medidor.new()
	if not sin_ventana:
		var c := Compositor.new()
		c.compositor_effects = [medidor]
		mundo.jugador.camara.compositor = c
	var l: Array[Vector2i] = Ajustes.resoluciones()
	var w := get_window().size
	for suavizado in [1, 2]:      # FSR 2 y FSR
		Ajustes.poner("suavizado", suavizado)
		for i in range(l.size() - 1, -1, -1):
			var o := await lista_resolucion()
			if not comprobar(o != null and o.item_count == l.size() and o.get_item_text(l.size() - 1).ends_with("(su pantalla)"), "lista", "no está en Opciones"): return
			var modo: int = i % 3
			var fila: int = l.size() - 1 - i      # la lista va de menor a mayor
			var ya := o.selected
			if modo < 2:
				var bajar: InputEvent = InputEventKey.new() if modo == 0 else InputEventJoypadButton.new()
				var subir := bajar.duplicate()
				var aceptar := bajar.duplicate()
				if modo == 0:
					bajar.keycode = KEY_DOWN
					subir.keycode = KEY_UP
					aceptar.keycode = KEY_ENTER
				else:
					bajar.button_index = JOY_BUTTON_DPAD_DOWN
					subir.button_index = JOY_BUTTON_DPAD_UP
					aceptar.button_index = JOY_BUTTON_A
				o.grab_focus()
				await suceso(aceptar)
				comprobar(o.get_popup().visible, "abrir", "la lista no se abre con %s" % ["teclado", "mando"][modo])
				if suavizado == 1 and i == l.size() - 2: await foto("r_lista_%dx%d" % [w.x, w.y])
				for k in absi(fila - ya): await suceso(bajar if fila > ya else subir)
				await suceso(aceptar)
			else:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.position = get_viewport().get_screen_transform() * o.get_global_rect().get_center()
				await suceso(e)
				await esperar(15)
				comprobar(o.get_popup().visible, "abrir", "la lista no se abre con el ratón")
				if suavizado == 1: await foto("r_lista_raton_%dx%d" % [w.x, w.y])
				var pp := o.get_popup()
				e.position = get_viewport().get_screen_transform() * (Vector2(pp.position) + Vector2(pp.size.x * 0.4, pp.size.y * (fila + 0.5) / l.size()))
				var m := InputEventMouseMotion.new()
				m.position = e.position
				Input.parse_input_event(m)
				await esperar(4)
				await suceso(e)
			await esperar(20)
			comprobar(o.selected == fila and Ajustes.resolucion() == l[i], "elegir", "se pide %s y queda %s" % [l[i], Ajustes.resolucion()])
			cabe_en_pantalla("opciones")
			if sin_ventana: continue
			print("DIBUJADO|%s|pedida %s|imagen 3D %s|ventana %s" % [["", "FSR 2", "FSR"][suavizado], l[i], medidor.tam, medidor.salida])
			comprobar(medidor.salida == w and absi(medidor.tam.y - l[i].y) <= 1 and absf(medidor.tam.x - l[i].x) <= l[i].x * 0.015, "dibujado", "se pide %s y se dibuja %s en %s" % [l[i], medidor.tam, medidor.salida])
			if suavizado == 1:
				mundo.interfaz.jugar()
				await esperar(30)
				await foto("r_%dx%d" % [l[i].x, l[i].y])
				mundo.interfaz.pausa()
	mundo.interfaz.jugar()
	if sin_ventana: return
	# al límite: el triple, que es lo que pide una pantalla 4K a 1280 × 720
	for suavizado in [1, 2]:
		Ajustes.poner("suavizado", suavizado)
		get_window().scaling_3d_scale = 1.0 / 3.0
		await esperar(40)
		await foto("r_triple_%d" % suavizado)
		comprobar(absi(medidor.tam.y - w.y / 3) <= 1, "triple", "se dibuja %s" % medidor.tam)
	# la ventana cambia de verdad de tamaño, fuera de la pantalla
	Ajustes.poner("calidad", 3)
	var sitio := get_window().position
	get_window().borderless = false
	for r: Vector2i in [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080)]:
		var util := Rect2i(-4000, 0, 1600, 900)
		Ajustes.poner_ventana(r, util)
		await esperar(12)
		var fuera := Rect2i(DisplayServer.window_get_position_with_decorations(), DisplayServer.window_get_size_with_decorations())
		print("VENTANA|%s|dentro %s|con marco %s|3D %s" % [r, get_window().size, fuera, medidor.tam])
		comprobar(util.encloses(fuera), "ventana", "%s se sale: %s" % [r, fuera])
		comprobar(get_window().size == r or r.x == 1920, "ventana", "mide %s y se pedía %s" % [get_window().size, r])
		comprobar(medidor.tam == get_window().size, "ventana", "la imagen 3D es %s" % medidor.tam)
	get_window().borderless = true
	get_window().size = w
	get_window().position = sitio
	mundo.jugador.camara.compositor = null
	await esperar(8)

## El límite de fotogramas, medido en tiempo real (sin --fixed-fps, que lo anula)
func fotogramas() -> void:
	if not comprobar(fps_fijo == 0, "limite_fps", "con --fixed-fps no se puede medir"): return
	for i in Ajustes.LIMITES.size():
		Ajustes.poner("limite_fps", i)
		Ajustes.limitar()
		await esperar(20)
		var t0 := Time.get_ticks_usec()
		var n := 0
		while Time.get_ticks_usec() - t0 < 2000000:
			await cuadro()
			n += 1
		var f := n * 1e6 / (Time.get_ticks_usec() - t0)
		print("LIMITE %d -> %.1f fps" % [Ajustes.LIMITES[i], f])
		if i > 0: comprobar(f < Ajustes.LIMITES[i] * 1.03, "limite_fps", "con el límite en %d va a %.0f" % [Ajustes.LIMITES[i], f])
	Engine.max_fps = 0

## Paseo a velocidad normal de fuera adentro, para grabar imagen y sonido
func paseo() -> void:
	var j: Jugador = mundo.jugador
	j.usar_guion = true
	j.colocar(mundo.inicio, 0.0)
	for k in range(1, 9):
		var m := Vector2(RUTA[k][0], RUTA[k][1])
		var llega := false
		for paso in 900:
			await get_tree().physics_frame
			latido = Engine.get_process_frames()
			var d := m - Vector2(j.global_position.x, j.global_position.z)
			if d.length() < 0.25:
				llega = true
				break
			j.guion_mov = Vector3(d.x, 0, d.y).normalized()
			j.guinada = lerp_angle(j.guinada, atan2(-d.x, -d.y), 0.03)
		comprobar(llega, "paseo", "no llega a %s" % m)
		print("PASEO t=%.1f z=%.1f dentro=%.2f" % [Engine.get_process_frames() / 30.0, j.global_position.z, mundo.dentro])

# ------------------------------------------------------------------ consultas de física sin crear objetos

var esp: PhysicsDirectSpaceState3D
var q_rayo := PhysicsRayQueryParameters3D.new()
var r_rayo := PhysicsIntersectRayResult3D.new()
var q_forma := PhysicsShapeQueryParameters3D.new()
var r_forma := PhysicsIntersectShapeResult3D.new()
var cuerpo_fino := CapsuleShape3D.new()      # si esto toca un muro, el cuerpo está metido en él
var cuerpo_real := CapsuleShape3D.new()
var cabe_rejilla := CapsuleShape3D.new()
var cabe_malla := CapsuleShape3D.new()
var bola := SphereShape3D.new()
var id_iglesia := 0
var id_debajo := 0

func espacio() -> PhysicsDirectSpaceState3D:
	return mundo.get_world_3d().direct_space_state

func rayo(a: Vector3, b: Vector3) -> bool:
	q_rayo.from = a
	q_rayo.to = b
	return esp.intersect_ray_into(q_rayo, r_rayo)

func choca(f: Shape3D, p: Vector3) -> bool:
	q_forma.shape = f
	q_forma.transform = Transform3D(Basis.IDENTITY, p)
	return esp.intersect_shape_into(q_forma, r_forma)

func suelo_en(x: float, z: float, y: float) -> float:
	if esp == null: esp = espacio()
	return r_rayo.position.y if rayo(Vector3(x, y + 1.75, z), Vector3(x, y - 30.0, z)) else NAN

func capsula(f: CapsuleShape3D, r: float, h: float) -> void:
	f.radius = r
	f.height = h

## Dentro del límite. Geometry2D.is_point_in_polygon, que es lo que usa el paisaje, se equivoca cuando su rayo pasa justo por un vértice
## (una vez cada millón de pasos, también en medio de la iglesia): si dice que no, se cuenta otra vez.
func dentro(p: Vector3) -> bool:
	# Geometry2D falla en algún punto suelto; en las épocas, donde se miran millones, decide solo la cuenta de cruces
	if epoca() == "hoy" and recinto().dentro_de_limites(p): return true
	var si := false
	if "LIMITE" in recinto():
		var b: Vector2 = recinto().LIMITE[-1]
		for a: Vector2 in recinto().LIMITE:
			if (a.y > p.z) != (b.y > p.z) and p.x < (b.x - a.x) * (p.z - a.y) / (b.y - a.y) + a.x: si = not si
			b = a
	return si

## Quita el paisaje si se pide, suelta lo que no se ve y pone la física a correr. Devuelve al personaje listo para el guion.
func preparar(par: PackedStringArray) -> Jugador:
	var j: Jugador = mundo.jugador
	mundo.interfaz.raiz.visible = false
	mundo.interfaz.set_process(false)
	if par[-1] == "edificio" and is_instance_valid(mundo.paisaje):
		mundo.paisaje.free()
		mundo.paisaje = null
	j.usar_guion = true
	capsula(cuerpo_real, 0.23, 1.74)
	capsula(cuerpo_fino, 0.15, 1.1)
	capsula(cabe_rejilla, 0.2, 1.14)
	capsula(cabe_malla, 0.24, 1.14)
	bola.radius = 0.06
	aligerar()
	await get_tree().physics_frame
	await get_tree().physics_frame
	esp = espacio()
	id_iglesia = mundo.cuerpo_iglesia.get_instance_id()
	acelerar()
	# a esta velocidad sonarían cientos de pasos a la vez: se cuentan todos y suena uno de cada quince
	var sonar: Callable = j.pasos
	j.pasos = func(p: Vector3, v: float) -> void:
		var s: String = mundo.sonido.suelo(p)
		pisadas[s] = pisadas.get(s, 0) + 1
		if int(pisadas[s]) % 15 == 1: sonar.call(p, v)
	var t := argumento("traza", OS.get_environment("TRAZA"))
	if t != "": traza = FileAccess.open(t, FileAccess.WRITE)
	await get_tree().physics_frame
	marca("listo")      # ya ha soltado la memoria que sobra: el lanzador puede abrir otro proceso
	return j

## Sin ventana sobra todo lo visible: al soltarlo cada proceso baja de 2 GB a 0,6 GB
func aligerar() -> void:
	if not sin_ventana or argumento("entero") != "": return
	var formas: int = mundo.find_children("*", "CollisionShape3D", true, false).size()
	for m: ShaderMaterial in mundo.materiales:
		for u in m.shader.get_shader_uniform_list():
			if m.get_shader_parameter(u.name) is Texture: m.set_shader_parameter(u.name, null)
	mundo.entorno.sky = null
	for n in mundo.find_children("*", "GeometryInstance3D", true, false):
		if (n is MeshInstance3D or n is MultiMeshInstance3D) and not mundo.jugador.is_ancestor_of(n) and n.get_child_count() == 0 and not de_alguien(n): n.free()
	comprobar(formas == mundo.find_children("*", "CollisionShape3D", true, false).size(), "aligerar", "se han perdido colisiones al soltar lo visible")

## Es de una persona de la época o la llama de una luz: su guion las sigue usando
func de_alguien(n: Node) -> bool:
	for l in mundo.epocas.luces: if l.llama == n: return true
	while n and n != mundo:
		if n is Figurante: return true
		n = n.get_parent()
	return false

## El paso de física tiene que seguir siendo el del juego (1/120 s). Con --fixed-fps el motor ya corre todo lo que puede;
## sin él se triplica la escala de tiempo y, a la vez, los pasos por segundo.
func acelerar() -> void:
	# nada se mueve salvo el personaje, que se mueve él solo: sin simular el espacio la trayectoria es idéntica y va cuatro veces más deprisa
	PhysicsServer3D.space_set_active(mundo.get_world_3d().space, false)
	if fps_fijo == 0:
		Engine.time_scale = 3.0
		Engine.physics_ticks_per_second = roundi(3.0 / paso_f)
		Engine.max_physics_steps_per_frame = 64

func normalizar() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = roundi(1.0 / paso_f)
	Engine.max_physics_steps_per_frame = 8
	PhysicsServer3D.space_set_active(mundo.get_world_3d().space, true)

# ------------------------------------------------------------------ vigilancia: qué se comprueba en cada paso de física

const LEVES := ["caida", "borde", "paso_cerrado", "colgado", "empujon"]      # se apuntan, pero no hacen fallar la prueba
const VENTANA := 120
var vistos := {}
var reloj := 0.0
var accion := ""
var ant := Vector3.ZERO
var mov_ant := Vector3.ZERO
var vent_y := PackedFloat32Array()
var vent_c := PackedFloat32Array()
var vent_p := PackedVector2Array()
var llenos := 0
var salto_y := NAN
var salto_p := Vector3.ZERO
var ymax := [-99.0, Vector3.ZERO]
var recorrida := 0.0
var traza: FileAccess
var tic := 0
var colocado := 0
var apretado := false               # se le ha colocado donde no cabe: el primer empujón que lo saca no es un salto
var colgado := 0
var cuadro_visto := 0
var tic_camara := 0
var pisadas := {}
var girando := false                # suma el ángulo recorrido alrededor de la iglesia
var giro_t := 0.0
var giro_ant := 0.0
var huella := 0                     # resumen de la trayectoria: dos pasadas iguales dan el mismo número

## Está subiendo un paso alto
func trepa(j: Jugador) -> bool:
	var t = j.get("_trepa")
	return t != null and t >= 0.0

func donde(p: Vector3) -> Vector3:
	return p.snapped(Vector3.ONE * 0.01)

func anotar(tipo: String, p: Vector3, extra: String) -> void:
	if ensayo:
		cazados[tipo] = cazados.get(tipo, 0) + 1
		return
	var k := "%s %d %d" % [tipo, roundi(p.x * 2), roundi(p.z * 2)]
	vistos[k] = vistos.get(k, 0) + 1
	if vistos[k] > 1: return
	var leve := tipo in LEVES
	print("SUCESO|%s|%.2f,%.2f,%.2f|%s|t=%.1f|%s|%s|repetir=%s" % [tipo, p.x, p.y, p.z, extra, reloj, accion, "NOTA" if leve else "FALLO", repetir])
	if leve: notas.append("%s en %s" % [tipo, donde(p)])
	else: fallos.append("%s en %s" % [tipo, donde(p)])

var sostenido := 0                  # pasos seguidos sin que el guion cambie el sentido del giro
var vira_ant := 0.0
func reiniciar_vigilancia(j: Jugador) -> void:
	sostenido = 0
	vira_ant = 0.0
	if not is_nan(salto_y) and salto_y - ant.y > 1.5: anotar("borde", salto_p, "sigue cayendo, %.1f m" % (salto_y - ant.y))
	ant = j.global_position
	mov_ant = Vector3.ZERO
	tic += VENTANA - tic % VENTANA      # las comprobaciones espaciadas caen siempre en los mismos pasos
	colocado = tic      # la cámara tarda un cuadro en llegar tras colocar al personaje
	tic_camara = tic
	llenos = 0
	colgado = 0
	salto_y = NAN
	if vent_y.is_empty():
		vent_y.resize(VENTANA)
		vent_c.resize(VENTANA)
		vent_p.resize(VENTANA)

## Veces que la altura cambia de sentido en el último segundo, sin contar cambios menores que "minimo"
func vaiven(v: PackedFloat32Array, minimo: float) -> int:
	var giros := 0
	var signo := 0
	var extremo := v[(tic + 1) % VENTANA]
	for k in range(2, VENTANA + 1):
		var y := v[(tic + k) % VENTANA]
		var d := y - extremo
		if signo == 0:
			if absf(d) > minimo:
				signo = 1 if d > 0.0 else -1
				extremo = y
		elif d * signo > 0.0: extremo = y
		elif absf(d) > minimo:
			giros += 1
			signo = -signo
			extremo = y
	return giros

## Un paso de física con todas las comprobaciones. Devuelve false si el personaje ha caído al vacío.
func paso_vigilado(j: Jugador) -> bool:
	await get_tree().physics_frame
	latido = Engine.get_process_frames()
	return vigilar(j)

func vigilar(j: Jugador) -> bool:
	var dt := get_physics_process_delta_time()
	var nuevo := Engine.get_process_frames() != cuadro_visto      # la cámara se ha movido desde el último paso
	cuadro_visto = Engine.get_process_frames()
	reloj += dt
	tic += 1
	comprobaciones += 1
	var p := j.global_position
	if absf(dt - paso_f) > 0.00001: anotar("paso_fisica", p, "cada paso vale %.5f s en vez de %.5f" % [dt, paso_f])
	if not p.is_finite():
		anotar("posicion_rota", ant, str(p))
		return false
	var d := p - ant
	var h := Vector2(d.x, d.z).length()
	recorrida += h
	huella = hash([huella, p])
	if h > maxf(0.09, 9.0 * paso_f) or absf(d.y) > 0.45:
		if not apretado or tic - colocado > 30: anotar("salto" if d.length() > 0.3 else "empujon", p, "%.2f m en un paso desde %s" % [d.length(), donde(ant)])
	elif h > 0.0002:
		# el eje del cuerpo nunca puede cruzar una superficie
		for a: float in [0.65, 1.15, 1.6]:
			if rayo(ant + ARRIBA * a, p + ARRIBA * a):
				anotar("atravesado", p, "a %.2f m de altura cruza %s desde %s" % [a, r_rayo.collider.name if r_rayo.collider else "?", donde(ant)])
				break
	ant = p
	if girando:
		var g := plano(p).angle()
		giro_t += wrapf(g - giro_ant, -PI, PI)
		giro_ant = g
	if p.y > ymax[0]: ymax = [p.y, p]
	# temblor: sube y baja muchas veces por segundo sin que el guion cambie de sentido
	if j.guion_mov.dot(mov_ant) < 0.0: llenos = 0
	# si quien empuja va en zigzag, el cuerpo sube y baja las piedras de al lado con él: solo cuenta con el rumbo sostenido
	var vira := signf(snappedf(mov_ant.cross(j.guion_mov).y, 0.00001))
	if vira != 0.0:
		if vira == -vira_ant: sostenido = 0
		vira_ant = vira
	sostenido += 1
	mov_ant = j.guion_mov
	var i := tic % VENTANA
	vent_y[i] = p.y
	vent_c[i] = j.camara.global_position.y if j.primera else j.altura_suave
	vent_p[i] = Vector2(p.x, p.z)
	llenos += 1
	if llenos >= VENTANA and tic % 12 == 0:
		var quieto := vent_p[(tic + 1) % VENTANA].distance_to(vent_p[i]) < 0.35
		if quieto and sostenido >= VENTANA and vaiven(vent_y, 0.012) >= 6: anotar("temblor_cuerpo", p, "sin avanzar")
		if vaiven(vent_c, 0.012) >= 6: anotar("temblor_visible", p, "la cámara sube y baja %d veces por segundo" % vaiven(vent_c, 0.012))
	var en_suelo := j.is_on_floor() or trepa(j)
	if en_suelo:
		if not is_nan(salto_y) and salto_y - p.y > 0.9: anotar("caida" if salto_y - p.y < 2.5 else "caida_grande", salto_p, "%.2f m hasta %s" % [salto_y - p.y, donde(p)])
		salto_y = NAN
		colgado = 0
	else:
		if is_nan(salto_y):
			salto_y = p.y
			salto_p = p
		elif salto_y - p.y > 12.0:
			# sin paisaje la parcela acaba en el aire: caerse por su borde no es un fallo; caerse por un agujero de dentro, sí
			if mundo.paisaje == null and not ensayo and al_borde(salto_p): print("BORDE DE LA PARCELA en %s" % donde(salto_p))
			else: anotar("vacio", salto_p, "cae sin fin")
			salto_y = NAN
			return false
		colgado = colgado + 1 if absf(d.y) < 0.002 else 0
		if colgado == 180: anotar("colgado", p, "segundo y medio sin suelo y sin caer")
	if mundo.paisaje and not dentro(p): anotar("fuera_limite", p, "ha salido del recinto")
	if tic % 6 == 0:
		if en_suelo and not trepa(j): revisar_altura(p)
		if choca(cuerpo_fino, p + ARRIBA * 1.15): anotar("cuerpo_en_muro", p, "trepando" if trepa(j) else "andando")
	if nuevo and tic - tic_camara >= 6 and tic - colocado >= 24:
		tic_camara = tic
		revisar_camara(j, p)
	if traza and tic % 12 == 0:
		var c := j.camara.global_position
		traza.store_line("%.2f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%d,%.2f,%d" % [reloj, p.x, p.y, p.z, c.x, c.y, c.z, int(j.primera), j.dist_real, int(trepa(j))])
	return true

## Hay algún rumbo en el que ya no queda suelo hasta 6 m
func al_borde(p: Vector3) -> bool:
	for k in 16:
		var d := Vector2.from_angle(k * TAU / 16.0)
		var hay := false
		for r: float in [1.5, 2.25, 3.0, 4.0, 5.0, 6.0]:
			if rayo(Vector3(p.x + d.x * r, 90.0, p.z + d.y * r), Vector3(p.x + d.x * r, -90.0, p.z + d.y * r)):
				hay = true
				break
		if not hay: return true
	return false

## La rejilla guarda una sola altura por celda: donde se pasa por debajo y por encima (el adarve sobre la puerta) solo conoce el paso de abajo.
## Por arriba vale lo que recorre la guardia, a menos de un metro de su camino y a su misma altura
func piso_de_la_guardia(p: Vector3) -> bool:
	for g in mundo.epocas.gente:
		if g.ruta.size() < 2 or absf(g.global_position.y - p.y) > 0.5: continue
		for i in g.ruta.size() - 1:
			var a := Vector2(g.ruta[i][0], g.ruta[i][1])
			var b := Vector2(g.ruta[i + 1][0], g.ruta[i + 1][1])
			if plano(p).distance_to(Geometry2D.get_closest_point_to_segment(plano(p), a, b)) < 1.0: return true
	return false

func revisar_altura(p: Vector3) -> void:
	if epoca() != "hoy" and piso_de_la_guardia(p): return
	var r := respecto_rejilla(p) if not alt.is_empty() else NAN
	if not is_nan(r):
		# la rejilla solo sigue el recinto escaneado: la plaza de alrededor es terreno abierto del paisaje
		if r == INF and mundo.paisaje and absf(p.y - mundo.altura_de(p.x, p.z)) < 0.6: pass
		elif r == INF: anotar("fuera", p, "zona a la que no se debería llegar")
		elif r > 1.0:      # a los cimientos del pórtico (0,9 m) se sube en dos pasos, como haría cualquiera
			# por lo alto de un pretil se anda si al lado hay suelo a esa altura
			if respecto_rejilla(p, 8) > 0.6: anotar("encaramado", p, "%.2f m sobre el suelo" % r)
		elif r < -0.6: anotar("bajo_suelo", p, "%.2f m" % r)
	elif mundo.paisaje and (absf(p.x) > 24.0 or p.z < -24.0 or p.z > 30.0):
		var a: float = p.y - mundo.altura_de(p.x, p.z)
		# en las épocas hay escarpes, presas y tejados bajos: ahí la altura interpolada no vale y manda la malla que se pisa
		if epoca() != "hoy" and (a < -0.5 or a > 2.4) and suelo_de_epoca(p, a): pass
		elif a < -0.5: anotar("bajo_suelo", p, "%.2f m bajo el terreno" % -a)
		elif a > 2.4: anotar("encaramado", p, "%.2f m sobre el terreno" % a)

## Falso si de verdad hay terreno por encima de los pies, o si se está en alto sin nada de obra debajo
func suelo_de_epoca(p: Vector3, a: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 60.0, p.z) if a < 0.0 else p + ARRIBA * 0.3, p - ARRIBA * 1.5, 1)
	q.exclude = [mundo.jugador.get_rid()]
	for i in 12:
		var h := espacio().intersect_ray(q)
		if h.is_empty(): return false
		if a > 0.0: return h.collider.name != "ColisionSuelo"
		if h.collider.name == "ColisionSuelo": return h.position.y < p.y + 0.3
		q.exclude = q.exclude + [h.rid]
	return false

## Hay terreno por encima de ese punto
func bajo_la_malla(c: Vector3) -> bool:
	var y := terreno_en(c.x, c.z)
	return not is_nan(y) and y > c.y

## Cota de la malla del suelo de la época, aunque haya encima una tapia o un tejado; NAN si no hay
func terreno_en(x: float, z: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 90.0, z), Vector3(x, -90.0, z), 1)
	q.exclude = [mundo.jugador.get_rid()]
	for i in 12:
		var h := espacio().intersect_ray(q)
		if h.is_empty(): return NAN
		if h.collider.name == "ColisionSuelo": return h.position.y
		q.exclude = q.exclude + [h.rid]
	return NAN

func toca_que(c: Vector3) -> String:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bola
	q.transform = Transform3D(Basis.IDENTITY, c)
	q.collision_mask = 1
	return ", ".join(espacio().intersect_shape(q, 4).map(func(x: Dictionary) -> String: return str(x.collider.name)))

func revisar_camara(j: Jugador, p: Vector3) -> void:
	var c := j.camara.global_position
	if choca(bola, c): anotar("camara_en_muro", c, "toca %s; personaje en %s primera=%s dist=%.2f" % [toca_que(c), donde(p), j.primera, j.dist_real])
	elif not j.primera:
		var b := j._pos_ant.lerp(p, Engine.get_physics_interpolation_fraction())
		var piv := Vector3(b.x, j.altura_suave + 1.5, b.z)
		var ojo := c - j.camara.global_basis.z * j.dist_real
		if (piv.distance_to(ojo) > 0.05 and rayo(piv, ojo)) or (ojo.distance_to(c) > 0.05 and rayo(ojo, c)): anotar("camara_tras_muro", c, "personaje en %s" % donde(p))
	if mundo.paisaje and (absf(c.x) > 24.0 or c.z < -24.0 or c.z > 30.0) and c.y < mundo.altura_de(c.x, c.z) - 0.02 and (epoca() == "hoy" or bajo_la_malla(c)): anotar("camara_bajo_suelo", c, "personaje en %s" % donde(p))

## Deja al personaje en p exactamente igual todas las veces, venga de donde venga: así cada caso se puede repetir solo
func poner_en(j: Jugador, p: Vector3, g: float, c := -0.08) -> void:
	j.guion_mov = Vector3.ZERO
	j.guion_corre = false
	j.primera = false
	j.dist = 2.9
	await cuadro()
	# un paso en el aire: is_on_floor() conserva el valor de antes hasta que el cuerpo se mueve
	j.colocar(p + ARRIBA * 400.0, g, c)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await cuadro()
	# set() no protesta si un cambio en jugador.gd quita o renombra alguna de estas variables
	for k: String in ["_cerca", "_freno", "_quieto", "fase"]: j.set(k, 0.0)
	j.set("_guinada_ant", g)
	j.camara.fov = j.campo_visual()
	j.colocar(p, g, c)
	apretado = not cabe_aqui(p)
	reiniciar_vigilancia(j)

func cabe_aqui(p: Vector3) -> bool:
	return not choca(cuerpo_real, p + ARRIBA * 0.95)

func hacia(g: float) -> Vector3:
	return Vector3(-sin(g), 0, -cos(g))

## Prueba 24 rumbos, andando y corriendo; true si consigue alejarse 0,6 m
func escapa(j: Jugador, g0: float) -> bool:
	var o := j.global_position
	accion += " | escape desde %s" % donde(o)
	for corre in [false, true]:
		for k in 24:
			j.guion_corre = corre
			j.guion_mov = hacia(g0 + PI + k * 0.61803 * TAU)
			for i in 150:
				if not await paso_vigilado(j): return true
				if j.global_position.distance_to(o) > 0.6: return true
	return false

func camara_en_muro(j: Jugador) -> bool:
	# Hay muro entre el pivote y la cámara
	return rayo(j.global_position + ARRIBA * 1.5, j.camara.global_position)

# ------------------------------------------------------------------ hasta dónde se llega: rejilla de 0,1 m junto a la iglesia

const RG := 0.1
const RX := -18.5
const RZ := -19.5
const RW := 370
const RH := 430
var alt := PackedFloat32Array()      # altura del suelo alcanzable; NAN = no se llega
var quien := PackedByteArray()       # 1 = parcela escaneada, 2 = paisaje

## Altura del suelo al pasar desde la cota y; NAN si hay muro, hueco o el cuerpo no cabe
func pisable(x: float, z: float, y: float, cabe: CapsuleShape3D) -> float:
	if not rayo(Vector3(x, y + 1.75, z), Vector3(x, y - 3.0, z)): return NAN
	var g := r_rayo.position.y
	if g - y >= 0.55 or g - y <= -1.2: return NAN
	id_debajo = r_rayo.collider_id
	return NAN if choca(cabe, Vector3(x, maxf(g, y) + 1.17, z)) else g

func inundar(cola: PackedInt32Array) -> int:
	var i := 0
	while i < cola.size():
		var c := cola[i]
		i += 1
		for v: int in [1, -1, RW, -RW]:
			var q := c + v
			if not is_nan(alt[q]): continue
			var cx := q % RW
			@warning_ignore("integer_division")
			var cz := q / RW
			if cx < 2 or cx > RW - 3 or cz < 2 or cz > RH - 3: continue
			var g := pisable(RX + cx * RG, RZ + cz * RG, alt[c], cabe_rejilla)
			if is_nan(g): continue
			alt[q] = g
			quien[q] = 1 if id_debajo == id_iglesia else 2
			cola.append(q)
	return cola.size()

func rejilla() -> void:
	alt.resize(RW * RH)
	alt.fill(NAN)
	quien.resize(RW * RH)
	quien.fill(0)
	var c0 := fina(mundo.inicio.x, mundo.inicio.z)
	if not comprobar(c0 >= 0, "rejilla", "el inicio cae fuera"): return
	alt[c0] = suelo_en(mundo.inicio.x, mundo.inicio.z, 1.0 if epoca() == "hoy" else mundo.inicio.y)
	quien[c0] = 1
	var n := inundar(PackedInt32Array([c0]))
	datos.rejilla_m2 = roundi(n * RG * RG)
	print("REJILLA %.0f m2 alcanzables" % (n * RG * RG))
	comprobar(n * RG * RG > (700.0 if epoca() == "hoy" else 300.0), "rejilla", "solo se llega a %.0f m2 alrededor de la iglesia" % (n * RG * RG))
	if epoca() != "e1911": comprobar(not is_nan(alt[fina(0.0, -9.0)]) or not is_nan(alt[fina(0.0, -7.0)]), "rejilla", "no se llega al ábside")

func fina(x: float, z: float) -> int:
	var cx := roundi((x - RX) / RG)
	var cz := roundi((z - RZ) / RG)
	return cz * RW + cx if cx >= 2 and cx <= RW - 3 and cz >= 2 and cz <= RH - 3 else -1

## Menor diferencia de altura con una celda alcanzable a menos de 0,4 m (o de tantas celdas); INF si no hay ninguna; NAN fuera de la rejilla
func respecto_rejilla(p: Vector3, radio := 4) -> float:
	var cx := roundi((p.x - RX) / RG)
	var cz := roundi((p.z - RZ) / RG)
	if cx < 8 or cx > RW - 9 or cz < 8 or cz > RH - 9: return NAN
	var m := INF
	for a in range(-radio, radio + 1):
		for b in range(-radio, radio + 1):
			if a * a + b * b > radio * radio: continue
			var h := alt[(cz + b) * RW + cx + a]
			if not is_nan(h) and absf(p.y - h) < absf(m): m = p.y - h
	return m

func poner(j: Jugador, x: float, z: float, y := NAN, g := 0.0) -> bool:
	if is_nan(y):
		var f := fina(x, z)
		y = alt[f] if f >= 0 else NAN
	if is_nan(y) or not cabe_aqui(Vector3(x, y, z)): return false      # no cabe: no es una partida válida
	await poner_en(j, Vector3(x, y + 0.05, z), g)
	return true

# ------------------------------------------------------------------ malla de 0,5 m del paisaje y caminos

const MG := 0.5
var mo := Vector2.ZERO               # esquina de la malla
var mw := 0
var mh := 0
var malt := PackedFloat32Array()
var mquien := PackedByteArray()
var guia := AStarGrid2D.new()        # celdas de 0,25 m para buscar caminos
var cerradas: Array[Vector2i] = []

func malla() -> bool:
	if not comprobar(mundo.paisaje != null and "LIMITE" in recinto(), "paisaje", "no está cargado"): return false
	var li: PackedVector2Array = recinto().LIMITE
	var r := Rect2(li[0], Vector2.ZERO)
	for p in li: r = r.expand(p)
	mo = (r.position - Vector2.ONE * 2.0).floor()
	mw = int((r.size.x + 5.0) / MG)
	mh = int((r.size.y + 5.0) / MG)
	malt.resize(mw * mh)
	malt.fill(NAN)
	mquien.resize(mw * mh)
	mquien.fill(0)
	# celdas de paso entre las dos mallas
	var borde := PackedInt32Array()
	for k in mw * mh:
		var q := centro(k)
		if fina(q.x, q.y) >= 0 and (fina(q.x - MG, q.y) < 0 or fina(q.x + MG, q.y) < 0 or fina(q.x, q.y - MG) < 0 or fina(q.x, q.y + MG) < 0): borde.append(k)
	while true:
		var cola := PackedInt32Array()
		for k in borde:
			var q := centro(k)
			if is_nan(malt[k]) and not is_nan(alt[fina(q.x, q.y)]):
				malt[k] = alt[fina(q.x, q.y)]
				mquien[k] = quien[fina(q.x, q.y)]
				cola.append(k)
		var finas := extender(cola)
		if finas.is_empty(): break
		inundar(finas)
	var n := 0
	for k in mw * mh:
		if not is_nan(malt[k]): n += 1
	datos.malla_m2 = roundi(n * MG * MG)
	if epoca() != "hoy": altos_andando()
	if OS.get_environment("MELQUE_MALLA") != "":      # para dibujar hasta dónde se llega
		var m := FileAccess.open(OS.get_environment("MELQUE_MALLA"), FileAccess.WRITE)
		m.store_buffer(PackedFloat32Array([mo.x, mo.y, mw, mh]).to_byte_array())
		m.store_buffer(malt.to_byte_array())
	print("MALLA %d m2 alcanzables fuera de la parcela, de %d m2 dentro del límite" % [datos.malla_m2, roundi(superficie(li))])
	comprobar(datos.malla_m2 > superficie(li) * (0.5 if epoca() == "hoy" else 0.3), "malla", "solo se llega a %d m2 de %d" % [datos.malla_m2, roundi(superficie(li))])
	return true

## Sitios a los que se llega andando y que quedan a más de 1,9 m sobre el terreno: tejados y remates de tapia
func altos_andando() -> void:
	var l: Array = []
	for k in malt.size():
		if is_nan(malt[k]): continue
		var c := centro(k)
		if absf(c.x) < 24.0 and c.y > -24.0 and c.y < 30.0 or malt[k] - mundo.altura_de(c.x, c.y) < 1.9: continue
		var t := terreno_en(c.x, c.y)
		if is_nan(t) or malt[k] - t < 1.9: continue
		var h := espacio().intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(c.x, malt[k] + 0.5, c.y), Vector3(c.x, malt[k] - 0.5, c.y), 1))
		# por la coronación de las presas, lo alto de la cerca y los berrocales se puede andar; y lo que tiene techo encima es un piso, no un tejado
		if h and not String(h.collider.name) in ["ColisionMuros", "ColisionRocas"] and not rayo(Vector3(c.x, malt[k] + 0.3, c.y), Vector3(c.x, malt[k] + 8.0, c.y)): l.append([malt[k] - t, Vector3(c.x, malt[k], c.y), String(h.collider.name)])
	print("ALTOS %d celdas de la malla a más de 1,9 m sobre el terreno" % l.size())
	for g in agrupar(l, 1.6): anotar("tejado_andando", g[0][1], "%.2f m sobre el terreno, %d celdas, %s" % [g[0][0], g.size(), g[0][2]])

func superficie(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size(): s += p[i].cross(p[(i + 1) % p.size()])
	return absf(s) * 0.5

func centro(k: int) -> Vector2:
	@warning_ignore("integer_division")
	return mo + Vector2(k % mw, k / mw) * MG

func celda(x: float, z: float) -> int:
	return roundi((z - mo.y) / MG) * mw + roundi((x - mo.x) / MG)

## Hay algo entre dos sitios vecinos por los que el cuerpo sí cabe: una tapia fina, una barandilla
func tabique(a: Vector2, ya: float, b: Vector2, yb: float) -> bool:
	var y := maxf(ya, yb)
	if absf(ya - yb) < 0.12 and rayo(Vector3(a.x, y + 0.3, a.y), Vector3(b.x, y + 0.3, b.y)): return true
	return rayo(Vector3(a.x, y + 0.75, a.y), Vector3(b.x, y + 0.75, b.y)) or rayo(Vector3(a.x, y + 1.3, a.y), Vector3(b.x, y + 1.3, b.y))

func extender(cola: PackedInt32Array) -> PackedInt32Array:
	var finas := PackedInt32Array()
	var i := 0
	while i < cola.size():
		var c := cola[i]
		i += 1
		for v: int in [1, -1, mw, -mw]:
			var q := c + v
			if q < 0 or q >= malt.size() or not is_nan(malt[q]): continue
			var p := centro(q)
			var f := fina(p.x, p.y)
			if f >= 0:      # dentro manda la rejilla fina; solo se entra por su borde
				if not is_nan(alt[f]) or fina(p.x - MG, p.y) >= 0 and fina(p.x + MG, p.y) >= 0 and fina(p.x, p.y - MG) >= 0 and fina(p.x, p.y + MG) >= 0: continue
			elif not dentro(Vector3(p.x, 0, p.y)): continue
			var g := pisable(p.x, p.y, malt[c], cabe_malla)
			var o := centro(c)
			if is_nan(g) or tabique(o, malt[c], p, g): continue
			malt[q] = g
			mquien[q] = 1 if id_debajo == id_iglesia else 2
			cola.append(q)
			if f >= 0:
				alt[f] = g
				quien[f] = mquien[q]
				finas.append(f)
	return finas

## Prepara el buscador de caminos: celdas de 0,25 m sacadas de las dos mallas. Es más estricto que ellas: ni cortados, ni tabiques finos,
## ni subidas de más de 0,6 m en medio metro; y solo queda abierto lo que está unido a la entrada.
func guiar() -> void:
	var w := mw * 2 - 1
	var h := mh * 2 - 1
	guia.region = Rect2i(0, 0, w, h)
	guia.cell_size = Vector2(0.25, 0.25)
	guia.offset = mo
	guia.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	guia.update()
	guia.fill_solid_region(guia.region, true)
	var a := PackedFloat32Array()
	a.resize(w * h)
	a.fill(NAN)
	var ancho := CapsuleShape3D.new()
	capsula(ancho, 0.62, 1.5)
	var claro := PackedByteArray()      # sin nada alrededor: no hace falta buscar tabiques
	claro.resize(mw * mh)
	for k in mw * mh:
		if not is_nan(malt[k]) and not choca(ancho, Vector3(centro(k).x, malt[k] + 1.1, centro(k).y)): claro[k] = 1
	for k in mw * mh:
		if is_nan(malt[k]): continue
		@warning_ignore("integer_division")
		var i := (k / mw) * 2 * w + (k % mw) * 2
		var der := pasa(k, k + 1, claro)
		var aba := pasa(k, k + mw, claro)
		a[i] = malt[k]
		if der: a[i + 1] = (malt[k + 1] + malt[k]) * 0.5
		if aba: a[i + w] = (malt[k + mw] + malt[k]) * 0.5
		if der and aba and pasa(k + 1, k + mw + 1, claro) and pasa(k + mw, k + mw + 1, claro): a[i + w + 1] = (malt[k + 1] + malt[k + mw]) * 0.5
	var c0 := Vector2i(((Vector2(RX, RZ) - mo) / 0.25).ceil())
	var c1 := c0 + Vector2i(int(RW * RG / 0.25), int(RH * RG / 0.25))
	for cz in range(c0.y, c1.y):
		for cx in range(c0.x, c1.x):
			var f := fina(mo.x + cx * 0.25, mo.y + cz * 0.25)
			if f >= 0: a[cz * w + cx] = alt[f]
	var tapado := PackedByteArray()
	tapado.resize(w * h)
	for cz in range(c0.y, c1.y):
		for cx in range(c0.x, c1.x):
			var i := cz * w + cx
			if is_nan(a[i]): continue
			var p := mo + Vector2(cx, cz) * 0.25
			for v in [[1, Vector2(0.25, 0)], [w, Vector2(0, 0.25)]]:
				var o: int = i + v[0]
				if not is_nan(a[o]) and tabique(p, a[i], p + v[1], a[o]):
					tapado[i] = 1
					tapado[o] = 1
	for cz in range(2, h - 2):
		for cx in range(2, w - 2):
			var i := cz * w + cx
			var y := a[i]
			if is_nan(y): continue
			for v: int in [1, -1, w, -w]:
				if y - a[i + v] > 0.45 or y - a[i + 2 * v] > 0.6: tapado[i] = 1
	# lo que no está unido a la entrada no sirve de destino
	var i0 := roundi((mundo.inicio.z - mo.y) / 0.25) * w + roundi(((0.85 if epoca() == "hoy" else mundo.inicio.x) - mo.x) / 0.25)
	var cola := PackedInt32Array([i0])
	var unido := PackedByteArray()
	unido.resize(w * h)
	unido[i0] = 1
	var q := 0
	while q < cola.size():
		var i := cola[q]
		q += 1
		@warning_ignore("integer_division")
		var c := Vector2i(i % w, i / w)
		guia.set_point_solid(c, false)
		var junto := false
		for v: int in [1, -1, w, -w]:
			var o := i + v
			if is_nan(a[o]) or tapado[o]: junto = true
			elif not unido[o]:
				unido[o] = 1
				cola.append(o)
		if junto: guia.set_point_weight_scale(c, 4.0)
	datos.unidas_m2 = roundi(cola.size() / 16.0)
	print("CAMINOS %d m2 unidos a la entrada" % datos.unidas_m2)
	comprobar(cola.size() / 16.0 > superficie(recinto().LIMITE) * (0.5 if epoca() == "hoy" else 0.3), "caminos", "desde la entrada solo hay camino a %d m2" % datos.unidas_m2)

func pasa(k: int, o: int, claro: PackedByteArray) -> bool:
	if is_nan(malt[k]) or is_nan(malt[o]) or absf(malt[k] - malt[o]) >= 0.5: return false
	return claro[k] == 1 and claro[o] == 1 or not tabique(centro(k), malt[k], centro(o), malt[o])

## Celda abierta más cercana a p, o (-1, -1) si no hay ninguna a menos de "radio"
func libre_cerca(p: Vector2, radio := 2.0) -> Vector2i:
	var c := Vector2i(((p - mo) / 0.25).round())
	var mejor := Vector2i(-1, -1)
	var dm := INF
	var n := int(radio / 0.25)
	for b in range(-n, n + 1):
		for a in range(-n, n + 1):
			var q := c + Vector2i(a, b)
			if a * a + b * b >= dm or not guia.is_in_boundsv(q) or guia.is_point_solid(q): continue
			dm = a * a + b * b
			mejor = q
	return mejor if dm <= n * n else Vector2i(-1, -1)

func camino(a: Vector2, b: Vector2) -> PackedVector2Array:
	var i := libre_cerca(a)
	var f := libre_cerca(b)
	if i.x < 0 or f.x < 0: return PackedVector2Array()
	return guia.get_point_path(i, f)

func plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

enum {LLEGA, CERRADO, VACIO}
var k_ruta := 0
## Sigue el camino celda a celda. CERRADO si lleva dos segundos y medio sin avanzar.
func seguir(j: Jugador, r: PackedVector2Array, corre: bool) -> int:
	k_ruta = 0
	var parado := 0
	j.guion_corre = corre
	while true:
		var p := plano(j.global_position)
		var mejor := k_ruta
		for q in range(k_ruta, mini(k_ruta + 5, r.size())):
			if p.distance_to(r[q]) < 0.32: mejor = q + 1
		if mejor > k_ruta:
			k_ruta = mejor
			parado = 0
		if k_ruta >= r.size(): return LLEGA
		var d := r[k_ruta] - p
		j.guion_mov = Vector3(d.x, 0, d.y).normalized()
		var adelante := r[mini(k_ruta + 5, r.size() - 1)] - p
		j.guinada = lerp_angle(j.guinada, atan2(-adelante.x, -adelante.y), 0.03)
		if not await paso_vigilado(j): return VACIO
		parado += 1
		if parado > 300: return CERRADO
	return LLEGA

## Va andando hasta m. Si un paso que parecía libre no lo está, lo cierra y busca otro camino.
func ir(j: Jugador, m: Vector2, corre: bool, que: String) -> bool:
	var o := donde(j.global_position)
	for intento in 9:
		var r := camino(plano(j.global_position), m)
		if r.is_empty():
			fallo("sin_camino", "%s: no hay camino de %s a (%.1f, %.1f)" % [que, donde(j.global_position), m.x, m.y])
			return false
		accion = "%s de %s a (%.1f, %.1f)%s" % [que, o, m.x, m.y, " corriendo" if corre else ""]
		comprobaciones += 1
		var e := await seguir(j, r, corre)
		if e == LLEGA: return true
		if e == VACIO: return false
		anotar("paso_cerrado", j.global_position, "el plano daba paso hacia (%.2f, %.2f) y no lo hay" % [r[k_ruta].x, r[k_ruta].y])
		var aqui := libre_cerca(plano(j.global_position))
		for q in range(k_ruta, mini(k_ruta + 2, r.size())):
			var c := Vector2i(((r[q] - mo) / 0.25).round())
			if c != aqui and not guia.is_point_solid(c):
				guia.set_point_solid(c)
				cerradas.append(c)
	fallo("atasco", "%s: no consigue ir de %s a (%.1f, %.1f); se queda en %s" % [que, o, m.x, m.y, donde(j.global_position)])
	return false

func reabrir() -> void:
	for c in cerradas: guia.set_point_solid(c, false)
	cerradas.clear()

# ------------------------------------------------------------------ recorrido completo

const TRAMOS := ["dentro", "fuera", "puntos", "rampa", "explanada", "vuelta", "junta", "limite", "presas", "cuestas", "visita"]

func recorrido(par: PackedStringArray) -> void:
	var j := await preparar(par)
	rejilla()
	var tramos := PackedStringArray(TRAMOS) if par.size() < 2 or par[1] == "edificio" else par[1].split(",")
	if par[-1] == "edificio": tramos = PackedStringArray(["dentro", "fuera"])
	if epoca() != "hoy" and par.size() < 2: tramos = PackedStringArray(["dentro", "fuera", "puntos", "visita"])
	var con_malla := false
	for t in tramos:
		if not comprobar(t in TRAMOS, "tramo", "no existe «%s»" % t): continue
		repetir = "recorrido:%s%s" % [t, ":edificio" if par[-1] == "edificio" else ""]
		var antes := [reloj, recorrida, fallos.size()]
		if t in ["dentro", "fuera"] and epoca() == "hoy": await ruta_fija(j, RUTA if t == "dentro" else FUERA, t)
		else:
			if not con_malla:
				if not malla(): break
				guiar()
				con_malla = true
			reabrir()
			if t in ["dentro", "fuera"]: await ruta_epoca(j, ruta_pedida(t), t)
			else: await call("tramo_" + t, j)
		print("TRAMO %s %.0f s, %.0f m, fallos %d" % [t, reloj - antes[0], recorrida - antes[1], fallos.size() - antes[2]])
		datos[t] = [roundi(reloj - antes[0]), roundi(recorrida - antes[1])]
	if tramos.size() == TRAMOS.size():
		for s in ["madera", "piedra", "tierra", "hierba"]: comprobar(pisadas.get(s, 0) > 0, "pisadas", "no ha sonado ningún paso sobre %s" % s)
	datos.pisadas = pisadas
	print("RECORRIDO fallos=%d" % fallos.size())
	resumen_movimiento()
	volcar()

## Con --ruta="x,z;x,z" se anda por esos puntos en vez de por los de epoca.json
func ruta_pedida(t: String) -> Array:
	var s := argumento("ruta")
	if s == "": return mundo.epocas.datos["ruta" if t == "dentro" else "fuera"]
	return Array(s.split(";")).map(func(p: String) -> Array: return [p.get_slice(",", 0).to_float(), p.get_slice(",", 1).to_float()])

## El recorrido de cada época está en su epoca.json; se va por donde haya paso
func ruta_epoca(j: Jugador, r: Array, que: String) -> void:
	await salida_a_pie(j)
	for k in r.size():
		var m := Vector2(r[k][0], r[k][1])
		if await ir(j, m, k % 3 == 2, que): print("OK    %s %d -> (%.1f, %.1f) y=%.2f suelo=%s" % [que, k, m.x, m.y, j.global_position.y, mundo.sonido.suelo(j.global_position)])
		else: await salida_a_pie(j)

## Los recorridos de siempre, en línea recta de punto a punto
func ruta_fija(j: Jugador, r: Array, que: String) -> void:
	var p0 := Vector3(r[0][0], suelo_en(r[0][0], r[0][1], 1.2) + 0.05, r[0][1])
	await poner_en(j, p0, 0.0)
	for k in range(1, r.size()):
		var m := Vector2(r[k][0], r[k][1])
		accion = "%s tramo %d" % [que, k]
		var t := 0.0
		var ymin := 99.0
		var muro := 0
		while t < 25.0:
			if not await paso_vigilado(j): break
			t += get_physics_process_delta_time()
			var d := m - plano(j.global_position)
			if d.length() < 0.25: break
			j.guion_mov = Vector3(d.x, 0, d.y).normalized()
			j.guinada = lerp_angle(j.guinada, atan2(-d.x, -d.y), 0.05)
			ymin = minf(ymin, j.global_position.y)
			if tic % 2 == 0 and camara_en_muro(j): muro += 1
		var bien := plano(j.global_position).distance_to(m) < 0.3
		print("%s tramo %d -> (%.1f, %.1f) t=%.1f y=%.2f ymin=%.2f suelo=%s cam_en_muro=%d pos=%s" % ["OK   " if bien else "ATASCO", k, m.x, m.y, t, j.global_position.y, ymin, mundo.sonido.suelo(j.global_position), muro, donde(j.global_position)])
		if not comprobar(bien, "atasco", "%s tramo %d: no llega a (%.1f, %.1f), se queda en %s" % [que, k, m.x, m.y, donde(j.global_position)]):
			await foto("atasco_%s_%d" % [que, k])
			await poner_en(j, Vector3(m.x, suelo_en(m.x, m.y, j.global_position.y + 0.3) + 0.05, m.y), j.guinada)

## El inicio de la visita y los 18 puntos, colocando al personaje como lo hace el juego: tiene que caber, tocar suelo y poder echar a andar
func tramo_puntos(j: Jugador) -> void:
	comprobar(numero_de_puntos(), "puntos", "hay %d" % mundo.puntos.size())
	for i in range(-1, mundo.puntos.size()):
		var n: String = "inicio" if i < 0 else mundo.puntos[i].id
		await poner_en(j, Vector3(0, 60, 0), 0.0)
		if i < 0: j.colocar(mundo.inicio, 0.0)
		else: mundo.ir_a(i)
		var p := j.global_position
		accion = "colocado en " + n
		comprobar(cabe_aqui(p), "puntos", "en %s el personaje aparece metido en algo (%s)" % [n, donde(p)])
		comprobar(mundo.paisaje == null or dentro(p), "puntos", "%s está fuera del límite" % n)
		reiniciar_vigilancia(j)
		apretado = true
		for k in 60: await paso_vigilado(j)
		comprobar(j.is_on_floor(), "puntos", "en %s no toca suelo (%s)" % [n, donde(j.global_position)])
		comprobar(j.global_position.distance_to(p) < 0.12, "puntos", "en %s se desplaza %.2f m él solo, de %s a %s" % [n, j.global_position.distance_to(p), donde(p), donde(j.global_position)])
		comprobar(await escapa(j, j.guinada), "puntos", "de %s no puede salir andando" % n)
		if i >= 0: comprobar(String(mundo.puntos[i].titulo).length() > 3 and String(mundo.puntos[i].texto).length() > 80, "puntos", "a la ficha de %s le falta texto" % n)

## Pone al personaje en la entrada, en el punto libre más cercano al de inicio
func salida_a_pie(j: Jugador) -> void:
	var c := libre_cerca(plano(mundo.inicio))
	var p := mo + Vector2(c) * 0.25
	await poner_en(j, Vector3(p.x, suelo_en(p.x, p.y, mundo.inicio.y) + 0.05, p.y), 0.0)

func tramo_rampa(j: Jugador) -> void:
	for corre in [false, true]:
		await salida_a_pie(j)
		for m: Vector2 in [Vector2(1.6, 22.8), Vector2(0.4, 14.0), Vector2(1.2, 22.4), Vector2(0.7, 17.5)]:
			if not await ir(j, m, corre, "rampa"): return

## Pasa por toda la explanada pavimentada, a no más de cuatro metros de cualquier punto
func tramo_explanada(j: Jugador) -> void:
	var l: Array[Vector2] = []
	for z in range(-60, 80, 4):
		for x in range(-60, 80, 4):
			var p := Vector3(x, 0, z)
			if mundo.es_interior(p) or not dentro(p) or mundo.paisaje.suelo_detallado(p) != "plaza": continue
			var c := libre_cerca(Vector2(x, z), 0.8)
			if c.x >= 0: l.append(mo + Vector2(c) * 0.25)
	await salida_a_pie(j)
	var n := l.size()
	var sin_llegar := 0
	comprobar(n >= 15, "explanada", "solo hay %d puntos de paso" % n)
	while not l.is_empty():
		var p := plano(j.global_position)
		l.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(p) < b.distance_squared_to(p))
		var m: Vector2 = l.pop_front()
		if m.distance_to(p) < 1.5: continue
		if camino(p, m).is_empty(): sin_llegar += 1
		elif not await ir(j, m, l.size() % 2 == 0, "explanada"): await poner_en(j, Vector3(m.x, suelo_del_mundo(m.x, m.y) + 0.05, m.y), j.guinada)
	print("EXPLANADA %d puntos de paso, %d apartados sin camino" % [n, sin_llegar])

## Vuelta completa pegada a la iglesia y otra más abierta; se comprueba que de verdad cierran el círculo
func tramo_vuelta(j: Jugador) -> void:
	var cerca: Array[Vector2] = []
	for p in FUERA: cerca.append(Vector2(p[0], p[1]))
	cerca.append(cerca[0])
	var lejos: Array[Vector2] = []
	for k in 25:
		var g := k * TAU / 24.0
		for r: float in [27.0, 29.0, 25.0, 31.0, 23.0, 34.0]:
			var m := Vector2(sin(g), cos(g)) * r
			if libre_cerca(m, 0.7).x >= 0:
				lejos.append(m)
				break
	for v in [[cerca, "vuelta junto a los muros", false], [lejos, "vuelta por fuera", true]]:
		var l: Array[Vector2] = v[0]
		if not comprobar(l.size() >= 12, "vuelta", "%s: solo hay %d puntos accesibles" % [v[1], l.size()]): continue
		await poner_en(j, Vector3(l[0].x, suelo_del_mundo(l[0].x, l[0].y) + 0.05, l[0].y), 0.0)
		giro_t = 0.0
		giro_ant = plano(j.global_position).angle()
		girando = true
		for m in l.slice(1):
			if not await ir(j, m, v[2], v[1]): break
		girando = false
		print("VUELTA %s: %.0f grados" % [v[1], rad_to_deg(giro_t)])
		comprobar(absf(rad_to_deg(giro_t)) > 345.0, "vuelta", "%s: solo ha girado %.0f grados alrededor de la iglesia" % [v[1], rad_to_deg(giro_t)])

## Cruza una y otra vez la junta entre la parcela escaneada y el paisaje
func tramo_junta(j: Jugador) -> void:
	var l: Array = []
	for cz in range(16, RH - 16):
		for cx in range(16, RW - 16):
			var q := cz * RW + cx
			for v in [[1, Vector2(1, 0)], [RW, Vector2(0, 1)]]:
				var o: int = q + v[0]
				if quien[q] + quien[o] != 3: continue
				var p := Vector2(RX + cx * RG, RZ + cz * RG)
				if l.any(func(e: Array) -> bool: return e[0].distance_to(p) < 1.5): continue
				var fuera_p: Vector2 = v[1] * (1.0 if quien[q] == 1 else -1.0)
				l.append([p, fuera_p])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0].angle() < b[0].angle())
	print("JUNTA %d sitios por los que se cruza" % l.size())
	datos.cruces = l.size()
	if not comprobar(l.size() >= 3, "junta", "solo hay %d sitios por los que salir de la parcela" % l.size()): return
	await salida_a_pie(j)
	var hechos := 0
	for i in l.size():
		var p: Vector2 = l[i][0]
		var f: Vector2 = l[i][1]
		for lado in ([-1.0, 1.0] if i % 2 == 0 else [1.0, -1.0]):
			var c := libre_cerca(p + f * 1.0 * lado, 0.6)
			if c.x < 0: continue
			if await ir(j, mo + Vector2(c) * 0.25, i % 3 == 0, "junta"): hechos += 1
	comprobar(hechos >= l.size(), "junta", "solo %d llegadas en %d cruces" % [hechos, l.size()])

## Vuelta entera por dentro del límite, a un metro largo de él
func tramo_limite(j: Jugador) -> void:
	var li: PackedVector2Array = recinto().LIMITE
	var s := signf(area_signo(li))
	var l: Array[Vector2] = []
	var lejos := 0
	for i in li.size():
		var a := li[i]
		var b := li[(i + 1) % li.size()]
		var n := (b - a).normalized().orthogonal() * -s
		var trozos := maxi(1, roundi(a.distance_to(b) / 9.0))
		for k in trozos:
			var c := libre_cerca(a.lerp(b, (k + 0.5) / trozos) + n * 1.3, 2.5)
			if c.x < 0: lejos += 1
			else: l.append(mo + Vector2(c) * 0.25)
	if not comprobar(l.size() > lejos * 4, "limite", "%d sitios junto al límite accesibles y %d no" % [l.size(), lejos]): return
	await salida_a_pie(j)
	# empieza por el más cercano a la entrada
	var k0 := 0
	for i in l.size():
		if l[i].distance_to(Vector2(0, 17)) < l[k0].distance_to(Vector2(0, 17)): k0 = i
	var llega := 0
	for i in l.size() + 1:
		var m := l[(k0 + i) % l.size()]
		if await ir(j, m, true, "límite"): llega += 1
		else: await poner_en(j, Vector3(m.x, suelo_del_mundo(m.x, m.y) + 0.05, m.y), j.guinada)
	print("LIMITE %d de %d sitios, %d sin acceso" % [llega, l.size() + 1, lejos])
	datos.limite_sitios = [llega, l.size() + 1, lejos]

## Alturas alcanzables en bruto, para que el lanzador dibuje el plano de lo recorrido
func volcar() -> void:
	var f := FileAccess.open(salida + "/alcance.bin", FileAccess.WRITE)
	var c := {"rejilla": [RX, RZ, RG, RW, RH], "malla": [mo.x, mo.y, MG, mw, mh], "limite": [], "presas": {}}
	if mundo.paisaje:
		c.limite = Array(recinto().LIMITE).map(func(p: Vector2) -> Array: return [p.x, p.y])
		for n in mundo.paisaje.PRESAS: c.presas[n] = [mundo.paisaje.PRESAS[n].x, mundo.paisaje.PRESAS[n].y]
	f.store_line(JSON.stringify(c))
	f.store_buffer(alt.to_byte_array())
	f.store_buffer(malt.to_byte_array())
	f.close()

func area_signo(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size(): s += p[i].cross(p[(i + 1) % p.size()])
	return s

## Baja andando hacia cada presa y vuelve corriendo
func tramo_presas(j: Jugador) -> void:
	var llega := 0
	for n in mundo.paisaje.PRESAS:
		var q: Vector3 = mundo.paisaje.PRESAS[n]
		var m := Vector2(q.x, q.y)
		# lo más cerca que se puede estar de la presa
		var mejor := Vector2.INF
		for k in mw * mh:
			if not is_nan(malt[k]) and centro(k).distance_squared_to(m) < mejor.distance_squared_to(m): mejor = centro(k)
		await salida_a_pie(j)
		var ok := await ir(j, mejor, false, n)
		print("PRESA %s: %s, a %.0f m de ella, suelo %s" % [n, "llega" if ok else "no llega", plano(j.global_position).distance_to(m), mundo.sonido.suelo(j.global_position)])
		if dentro(Vector3(m.x, 0, m.y)): comprobar(plano(j.global_position).distance_to(m) < 12.0, "presas", "%s está dentro del límite y solo se llega a %.0f m" % [n, plano(j.global_position).distance_to(m)])
		if ok:
			llega += 1
			if dentro(Vector3(m.x, 0, m.y)): await ir(j, plano(mundo.inicio), true, "vuelta de " + n)
	comprobar(llega >= 2, "presas", "solo se baja hacia %d" % llega)

## Cuesta arriba por terreno liso el paso debe ser casi el del llano y sin "pasos altos"
func tramo_cuestas(j: Jugador) -> void:
	var a := RandomNumberGenerator.new()
	a.seed = 11
	var cuenta := {}
	var hechas := 0
	for intento in 4000:
		if hechas >= 60: break
		var k := a.randi_range(0, mw * mh - 1)
		if is_nan(malt[k]) or mquien[k] != 2: continue
		var p := centro(k)
		var g := a.randf_range(0, TAU)
		var d := Vector2(sin(g), cos(g))
		var y0 := malt[k]
		var liso := true
		var sube := 0.0
		for i in range(1, 11):
			var c := celda(p.x + d.x * i * 0.5, p.y + d.y * i * 0.5)
			if c < 0 or c >= malt.size() or is_nan(malt[c]) or choca(cuerpo_real, Vector3(centro(c).x, malt[c] + 1.2, centro(c).y)):
				liso = false
				break
			sube = malt[c] - y0
		if not liso: continue
		var grados := rad_to_deg(atan2(sube, 5.0))
		if grados < 3.0 or grados > 24.0: continue
		hechas += 1
		await poner_en(j, Vector3(p.x, y0 + 0.05, p.y), atan2(-d.x, -d.y))
		accion = "cuesta de %.0f grados" % grados
		var altos := 0
		var en_paso := false
		var t := 0
		j.guion_corre = hechas % 2 == 0
		while t < 900 and plano(j.global_position).distance_to(p) < 4.0:
			j.guion_mov = Vector3(d.x, 0, d.y)
			if not await paso_vigilado(j): break
			t += 1
			if trepa(j) and not en_paso: altos += 1
			en_paso = trepa(j)
		var v := plano(j.global_position).distance_to(p) / (t * paso_f)
		var tramo := "%02d-%02d" % [int(grados / 4.0) * 4, int(grados / 4.0) * 4 + 4]
		if not cuenta.has(tramo): cuenta[tramo] = [0, 0.0, 0]
		cuenta[tramo][0] += 1
		cuenta[tramo][1] += v / (j.TROTAR if j.guion_corre else j.ANDAR)
		cuenta[tramo][2] += altos
	var claves := cuenta.keys()
	claves.sort()
	for c in claves:
		var e: Array = cuenta[c]
		print("CUESTA %s grados: %d ensayos, %.0f %% de la velocidad en llano, %.1f pasos altos en 4 m" % [c, e[0], 100.0 * e[1] / e[0], float(e[2]) / e[0]])
		comprobar(e[1] / e[0] > 0.7 and e[1] / e[0] < 1.12 and float(e[2]) / e[0] < 1.0, "cuestas", "en cuestas de %s grados va al %.0f %% de la velocidad en llano y da %.1f pasos altos cada 4 m" % [c, 100.0 * e[1] / e[0], float(e[2]) / e[0]])
	datos.cuestas = hechas
	comprobar(hechas >= 20, "cuestas", "solo se han probado %d" % hechas)

## Visita a pie los puntos de interés en orden y abre la ficha de cada uno con la tecla
func tramo_visita(j: Jugador) -> void:
	var u = mundo.interfaz
	u.set_process(true)
	Ajustes.vistos.clear()
	await salida_a_pie(j)
	for i in mundo.puntos.size():
		var p: Dictionary = mundo.puntos[i]
		var m := Vector2(p.pos[0], p.pos[2])
		var ok := await ir(j, m, i % 2 == 1, "visita " + p.id)
		j.guion_mov = Vector3.ZERO
		if not ok:
			var y := suelo_en(m.x, m.y, p.pos[1])
			await poner_en(j, Vector3(m.x, y + 0.05, m.y), 0.0)
			continue
		await esperar(6)
		comprobar(plano(j.global_position).distance_to(m) < 0.9, "visita", "solo llega a %.1f m de %s" % [plano(j.global_position).distance_to(m), p.id])
		comprobar(u.cercano == i, "visita", "al llegar a %s se ofrece %s" % [p.id, mundo.puntos[u.cercano].id if u.cercano >= 0 else "nada"])
		await pulsar("usar")
		comprobar(u.estado == "ficha", "visita", "la tecla no abre la ficha de %s" % p.id)
		await pulsar("usar")
		comprobar(u.estado == "", "visita", "la ficha de %s no se cierra" % p.id)
		j.controlable = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		comprobar(mundo.es_interior(j.global_position) == bool(p.interior), "visita", "%s está marcado como %s y no lo está" % [p.id, "interior" if p.interior else "exterior"])
		reiniciar_vigilancia(j)
	comprobar(mundo.interfaz.vistos_aqui() == mundo.puntos.size(), "visita", "%d fichas abiertas de %d" % [mundo.interfaz.vistos_aqui(), mundo.puntos.size()])
	u.set_process(false)

func resumen_movimiento() -> void:
	print("ROBUSTEZ t=%.0f s  andados=%.0f m  altura maxima %.2f en %s" % [reloj, recorrida, ymax[0], donde(ymax[1])])
	var cuenta := {}
	for k in vistos: cuenta[k.get_slice(" ", 0)] = cuenta.get(k.get_slice(" ", 0), 0) + 1
	print("LUGARES POR TIPO ", cuenta)
	print("HUELLA ", huella)
	datos.sucesos = cuenta
	datos.huella = huella
	if traza: traza.close()
	traza = null

# ------------------------------------------------------------------ robustez del movimiento

func robustez(par: PackedStringArray) -> void:
	var j := await preparar(par)
	rejilla()
	match par[0]:
		"azar":
			var s := par[1].split("/")
			await azar(j, int(s[0]), float(par[2]) if par.size() > 2 and par[2].is_valid_float() else 5.0, int(s[1]) if s.size() > 1 else -1, ":edificio" if par[-1] == "edificio" else "")
		"bordes": await bordes(j, par)
		"limite": await limite(j, par)
		"obstaculos": await obstaculos(j, par)
		"suelo": await suelo(par)
		"trampas": await trampas(j)
		"empuje":
			for v in ":".join(par.slice(1)).trim_suffix(":edificio").split(";"): await empuje(j, v.split(","))
	resumen_movimiento()

## Índices que tocan a esta parte, o solo uno si se pide iN
func reparto(par: PackedStringArray, n: int) -> Array:
	if par.size() > 1 and par[1].begins_with("i"): return [int(par[1].substr(1))]
	var parte := int(par[1]) if par.size() > 1 else 0
	var partes := maxi(1, int(par[2])) if par.size() > 2 else 1
	@warning_ignore("integer_division")
	return range(n * parte / partes, n * (parte + 1) / partes)

## Episodios independientes de 40 s: cada uno sale entero de su semilla y su número
func azar(j: Jugador, semilla: int, minutos: float, solo: int, cola: String) -> void:
	var ep := maxi(solo, 0)
	var partidas := 0
	while reloj < minutos * 60.0:
		repetir = "azar:%d/%d%s" % [semilla, ep, cola]
		if await episodio(j, semilla, ep): partidas += 1
		ep += 1
		if solo >= 0 or ep > 2000: break
	datos.episodios = partidas
	comprobar(partidas > 0, "azar", "no ha empezado ningún episodio")

func partida(a: RandomNumberGenerator, semilla: int, ep: int) -> Vector3:
	if mundo.paisaje and a.randf() < 0.4:      # cuatro de cada diez, en el campo
		for i in 60:
			var x := a.randf_range(-110, 130)
			var z := a.randf_range(-185, 125)
			if fina(x, z) >= 0 or not dentro(Vector3(x, 0, z)): continue
			var y := suelo_del_mundo(x, z)
			if absf(y - mundo.altura_de(x, z)) < 0.4 and cabe_aqui(Vector3(x, y, z)) and not rayo(Vector3(x, y + 2.0, z), Vector3(x, y + 40.0, z)): return Vector3(x, y, z)
	# en alguna época un sitio de la lista queda dentro de un muro: se toma el siguiente que valga, siempre el mismo
	var p := Vector3.ZERO
	for k in PARTIDAS.size():
		var s: Array = PARTIDAS[(ep * 7 + semilla + k) % PARTIDAS.size()]
		p = Vector3(s[0], alt[fina(s[0], s[1])], s[1])
		if not is_nan(p.y) and cabe_aqui(p): break
	return p

func episodio(j: Jugador, semilla: int, ep: int) -> bool:
	var a := RandomNumberGenerator.new()
	a.seed = hash([semilla, ep])
	seed(a.seed)
	var s := partida(a, semilla, ep)
	if is_nan(s.y) or not cabe_aqui(s):
		nota("partida", "no se puede empezar en %s" % s)
		return false
	await poner_en(j, s + ARRIBA * 0.05, a.randf_range(-PI, PI))
	var h0 := huella
	huella = 0
	var fin := tic + roundi(40.0 / paso_f)
	while tic < fin:
		var modo := a.randi_range(0, 4)
		var g := a.randf_range(-PI, PI)
		var dur := a.randf_range(1.0, 4.5)
		var giro := a.randf_range(-1.5, 1.5) if modo == 1 else 0.0
		var gc := a.randf_range(-3.0, 3.0)
		var cc := a.randf_range(-1.35, 1.45)
		j.guion_corre = a.randf() < 0.5
		if a.randf() < 0.15: j.primera = not j.primera
		if a.randf() < 0.2: j.dist = a.randf_range(1.3, 7.0)
		accion = "modo=%d rumbo=%.0f corre=%s desde %s" % [modo, rad_to_deg(g), j.guion_corre, donde(j.global_position)]
		var o := j.global_position
		var lejos := 0.0
		var t := 0.0
		while t < dur:
			t += paso_f
			match modo:
				2: j.guion_mov = hacia(g + 0.9 * sin(t * 9.0))                    # empuja en zigzag
				3: j.guion_mov = hacia(g + (PI if fmod(t, 0.7) < 0.2 else 0.0))   # vaivén
				_:
					g += giro * paso_f
					j.guion_mov = hacia(g)
			if modo == 4: j.guinada = lerp_angle(j.guinada, g, 0.03)              # avanza hacia donde mira
			else: j.guinada += gc * paso_f
			j.cabeceo = move_toward(j.cabeceo, cc, paso_f * 1.5)
			if not await paso_vigilado(j):
				huella = hash([h0, huella])
				return true
			lejos = maxf(lejos, j.global_position.distance_to(o))
		if dur > 1.5 and lejos < 0.15 and not await escapa(j, g):
			anotar("atasco", j.global_position, "ningun rumbo sirve")
			await foto("rob_atasco_%d_%d" % [semilla, ep])
			break
	print("EPISODIO %d/%d desde %s huella %d" % [semilla, ep, donde(s), huella])
	huella = hash([h0, huella])
	return true

## Empuja desde p hacia el rumbo g durante unos pasos y comprueba que luego puede salir de ahí
func empujar(j: Jugador, p: Vector3, g: float, corre: bool, pasos: int, mira: float) -> void:
	await poner_en(j, p + ARRIBA * 0.05, mira)
	j.guion_corre = corre
	var o := j.global_position
	var lejos := 0.0
	for t in pasos:
		j.guion_mov = hacia(g)
		if t > 60: j.guinada += 0.02
		if not await paso_vigilado(j): return
		lejos = maxf(lejos, j.global_position.distance_to(o))
	if lejos < 0.6 and not await escapa(j, g): anotar("atasco", j.global_position, "ningun rumbo sirve")

## Recorre el contorno de la zona alcanzable cada 0,5 m y empuja hacia fuera en tres rumbos
func bordes(j: Jugador, par: PackedStringArray) -> void:
	var l: Array = []
	for cz in range(8, RH - 8, 2):
		for cx in range(8, RW - 8, 2):
			var q := cz * RW + cx
			if is_nan(alt[q]): continue
			var n := Vector3.ZERO
			for a in range(-3, 4):
				for b in range(-3, 4):
					var h := alt[(cz + b) * RW + cx + a]
					if is_nan(h) or absf(h - alt[q]) > 0.4: n += Vector3(a, 0, b)
			if n.length() < 6.0: continue
			var p := Vector3(RX + cx * RG, alt[q], RZ + cz * RG)
			var cerca := false
			for e in l:
				if e[0].distance_squared_to(p) < 0.25 and e[1].dot(n.normalized()) > 0.5:
					cerca = true
					break
			if not cerca: l.append([p, n.normalized()])
	print("CONTORNO %d puntos" % l.size())
	comprobar(l.size() > 100, "bordes", "el contorno solo tiene %d puntos" % l.size())
	var sin_sitio := 0
	for i in reparto(par, l.size()):
		var p: Vector3 = l[i][0]
		var g := atan2(-l[i][1].x, -l[i][1].z)
		repetir = "bordes:i%d%s" % [i, ":edificio" if par[-1] == "edificio" else ""]
		if not cabe_aqui(p):
			sin_sitio += 1
			continue
		for k: float in [0.0, 0.9, -0.9]:
			accion = "contorno %s rumbo=%.0f corre=%s" % [donde(p), rad_to_deg(g + k), k == 0.0]
			await empujar(j, p, g + k, k == 0.0, 170, g)
	print("CONTORNO sin sitio para el cuerpo: %d" % sin_sitio)
	datos.contorno = l.size()

## Empuja contra el límite cada 2 m en tres rumbos, y en cada esquina en cinco
func limite(j: Jugador, par: PackedStringArray) -> void:
	if not comprobar(mundo.paisaje != null and "LIMITE" in recinto(), "paisaje", "no está cargado"): return
	var li: PackedVector2Array = recinto().LIMITE
	var s := signf(area_signo(li))
	var l: Array = []      # punto, rumbo hacia fuera, desvíos
	for i in li.size():
		var a := li[i]
		var b := li[(i + 1) % li.size()]
		var n := (b - a).normalized().orthogonal() * -s
		var trozos := roundi(a.distance_to(b) / 2.0)
		for k in trozos: l.append([a.lerp(b, (k + 0.5) / trozos) + n * 1.5, -n, [0.0, 0.9, -0.9]])
		var n0 := (a - li[i - 1]).normalized().orthogonal() * -s
		var m := (n + n0).normalized()
		l.append([a + m * 1.6 / maxf(m.dot(n), 0.4), -m, [0.0, 0.3, -0.3, 0.8, -0.8]])
	print("LIMITE %d puntos de empuje" % l.size())
	var hechos := 0
	var sin_sitio := 0
	var sin_camino := 0
	var andable: bool = epoca() != "hoy" and malla()      # en las épocas hay rincones cerrados entre tapias, presas y límite a los que no se llega
	for i in reparto(par, l.size()):
		var x: float = l[i][0].x
		var z: float = l[i][0].y
		var p := Vector3(x, suelo_del_mundo(x, z), z)
		repetir = "limite:i%d" % i
		if epoca() != "hoy" and not is_nan(terreno_en(x, z)): p.y = terreno_en(x, z)
		if not cabe_aqui(p) or epoca() != "hoy" and not dentro(p):
			sin_sitio += 1
			continue
		if andable and not hay_camino(x, z):
			sin_camino += 1
			print("   SIN CAMINO %s" % donde(p))
			continue
		hechos += 1
		var g := atan2(-l[i][1].x, -l[i][1].y)
		for k: float in l[i][2]:
			accion = "límite %s rumbo=%.0f" % [donde(p), rad_to_deg(g + k)]
			await empujar(j, p, g + k, true, 150, g)
	print("LIMITE probados %d, sin sitio %d, sin camino %d" % [hechos, sin_sitio, sin_camino])
	datos.limite = [hechos, sin_sitio]
	comprobar(hechos > sin_sitio, "limite", "en %d de %d sitios no cabe el cuerpo" % [sin_sitio, hechos + sin_sitio])

## Se llega andando a menos de 0,8 m de ahí
func hay_camino(x: float, z: float) -> bool:
	if fina(x, z) >= 0: return true
	var y := terreno_en(x, z) + 0.7
	for a: int in [-1, 0, 1]:
		for b: int in [-1, 0, 1]:
			var k: int = celda(x, z) + b * mw + a
			if k >= 0 and k < malt.size() and not is_nan(malt[k]) and not rayo(Vector3(x, y, z), Vector3(centro(k).x, malt[k] + 0.7, centro(k).y)): return true
	return false

## Empuja contra todo lo que corta el paso en el paisaje: árboles, rocas, tapias, edificios y cortados
func obstaculos(j: Jugador, par: PackedStringArray) -> void:
	if not malla(): return
	var l: Array = []
	var casillas := {}
	for k in range(mw + 1, mw * mh - mw - 1):
		if is_nan(malt[k]): continue
		var n := Vector2.ZERO
		for a in [-1, 0, 1]:
			for b in [-1, 0, 1]:
				var h := malt[k + b * mw + a]
				if is_nan(h) or absf(h - malt[k]) > 0.5: n += Vector2(a, b)
		if n == Vector2.ZERO: continue
		var p := centro(k)
		if fina(p.x, p.y) >= 0 or not dentro(Vector3(p.x + n.x, 0, p.y + n.y)): continue
		# qué hay delante: contra lo construido se prueba el doble de sitios y en tres rumbos
		var y := malt[k] + 0.9
		var obra: bool = rayo(Vector3(p.x, y, p.y), Vector3(p.x + n.normalized().x * 1.2, y, p.y + n.normalized().y * 1.2)) and not r_rayo.collider.name in ["Troncos", "Rocas", "Suelo"]
		var paso := 1.5 if obra else 3.0
		var c := Vector3i(int(floorf(p.x / paso)), int(obra), int(floorf(p.y / paso)))
		if casillas.has(c): continue
		casillas[c] = true
		l.append([Vector3(p.x, malt[k], p.y), n.normalized(), obra])
	var fr := clampf(float(argumento("fraccion", "1")), 0.02, 1.0)
	print("OBSTACULOS %d puntos de empuje" % l.size())
	datos.obstaculos = l.size()
	comprobar(l.size() > 50, "obstaculos", "solo hay %d puntos" % l.size())
	for i in reparto(par, l.size()):
		if fr < 1.0 and fmod(i * 0.61803, 1.0) > fr and not par[1].begins_with("i"): continue
		var p: Vector3 = l[i][0]
		repetir = "obstaculos:i%d" % i
		if not cabe_aqui(p): continue
		var g := atan2(-l[i][1].x, -l[i][1].y)
		for k: float in ([0.0, 0.8, -0.8] if l[i][2] else [0.0]):
			accion = "obstáculo %s rumbo=%.0f" % [donde(p), rad_to_deg(g + k)]
			await empujar(j, p, g + k, true, 130, g)

## Repite un empujón concreto y cuenta por dónde pasa: x,y,z,rumbo,corre,segundos[,foto]
func empuje(j: Jugador, a: PackedStringArray) -> void:
	if not comprobar(a.size() >= 6, "empuje", "faltan datos: x,y,z,rumbo,corre,segundos"): return
	var g := deg_to_rad(float(a[3]))
	repetir = "empuje:" + ",".join(a)
	if not await poner(j, float(a[0]), float(a[2]), float(a[1]), g):
		nota("empuje", "el cuerpo no cabe en la partida")
		return
	accion = "empuje " + ",".join(a)
	print("EMPUJE ", ",".join(a))
	j.guion_corre = a[4] == "1"
	for i in int(float(a[5]) / paso_f):
		j.guion_mov = hacia(g)
		if not await paso_vigilado(j): break
		if i % 30 == 0: print("   t=%.2f %s suelo=%s trepa=%.2f rejilla=%.2f" % [i * paso_f, donde(j.global_position), j.is_on_floor(), j.get("_trepa") if trepa(j) else -1.0, respecto_rejilla(j.global_position)])
	j.guion_mov = Vector3.ZERO
	if a.size() > 6 and not sin_ventana:
		normalizar()
		await esperar(90)
		await foto(a[6])
		acelerar()
	if epoca() != "hoy":      # qué hay alrededor, para saber contra qué se ha parado
		for k in 16:
			for h: float in [0.15, 0.6, 1.2]:
				var d := j.global_position + ARRIBA * h
				if rayo(d, d + hacia(k * TAU / 16.0) * 0.7): print("   MALLA %d grados, a %.2f m del suelo: %s a %.2f m, normal %s" % [k * 360 / 16, h, r_rayo.collider.name, d.distance_to(r_rayo.position), r_rayo.normal.snapped(Vector3.ONE * 0.01)])
	if not await escapa(j, g): anotar("atasco", j.global_position, "ningun rumbo sirve")

# ------------------------------------------------------------------ suelo sin huecos y sitios sin salida

var sin_suelo := PackedVector3Array()
## Suelo bajo (x, z) mirando desde el cielo, aunque haya encima un tejado, un árbol o una roca; NAN si no hay
func suelo_firme(x: float, z: float, fijos: Array[RID]) -> float:
	q_rayo.exclude = fijos
	var hay := rayo(Vector3(x, 90.0, z), Vector3(x, -90.0, z))
	q_rayo.exclude = []
	return r_rayo.position.y if hay else NAN

## Rayos cada 0,25 m en todo lo que encierra el límite, y cada 0,05 m en la junta de la parcela
func suelo(par: PackedStringArray) -> void:
	if not comprobar(mundo.paisaje != null and "LIMITE" in recinto(), "paisaje", "no está cargado"): return
	var li: PackedVector2Array = recinto().LIMITE
	var r := Rect2(li[0], Vector2.ZERO)
	for p in li: r = r.expand(p)
	# solo cuentan como suelo la parcela y el terreno: el cuerpo del paisaje con más triángulos
	var fijos: Array[RID] = []
	var terreno: StaticBody3D = null
	var caras := 0
	for b: StaticBody3D in mundo.paisaje.find_children("*", "StaticBody3D", true, false):
		var n := 0
		for f in b.find_children("*", "CollisionShape3D", false, false):
			if f.shape is ConcavePolygonShape3D: n += f.shape.get_faces().size()
			elif f.shape is HeightMapShape3D: n += 100000000
		if n > caras:
			caras = n
			if terreno: fijos.append(terreno.get_rid())
			terreno = b
		else: fijos.append(b.get_rid())
	comprobar(terreno != null, "suelo", "el paisaje no tiene terreno")
	var id_terreno := terreno.get_instance_id()
	var filas := reparto(par, int(r.size.y / 0.25))
	var ancho := int(r.size.x / 0.25)
	var rayos := 0
	var huecos := 0
	var grietas := 0
	var peor := [0.0, Vector3.ZERO]
	var escalon := [0.0, Vector3.ZERO]
	var fuera_cota := 0
	var antes_y := PackedFloat32Array()
	var antes_q := PackedInt64Array()
	antes_y.resize(ancho)
	antes_q.resize(ancho)
	var esfera := SphereShape3D.new()
	esfera.radius = 0.2
	for iz: int in filas:
		var z := r.position.y + (iz + 0.5) * 0.25
		var ult := NAN
		var ult_q := 0
		for ix in ancho:
			var x := r.position.x + (ix + 0.5) * 0.25
			var y := NAN
			var q := 0
			if dentro(Vector3(x, 0, z)):
				rayos += 1
				y = suelo_firme(x, z, fijos)
				q = r_rayo.collider_id if not is_nan(y) else 0
				if is_nan(y):
					# ¿cabe por ahí una bola del ancho del cuerpo?
					var c := mundo.altura_de(x, z) as float
					q_forma.exclude = fijos
					var tapa := choca(esfera, Vector3(x, c + 0.1, z)) or choca(esfera, Vector3(x, c - 0.1, z)) or choca(esfera, Vector3(x, c - 0.35, z))
					q_forma.exclude = []
					if tapa: grietas += 1
					else:
						huecos += 1
						anotar("hueco", Vector3(x, c, z), "no hay suelo")
				else:
					if q == id_terreno:
						var dy: float = y - mundo.altura_de(x, z)
						if absf(dy) > absf(peor[0]): peor = [dy, Vector3(x, y, z)]
						if absf(dy) > 0.25: fuera_cota += 1
					# junta entre la parcela y el terreno: se mira cinco veces más fino
					for v in [[ult, ult_q, Vector2(-1, 0)], [antes_y[ix], antes_q[ix], Vector2(0, -1)]]:
						if v[1] == 0 or v[1] == q or is_nan(v[0]): continue
						if absf(v[0] - y) > absf(escalon[0]) and absf(v[0] - y) < 0.55: escalon = [v[0] - y, Vector3(x, y, z)]
						for k in 25:
							@warning_ignore("integer_division")
							var fx: float = x + v[2].x * 0.05 * (k % 5) + v[2].y * 0.05 * (k / 5 - 2)
							@warning_ignore("integer_division")
							var fz: float = z + v[2].y * 0.05 * (k % 5) + v[2].x * 0.05 * (k / 5 - 2)
							rayos += 1
							if is_nan(suelo_firme(fx, fz, fijos)):
								grietas += 1
								if not choca(esfera, Vector3(fx, y + 0.1, fz)) and not choca(esfera, Vector3(fx, y - 0.15, fz)):
									huecos += 1
									anotar("hueco", Vector3(fx, y, fz), "la junta de la parcela está abierta")
			ult = y
			ult_q = q
			antes_y[ix] = y
			antes_q[ix] = q
		if iz % 40 == 0: await cuadro()
	comprobaciones += rayos
	print("SUELO %d rayos, %d huecos, %d rendijas por las que no cabe el cuerpo; mayor escalón en la junta %.2f m en %s" % [rayos, huecos, grietas, escalon[0], donde(escalon[1])])
	print("SUELO terreno frente a altura(): peor diferencia %.2f m en %s; %d rayos se apartan más de 0,25 m" % [peor[0], donde(peor[1]), fuera_cota])
	comprobar(fuera_cota < rayos * 0.002, "suelo", "%d rayos se apartan más de 0,25 m de altura()" % fuera_cota)
	datos.suelo = {"rayos": rayos, "huecos": huecos, "rendijas": grietas, "escalon": snappedf(escalon[0], 0.01), "desfase": snappedf(peor[0], 0.01)}

## Sitios a los que se puede caer y de los que no se puede volver: primero por cálculo y luego con el personaje
func trampas(j: Jugador) -> void:
	# de cada celda alcanzable se busca la vuelta a la entrada, subiendo como mucho 0,5 m
	var vuelve := PackedByteArray()
	vuelve.resize(RW * RH)
	var cola := PackedInt32Array([fina(mundo.inicio.x, mundo.inicio.z)])
	vuelve[cola[0]] = 1
	var i := 0
	while i < cola.size():
		var c := cola[i]
		i += 1
		for v: int in [1, -1, RW, -RW]:
			var q := c + v
			if vuelve[q] or is_nan(alt[q]) or alt[c] - alt[q] > 0.5: continue
			vuelve[q] = 1
			cola.append(q)
	var grupos: Array[PackedInt32Array] = []
	for c in RW * RH:
		if is_nan(alt[c]) or vuelve[c]: continue
		var g := PackedInt32Array([c])
		vuelve[c] = 2
		var k := 0
		while k < g.size():
			for v: int in [1, -1, RW, -RW]:
				var q := g[k] + v
				if vuelve[q] or is_nan(alt[q]): continue
				vuelve[q] = 2
				g.append(q)
			k += 1
		if g.size() >= 12: grupos.append(g)
	comprobaciones += cola.size()
	print("TRAMPAS %d zonas sin vuelta por cálculo, de %s m2" % [grupos.size(), grupos.map(func(g: PackedInt32Array) -> float: return snappedf(g.size() * RG * RG, 0.01))])
	datos.trampas = 0
	for g in grupos:
		# el centro del grupo, y desde ahí 16 rumbos corriendo
		@warning_ignore("integer_division")
		var medio := g.size() / 2
		var p := Vector3.INF
		for k in g.size():      # la celda más céntrica en la que cabe el cuerpo
			var c := g[(medio + (k + 1) / 2 * (1 if k % 2 else -1) + g.size()) % g.size()]
			var s := Vector3(RX + (c % RW) * RG, alt[c], RZ + floorf(c / float(RW)) * RG)
			if cabe_aqui(s):
				p = s
				break
		if p == Vector3.INF: continue
		var sale := false
		accion = "zona sin vuelta de %.1f m2" % (g.size() * RG * RG)
		for k in 16:
			if sale: break
			await poner_en(j, p + ARRIBA * 0.05, 0.0)
			j.guion_corre = true
			for t in 360:
				j.guion_mov = hacia(k * TAU / 16.0 + 0.5 * sin(t * 0.05))
				if not await paso_vigilado(j): break
				var f := fina(j.global_position.x, j.global_position.z)
				if j.is_on_floor() and (f < 0 or (vuelve[f] == 1 and absf(alt[f] - j.global_position.y) < 0.3)):
					sale = true
					break
		if not sale:
			datos.trampas += 1
			anotar("trampa", p, "se entra y no se sale: %.1f m2" % (g.size() * RG * RG))
		else: print("   %s: el personaje sí sale" % donde(p))

# ------------------------------------------------------------------ lo que se ve frente a lo que se toca

const CAPA_VISIBLE := 1 << 10
var q_ve := PhysicsRayQueryParameters3D.new()
var r_ve := PhysicsIntersectRayResult3D.new()

func ve(a: Vector3, b: Vector3) -> bool:
	q_ve.from = a
	q_ve.to = b
	return esp.intersect_ray_into(q_ve, r_ve)

## Compara las mallas visibles con las colisiones: muros que se atraviesan, muros invisibles y pies hundidos o en el aire
func fantasmas() -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = CAPA_VISIBLE
	cuerpo.collision_mask = 0
	var tri := 0
	for m: MeshInstance3D in mundo.find_children("*", "MeshInstance3D", true, false):
		if mundo.jugador.is_ancestor_of(m) or m.mesh == null or m.visibility_range_begin > 0.0: continue
		if epoca() != "hoy" and not m.is_visible_in_tree(): continue      # el escaneo y el paisaje de hoy siguen ahí, escondidos
		if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or mundo.epocas.gente.any(func(g: Node) -> bool: return g.is_ancestor_of(m)): continue
		if epoca() != "hoy" and cuerpo.get_child_count() >= 1:      # un solo cuerpo con toda la obra no le cabe a la física
			mundo.add_child(cuerpo)
			cuerpo = StaticBody3D.new()
			cuerpo.collision_layer = CAPA_VISIBLE
			cuerpo.collision_mask = 0
		var f := ConcavePolygonShape3D.new()
		var c := m.mesh.get_faces()
		if c.is_empty(): continue
		f.set_faces(c)
		f.backface_collision = true
		var s := CollisionShape3D.new()
		s.shape = f
		cuerpo.add_child(s)
		cuerpo.set_meta("malla", str(mundo.get_path_to(m)))
		s.transform = m.global_transform
		@warning_ignore("integer_division")
		tri += c.size() / 3
	mundo.add_child(cuerpo)
	comprobar(tri > 100000, "fantasmas", "solo hay %d triángulos visibles" % tri)
	await preparar(PackedStringArray(["fantasmas"]))
	q_ve.collision_mask = CAPA_VISIBLE
	rejilla()
	var r := comparar(Rect2i(4, 4, RW - 8, RH - 8))
	var abs_d := PackedFloat32Array()
	for d in r.difs: abs_d.append(absf(d))
	abs_d.sort()
	comprobaciones += r.difs.size() + r.pares
	print("VISIBLE %d triángulos; suelo comparado en %d sitios: p95 %.3f m, p99 %.3f m, %d sitios sin suelo visible" % [tri, r.difs.size(), percentil(abs_d, 0.95), percentil(abs_d, 0.99), r.sin_ver])
	datos.suelo_p95 = snappedf(percentil(abs_d, 0.95), 0.001)
	comprobar(percentil(abs_d, 0.95) < 0.08, "pies", "el suelo que se pisa y el que se ve difieren %.2f m en el 5 %% peor" % percentil(abs_d, 0.95))
	for g in agrupar(r.malos, 0.6).slice(0, 8): print("   pies %s %.2f m, %d celdas en %s" % ["en el aire" if g[0][2] > 0 else "hundidos", absf(g[0][2]), g.size(), donde(g[0][1])])
	datos.pies_mal = r.malos.size()
	var gc := agrupar(r.cruces, 0.6)
	print("FANTASMAS %d pasos comprobados, %d cruzan algo visible, en %d grupos" % [r.pares, r.cruces.size(), gc.size()])
	datos.fantasmas = [r.pares, r.cruces.size(), gc.size()]
	for g in gc:
		# un trozo suelto del escaneo no es un muro: hacen falta varios pasos seguidos
		if g.size() >= 5:
			anotar("muro_fantasma", g[0][1], "%d pasos de 0,2 m atraviesan algo que se ve" % g.size())
			var de := {}
			for x in g: de[x[2]] = de.get(x[2], 0) + 1
			print("   mallas: ", de)
	# control: una lámina que se ve y no se toca, cruzada en la nave, y un suelo visible 30 cm por encima del que se pisa
	var falso := StaticBody3D.new()
	falso.collision_layer = CAPA_VISIBLE
	falso.collision_mask = 0
	for e in [[Vector3(2.4, 2.5, 0.05), Vector3(0, 1.3, 0.05)], [Vector3(1.6, 0.04, 1.6), Vector3(0, 0.3, -2.0)]]:
		var s := CollisionShape3D.new()
		s.shape = BoxShape3D.new()
		s.shape.size = e[0]
		s.position = e[1]
		falso.add_child(s)
	falso.position = Vector3(0, alt[fina(0, 5)], 5.0)
	mundo.add_child(falso)
	for i in 3: await get_tree().physics_frame
	var c := comparar(Rect2i(160, 220, 50, 40))
	comprobar(agrupar(c.cruces, 0.6).any(func(g: Array) -> bool: return g.size() >= 5), "fantasmas", "no se detecta una lámina visible y sin colisión puesta a propósito")
	comprobar(c.malos.size() >= 20, "fantasmas", "no se detecta un suelo falso puesto a propósito")

## Lo que se ve frente a lo que se toca, cada 0,2 m, en unas celdas de la rejilla
func comparar(celdas: Rect2i) -> Dictionary:
	var r := {"difs": PackedFloat32Array(), "malos": [], "sin_ver": 0, "cruces": [], "pares": 0}
	for cz in range(celdas.position.y, celdas.end.y, 2):
		for cx in range(celdas.position.x, celdas.end.x, 2):
			var q := cz * RW + cx
			if is_nan(alt[q]): continue
			var p := Vector3(RX + cx * RG, alt[q], RZ + cz * RG)
			if ve(p + ARRIBA * 0.45, p + Vector3.DOWN * 0.8):
				var d := p.y - r_ve.position.y
				r.difs.append(d)
				if absf(d) > 0.10: r.malos.append([absf(d), p, d])
			else: r.sin_ver += 1
			# muros que se ven y se atraviesan: entre celdas vecinas a las que se llega no puede haber nada visible
			for v: int in [1, RW]:
				var o := q + v * 2
				if is_nan(alt[o]) or is_nan(alt[q + v]) or absf(alt[o] - alt[q]) > 0.3: continue
				r.pares += 1
				var b := Vector3(RX + (o % RW) * RG, 0, RZ + floorf(o / float(RW)) * RG)
				var y := maxf(alt[o], alt[q])
				var n := 0
				for h: float in [0.75, 1.15, 1.55]:
					if ve(Vector3(p.x, y + h, p.z), Vector3(b.x, y + h, b.z)): n += 1
				if n > 0: r.cruces.append([n, p, r_ve.collider.get_meta("malla", "") if r_ve.collider else "", b])
	return r

## Junta en grupos los elementos [peso, posición, ...] que están a menos de r metros, del mayor al menor peso
func agrupar(l: Array, r: float) -> Array:
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var g: Array = []
	for e in l:
		var puesto := false
		for x in g:
			if x.any(func(o: Array) -> bool: return o[1].distance_squared_to(e[1]) < r * r):
				x.append(e)
				puesto = true
				break
		if not puesto: g.append([e])
	g.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	return g

# ------------------------------------------------------------------ la prueba se prueba a sí misma

func caza(que: String, tipo: String) -> void:
	ensayo = false
	registro.ensayo = false
	var n: int = cazados.get(tipo, 0)
	print("AUTOPRUEBA %-34s %s" % [que, "bien (%d)" % n if n else "NO SE DETECTA"])
	comprobar(n > 0, "autoprueba", "%s no se detecta (%s)" % [que, tipo])
	cazados.clear()

## Provoca cada defecto y exige que su detector salte. Si uno no salta, los "sin fallos" de las demás pruebas no valen.
func autoprueba() -> void:
	var j := await preparar(PackedStringArray(["autoprueba"]))
	rejilla()
	var con_malla := malla()
	if con_malla: guiar()
	var centro_n := Vector3(0.0, alt[fina(0, 4)] + 0.05, 4.0)
	# 1. andar normal no debe dar ningún suceso, y la velocidad debe ser la del juego
	accion = "autoprueba: andar normal"
	for corre in [false, true]:
		# andando hacia el ábside; corriendo, del ábside a los pies. Segundo y medio para coger la velocidad
		await poner_en(j, centro_n if not corre else Vector3(0.0, alt[fina(0, -9)] + 0.05, -9.0), PI if corre else 0.0)
		j.guion_corre = corre
		for i in 180:
			j.guion_mov = Vector3.FORWARD if not corre else Vector3.BACK
			await paso_vigilado(j)
		var a := j.global_position
		for i in 120: await paso_vigilado(j)
		var v := plano(j.global_position).distance_to(plano(a))
		comprobar(absf(v - (j.TROTAR if corre else j.ANDAR)) < 0.08, "velocidad", "en un segundo %s %.2f m" % ["corre" if corre else "anda", v])
	# 2. la física acelerada da la misma trayectoria que la normal, y un episodio repetido también
	var h: Array[int] = []
	for activo in [true, false]:
		PhysicsServer3D.space_set_active(mundo.get_world_3d().space, activo)
		huella = 0
		await poner_en(j, centro_n, 0.0)
		for i in 600:
			j.guion_mov = hacia(i * 0.013)
			await paso_vigilado(j)
		h.append(huella)
	comprobar(h[0] == h[1], "autoprueba", "la trayectoria cambia al no simular el espacio")
	h.clear()
	for k in 2:
		huella = 0
		await episodio(j, 99, 3)
		h.append(huella)
		if k == 0: await episodio(j, 98, 1)
	comprobar(h[0] == h[1], "autoprueba", "repetir un episodio no da la misma trayectoria")
	# 3. defectos provocados
	ensayo = true
	var ticks := Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = 40
	for i in 6: await paso_vigilado(j)
	Engine.physics_ticks_per_second = ticks
	caza("paso de física cambiado", "paso_fisica")
	await poner_en(j, centro_n, 0.0)
	ensayo = true
	for i in 30: await paso_vigilado(j)
	j.global_position += Vector3(0.0, 0.0, 0.5)
	await paso_vigilado(j)
	caza("teletransporte de medio metro", "salto")
	# a través del muro norte de la nave, a paso de hombre
	for tipo in ["atravesado", "cuerpo_en_muro"]:
		await poner_en(j, centro_n, 0.0)
		ensayo = true
		j.set_physics_process(false)
		for i in 90:
			await paso_vigilado(j)
			j.global_position += Vector3(-0.05, 0, 0)
		j.set_physics_process(true)
		caza("cruzar un muro (%s)" % tipo, tipo)
	await poner_en(j, centro_n, 0.0)
	ensayo = true
	var capas := {}
	for b: StaticBody3D in mundo.find_children("*", "StaticBody3D", true, false):
		capas[b] = b.collision_layer
		b.collision_layer = 0
	for i in 400:
		if not await paso_vigilado(j): break
	for b in capas: b.collision_layer = capas[b]
	caza("quitar el suelo", "vacio")
	# una jaula alrededor del personaje
	await poner_en(j, centro_n, 0.0)
	var jaula := StaticBody3D.new()
	for k in 4:
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		c.shape.size = Vector3(1.4, 3.0, 0.2) if k < 2 else Vector3(0.2, 3.0, 1.4)
		c.position = [Vector3(0, 1, 0.45), Vector3(0, 1, -0.45), Vector3(0.45, 1, 0), Vector3(-0.45, 1, 0)][k]
		jaula.add_child(c)
	jaula.position = centro_n
	mundo.add_child(jaula)
	ensayo = true
	if not await escapa(j, 0.0): anotar("atasco", j.global_position, "")
	jaula.free()
	caza("encerrar al personaje", "atasco")
	# subido a un cajón de 1,2 m que no estaba al calcular hasta dónde se llega
	var cajon := StaticBody3D.new()
	var tapa := CollisionShape3D.new()
	tapa.shape = BoxShape3D.new()
	tapa.shape.size = Vector3(2.0, 1.2, 2.0)
	cajon.add_child(tapa)
	cajon.position = centro_n + ARRIBA * 0.55
	mundo.add_child(cajon)
	for i in 3: await get_tree().physics_frame
	await poner_en(j, centro_n + ARRIBA * 1.2, 0.0)
	ensayo = true
	for i in 30: await paso_vigilado(j)
	cajon.free()
	caza("subir a donde no se llega", "encaramado")
	# temblor del cuerpo y de la cámara
	for tipo in ["temblor_cuerpo", "temblor_visible"]:
		await poner_en(j, centro_n, 0.0)
		for i in 20: await paso_vigilado(j)
		ensayo = true
		j.set_physics_process(false)
		var y := j.global_position.y
		for i in 300:
			j.global_position.y = y + (0.04 if tipo == "temblor_cuerpo" else 0.2) * sin(i * TAU / 14.0)
			await paso_vigilado(j)
		j.set_physics_process(true)
		caza("sube y baja sin parar (%s)" % tipo, tipo)
	# la cámara dentro de un muro y al otro lado
	for par in [["camara_en_muro", "cámara metida en un muro"], ["camara_tras_muro", "cámara al otro lado de un muro"]]:
		await poner_en(j, centro_n, 0.0)
		for i in 40: await paso_vigilado(j)
		var lado := centro_n + ARRIBA * 1.5
		rayo(lado, lado + Vector3(-6, 0, 0))
		var muro := r_rayo.position
		ensayo = true
		j.set_process(false)
		for i in 40:
			j.dist_real = 0.1
			j.camara.global_position = muro + (Vector3(-0.02, 0, 0) if par[0] == "camara_en_muro" else Vector3(-0.4, 0, 0))
			await paso_vigilado(j)
		j.set_process(true)
		caza(par[1], par[0])
	if con_malla:
		var li: PackedVector2Array = recinto().LIMITE
		var fuera_l := li[0] + (li[0] - Vector2.ZERO).normalized() * 2.0
		await poner_en(j, centro_n, 0.0)
		ensayo = true
		j.global_position = Vector3(fuera_l.x, suelo_del_mundo(fuera_l.x, fuera_l.y), fuera_l.y)
		await paso_vigilado(j)
		caza("salir del límite", "fuera_limite")
		await poner_en(j, Vector3(40, mundo.altura_de(40, 60) - 1.4, 60), 0.0)
		ensayo = true
		revisar_altura(j.global_position)
		caza("estar bajo el terreno", "bajo_suelo")
		# un suelo sin terreno tiene huecos
		ensayo = true
		var cuerpo: StaticBody3D = null
		for b: StaticBody3D in mundo.paisaje.find_children("*", "StaticBody3D", true, false):
			if b.find_children("*", "CollisionShape3D", false, false).any(func(f: CollisionShape3D) -> bool: return f.shape is ConcavePolygonShape3D and f.shape.get_faces().size() > 200000): cuerpo = b
		if cuerpo:
			cuerpo.collision_layer = 0
			await suelo(PackedStringArray(["suelo", "700", "1252"]))
			cuerpo.collision_layer = 1
			datos.erase("suelo")
		caza("terreno sin colisión", "hueco")
		# un pozo en la nave con dos peldaños por fuera y paredes de un metro: se sube, se cae dentro y no se sale
		var pozo := StaticBody3D.new()
		var b0 := Vector3(0.2, alt[fina(0.2, 7.5)], 7.5)
		for e in [[Vector3(2.2, 2.0, 0.3), Vector3(0, 0, 0.95)], [Vector3(2.2, 2.0, 0.3), Vector3(0, 0, -0.95)], [Vector3(0.3, 2.0, 2.2), Vector3(0.95, 0, 0)], [Vector3(0.3, 2.0, 2.2), Vector3(-0.95, 0, 0)],
			[Vector3(2.2, 1.34, 0.6), Vector3(0, 0, 1.4)], [Vector3(2.2, 0.68, 0.6), Vector3(0, 0, 2.0)]]:
			var c := CollisionShape3D.new()
			c.shape = BoxShape3D.new()
			c.shape.size = e[0]
			c.position = e[1]
			pozo.add_child(c)
		pozo.position = b0      # antes de añadirlo: con el espacio parado, mover un cuerpo ya puesto no se nota
		mundo.add_child(pozo)
		for i in 3: await get_tree().physics_frame
		var guarda := alt.duplicate()
		var guarda_q := quien.duplicate()
		alt.fill(NAN)
		var c0 := fina(mundo.inicio.x, mundo.inicio.z)
		alt[c0] = suelo_en(mundo.inicio.x, mundo.inicio.z, 1.0)
		inundar(PackedInt32Array([c0]))
		ensayo = true
		await trampas(j)
		pozo.free()
		alt = guarda
		quien = guarda_q
		caza("pozo sin salida", "trampa")
	# errores y avisos del registro
	for k in 3:
		registro.ensayados = 0
		registro.ensayo = true
		if k == 0: push_error("error provocado por la autoprueba")
		elif k == 1: push_warning("aviso provocado por la autoprueba")
		else: load("res://no_existe_%d.tres" % k)
		registro.ensayo = false
		print("AUTOPRUEBA registro %-24s %s" % [["push_error", "push_warning", "error del motor"][k], "bien" if registro.ensayados else "NO SE DETECTA"])
		comprobar(registro.ensayados > 0, "autoprueba", "el registro no recoge los errores (%d)" % k)
	datos.detectores = 15
	resumen_movimiento()

## Deja un aviso y un error en el registro pero dice que todo va bien: el lanzador tiene que darse cuenta
func canario(par: PackedStringArray) -> void:
	comprobar(true, "canario")
	registro.ensayo = true
	var que := par[1] if par.size() > 1 else "aviso"
	if que == "aviso": push_warning("CANARIO: aviso puesto a propósito")
	elif que == "error": push_error("CANARIO: error puesto a propósito")
	elif que == "colgado":
		accion = "canario colgado"
		await nunca
	await esperar(5)

signal nunca
