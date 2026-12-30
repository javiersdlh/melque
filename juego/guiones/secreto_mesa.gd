extends Node3D
## Un secreto de la época actual: de noche, bajo la cúpula, quien la alumbra con la linterna, la apaga allí mismo y se queda
## quieto a oscuras ve un momento la mesa de la leyenda: el suelo, hacia el altar, se vuelve transparente y ella está abajo, en un túnel. Luego se cierra.
## Sale siempre en el mismo sitio y con el mismo giro, esté donde esté quien mira, y no se mueve.
## Nada se abre de verdad: ni el suelo ni sus choques cambian, y no cuenta como punto visto.
## Todo está aquí: el resto del juego no sabe que existe. Mientras no se está en el sitio, cada cuadro cuesta cuatro comparaciones.

const RADIO := 1.8                # cerca del centro del crucero, que es el origen
const ALUMBRAR := 0.7             # segundos con la luz en la cúpula
const GRACIA := 1.5               # desde que la luz deja la cúpula hasta que se apaga
const QUIETO := 5.0
const DURA := 30.0
const LEJOS := 4.2                # del centro de la ventana
const LEER := 3.4                 # como los puntos de interés
const HONDO := 1.6                # del suelo de la iglesia al del túnel
const TUNEL_ALTO := 0.84          # la malla del túnel, bajada para que no asome por encima del suelo
# Sitio fijo, entre el centro del crucero y el altar, un poco a la derecha del eje: así, en tercera persona, desde el centro y mirando
# al altar, el cuerpo no tapa la mesa. La ventana queda algo más cerca del centro que la mesa,
# que está abajo: así se ve entera desde todo el cuadrado de RADIO, en las dos vistas (prueba «mesa:fija»)
const VENTANA := Vector3(0.35, 0.0, -0.75)       # centro, a la altura del suelo
const MESA := Vector3(0.8, -HONDO, -1.5)
const RADIO_VENTANA := 2.4
# A lo largo del túnel: hacia el castillo de Montalbán. Melque, 39,75089 N 4,37303 O; el castillo, 39,75302 N 4,42385 O: 4,4 km, rumbo 273°.
# El ábside (-z) mira a 68°, así que en el juego cae a 205° de él
const HACIA_CASTILLO := Vector3(-0.424, 0.0, 0.906)
const NOCHE := 2
const MALLA := "res://secretos/mesa.res"
const MOTAS := "res://secretos/motas.res"
const TUNEL := "res://secretos/tunel.res"
const COLOR_LEYENDA := Color(0.46, 0.66, 0.88)      # azul: ni documentado, ni probable, ni hipótesis
const TITULO := "La mesa de Salomón"
const TEXTO := "Cuentan que el rey Salomón mandó hacer una mesa de oro para el Templo de Jerusalén. Roma se la llevó como botín, y de Roma la tomaron los visigodos. Cuando cayó su reino, los vencidos huyeron con sus tesoros hacia los Montes de Toledo, y hay quien dice que escondieron la mesa en Melque. Dicen que sigue bajo tierra, en unos túneles que, según la leyenda, unirían Melque con el castillo de Montalbán. Los viejos del lugar cuentan también que en ellos guardaron sus tesoros los templarios cuando tuvieron que marcharse."
const DUDAS := "Es una leyenda: no hay prueba de que la mesa estuviera en Melque ni de que existan esos túneles. El aspecto de la mesa y del túnel, y la forma de descubrirla, son cosa del juego."
const FUENTES := "1 Reyes 7, 48; Éxodo 25, 23-30 (medidas); Flavio Josefo, La guerra de los judíos, VII (siglo I); Procopio, Guerras, V, 12 (siglo VI); P. Guerrero Ventas, Por tierras de Montalbán (1988); J. I. Carmona Sánchez, en leyendasdetoledo.com (2006), y su libro Santa María de Melque y el tesoro de Salomón (2014), a través de resúmenes; J. Torres Fernández, blog Ianua Caeli (2009); Wikipedia, artículos «Mesa de Salomón» y «Santa María de Melque»"
## Para el menú: una pista que no lo cuenta todo y, aparte, los pasos
const PISTA := "Una leyenda dice que la mesa de oro del rey Salomón sigue escondida bajo tierra, en Melque. Para verla, vaya a la iglesia de hoy cuando sea de noche y póngase en el centro. Lleve la luz a lo más alto; después, quédese quieto y a oscuras."
const SOLUCION: Array[String] = [
	"Vaya a la época actual (hoy) y ponga el momento del día en «Noche».",
	"Entre en la iglesia y colóquese en el centro, justo debajo de la cúpula.",
	"Encienda la linterna y alumbre la cúpula, encima de usted, durante un segundo.",
	"Apague la linterna sin moverse de ahí.",
	"Espere unos cinco segundos a oscuras, sin andar. Puede mirar alrededor.",
	"Mire al suelo, hacia el altar: se vuelve transparente y abajo se ve la mesa de Salomón. Sale siempre en ese sitio. Acérquese y pulse la tecla de usar (E, o A en el mando) para leer la leyenda.",
	"Dura unos treinta segundos. Se cierra antes si enciende la linterna o se aleja. Puede repetirlo cuando quiera.",
]

var mundo
var paso := 0                     # 0 falta alumbrar la cúpula; 1 alumbrada, falta apagar; 2 a oscuras y quieto
var mesa: Node3D                  # la mesa, el túnel y lo oscuro; el origen, en el suelo del túnel, bajo la mesa
var luz: OmniLight3D               # el poco resplandor que sale por la ventana
var materiales: Array[ShaderMaterial] = []
var presencia := 0.0
var vida := 0.0
var apariciones := 0              # para las pruebas
var _t := 0.0
var _sitio := Vector3.ZERO
var _se_va := false
var _malla: Mesh
var _malla_motas: Mesh
var _malla_tunel: Mesh
var _lista: Node3D         # preparada y sin verse mientras se espera quieto: así no hay tirón al salir

func _process(dt: float) -> void:
	if mesa: vivir(dt)
	else: esperar(dt)

func aqui_y_ahora() -> bool:
	return mundo.epocas.actual == "hoy" and not mundo.epocas.ocupada and int(Ajustes.v.hora) == NOCHE and mundo.interfaz.estado != "inicio"

func esperar(dt: float) -> void:
	var p: Vector3 = mundo.jugador.global_position
	if absf(p.x) > RADIO or absf(p.z) > RADIO or p.y > 2.0 or not aqui_y_ahora():
		if paso > 0: olvidar()      # se va por el plano, un viaje o el menú: lo preparado no se queda en la escena
		_t = 0.0
		return
	var encendida: bool = mundo.linterna.visible
	match paso:
		0:
			_t = _t + dt if encendida and alumbra_cupula() else 0.0
			if _t < ALUMBRAR: return
			paso = 1
			_t = 0.0
		1:
			if encendida:
				_t = 0.0 if alumbra_cupula() else _t + dt
				if _t > GRACIA: olvidar()
				return
			paso = 2
			_t = 0.0
			_sitio = p
			if _malla == null and ResourceLoader.exists(MALLA) and ResourceLoader.exists(MOTAS) and ResourceLoader.exists(TUNEL):      # se quedan cargadas
				_malla = load(MALLA)
				_malla_motas = load(MOTAS)
				_malla_tunel = load(TUNEL)
			preparar()
		2:
			if encendida or Vector2(p.x - _sitio.x, p.z - _sitio.z).length() > 0.25:
				olvidar()
				return
			_t += dt
			if _t < QUIETO:
				# delante de la cámara, vacía: la gráfica compila ahora lo suyo, no al aparecer
				if _lista: _lista.global_position = mundo.jugador.camara.global_position - mundo.jugador.camara.global_basis.z * 2.5
				return
			aparecer()
			olvidar()

func olvidar() -> void:
	paso = 0
	_t = 0.0
	if _lista: _lista.queue_free()
	_lista = null

func capa(sombreador: String, orden: int, sigue: ShaderMaterial = null) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://secretos/%s.gdshader" % sombreador)
	m.render_priority = orden
	m.next_pass = sigue
	materiales.append(m)
	return m

func pieza(malla: Mesh, m: ShaderMaterial) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malla
	n.material_override = m
	n.layers = 4      # fuera de las sondas de reflejo, como las marcas
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.ignore_occlusion_culling = true      # está detrás del suelo
	return n

func preparar() -> void:
	if _malla == null or _lista: return
	materiales.clear()
	_lista = Node3D.new()
	var hoja := QuadMesh.new()
	hoja.size = Vector2.ONE * (RADIO_VENTANA * 2.0 + 0.6)
	hoja.orientation = PlaneMesh.FACE_Y
	var fondo := pieza(hoja, capa("hondo", -3))
	fondo.name = "Hondo"
	_lista.add_child(fondo)
	var t := capa("tunel", -2)
	for k in ["piedra_color", "piedra_normal"]: t.set_shader_parameter(k, load("res://texturas/detalle/%s.jpg" % k))
	var tunel := pieza(_malla_tunel, t)
	tunel.name = "Tunel"
	tunel.scale.y = TUNEL_ALTO
	_lista.add_child(tunel)
	_lista.add_child(pieza(_malla, capa("mesa_fondo", -1, capa("mesa", 0))))
	var motas := pieza(_malla_motas, capa("motas", 1))
	motas.extra_cull_margin = 0.8
	_lista.add_child(motas)
	luz = OmniLight3D.new()
	luz.light_color = Color(1.0, 0.70, 0.32)
	luz.light_energy = 0.0
	luz.light_specular = 0.0
	luz.light_volumetric_fog_energy = 0.3
	luz.omni_range = 4.0
	luz.omni_attenuation = 1.2
	luz.visible = false
	_lista.add_child(luz)
	add_child(_lista)
	for m in materiales:
		m.set_shader_parameter("presencia", 0.0)
		m.set_shader_parameter("radio", RADIO_VENTANA)

## El haz da en la bóveda de encima del crucero: su centro o, como es ancho (27 grados a cada lado), lo que alumbra 14 grados más arriba.
## En tercera persona la linterna va por delante del cuerpo y su centro se pasaba de la cúpula aunque quedara alumbrada
func alumbra_cupula() -> bool:
	var g: Transform3D = mundo.linterna.global_transform
	var haz := -g.basis.z.normalized()
	if haz.y < 0.6: return false
	for giro: float in [0.0, 0.25]:
		var d := haz.slerp(Vector3.UP, minf(giro / maxf(haz.angle_to(Vector3.UP), 0.001), 1.0)) if giro > 0.0 else haz
		var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(g.origin, g.origin + d * 20.0, 1))
		if not r.is_empty() and r.position.y > 6.0 and absf(r.position.x) < 2.6 and absf(r.position.z) < 2.6: return true
	return false

func aparecer() -> void:
	if _lista == null: return
	apariciones += 1
	presencia = 0.0
	vida = 0.0
	_se_va = false
	mesa = _lista
	_lista = null
	luz.visible = true
	mesa.global_transform = Transform3D(Basis(Vector3.UP, atan2(-HACIA_CASTILLO.z, HACIA_CASTILLO.x)), MESA)
	mesa.get_node("Hondo").global_position = VENTANA
	luz.global_position = Vector3(MESA.x, 0.35, MESA.z)
	for m in materiales: m.set_shader_parameter("centro", VENTANA)
	poner_presencia()

func vivir(dt: float) -> void:
	if not aqui_y_ahora():
		quitar()
		return
	vida += dt
	if mundo.linterna.visible or distancia() > LEJOS or vida > DURA - 2.0: _se_va = true
	presencia = move_toward(presencia, 0.0 if _se_va else 1.0, dt / (2.0 if _se_va else 4.0))
	if _se_va and presencia <= 0.0:
		quitar()
		return
	poner_presencia()
	if se_puede_leer():      # va detrás de la interfaz en el árbol: cambia el aviso que ella acaba de poner
		mundo.interfaz.aviso.visible = true
		mundo.interfaz.aviso.text = ("A   ·   " if mundo.interfaz.con_mando else "E   ·   ") + TITULO
		if mundo.interfaz.has_method("cenir"): mundo.interfaz.cenir(mundo.interfaz.aviso, 1000.0)      # el fondo del letrero, a la medida (lo trae la ronda 2)

## Por dónde del suelo pasa la recta de la cámara a la mesa
func cruce() -> Vector3:
	var o: Vector3 = mundo.jugador.camara.global_position
	var m := mesa.global_position + Vector3.UP * 0.4
	var alto := o.y - VENTANA.y
	if alto < 0.3: return VENTANA
	var p := o.lerp(m, alto / (o.y - m.y))
	return Vector3(p.x, VENTANA.y, p.z)

func poner_presencia() -> void:
	var j: Jugador = mundo.jugador
	var pies := Vector3(0, -1000, 0) if j._solo_sombra else j.global_position
	for m in materiales:
		m.set_shader_parameter("presencia", presencia)
		m.set_shader_parameter("pies", pies)
	luz.light_energy = 0.10 * smoothstep(0.0, 1.0, presencia) * (1.0 + 0.05 * sin(vida * 1.3))

## Hasta el centro de la ventana, por el suelo
func distancia() -> float:
	var p: Vector3 = mundo.jugador.global_position
	return Vector2(p.x - VENTANA.x, p.z - VENTANA.z).length()

## Solo si se ve en pantalla, por la ventana: de espaldas a ella, o mirando a la cúpula, la tecla sigue abriendo la ficha del cimborrio
func se_puede_leer() -> bool:
	if mesa == null or _se_va or presencia <= 0.5 or mundo.interfaz.estado != "" or distancia() >= LEER: return false
	return mundo.jugador.camara.is_position_in_frustum(mesa.global_position + Vector3.UP * 0.6) and cruce().distance_to(VENTANA) < RADIO_VENTANA * 0.8

func quitar() -> void:
	if mesa: mesa.queue_free()
	mesa = null
	luz = null
	materiales.clear()
	olvidar()

## Llega antes que a la interfaz, por estar después en el árbol: con la mesa delante, la tecla la lee a ella
func _unhandled_input(e: InputEvent) -> void:
	if mesa == null or not e.is_action_pressed("usar") or not se_puede_leer(): return
	ficha()
	get_viewport().set_input_as_handled()

## Como las de los puntos de interés, pero no se apunta en Ajustes.vistos. Se cierra igual que ellas
func ficha() -> void:
	var i: Interfaz = mundo.interfaz
	i.volver_a = ""
	var v := i.abrir("ficha", Control.PRESET_CENTER_RIGHT)
	i.sonar("abrir")
	v.add_child(i.parrafo(TITULO, 32, 560))
	var e := i.etiqueta("Leyenda")
	var s: StyleBoxFlat = e.get_theme_stylebox("normal").duplicate()
	s.bg_color = COLOR_LEYENDA
	e.add_theme_stylebox_override("normal", s)
	v.add_child(e)
	v.add_child(i.parrafo(TEXTO, 21, 560))
	v.add_child(HSeparator.new())
	v.add_child(i.parrafo(DUDAS, 18, 560))
	v.add_child(HSeparator.new())
	v.add_child(i.parrafo("Fuentes: " + FUENTES, roundi(14 * minf(i.pequena(), 1.2)), 560, Color(0.95, 0.9, 0.8, 0.8)))
	v.add_child(i.boton("Seguir la visita", i.jugar))
