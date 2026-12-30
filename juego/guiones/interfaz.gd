class_name Interfaz
extends CanvasLayer
## Menús, opciones, plano, fichas de los puntos de interés y ayudas en pantalla.

const CREMA := Color(0.95, 0.90, 0.80)
const OCRE := Color(0.86, 0.65, 0.34)
const FONDO := Color(0.075, 0.062, 0.05, 0.90)
const MAPA := Rect2(-25, -23, 50, 50)     # metros que cubre el plano (x sur, z oeste)

var mundo
var raiz := Control.new()
var pagina: Control
var estado := ""
var volver_a := ""
var aviso := Label.new()
var ayuda := Label.new()
var fps := Label.new()
var marca := Label.new()
var momento := Label.new()            # aviso breve al cambiar el momento del día
var _momento_queda := 0.0
var recordatorio := Label.new()       # con los letreros ocultos, lo único que queda: cómo volver a verlos
var mira := ColorRect.new()
var cercano := -1
var marcas: Array = []
var giro_menu := 0.0
var sonidos := {}
var altavoz := AudioStreamPlayer.new()
var con_mando := false             # último aparato usado: decide qué botón anuncian los avisos
var sel_calidad: OptionButton
var texto_creditos: RichTextLabel
var telon := ColorRect.new()          # tapa el cambio de época y dice adónde se va
var telon_anio := Label.new()
var telon_nombre := Label.new()
var telon_barra := ProgressBar.new()
var telon_desde := 0
var rotulo_obra := Label.new()        # qué se está mirando, en las épocas pasadas
var _icono: Texture2D
var _cuadro := 0
var _legible := ""                   # época para la que se han puesto el contorno y el fondo de los letreros

## Cuánto se sabe de cada cosa: nombre, color y qué quiere decir
const CERTEZAS := {
	"documentado": ["Documentado", Color(0.47, 0.70, 0.42), "Lo prueban el edificio, la excavación, un texto o una fotografía."],
	"probable": ["Probable", Color(0.90, 0.70, 0.30), "No está probado, pero los indicios apuntan a ello."],
	"hipotesis": ["Hipótesis", Color(0.80, 0.52, 0.72), "Es una propuesta. Pudo ser así o de otra manera."]}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = tema()
	add_child(raiz)
	altavoz.bus = "Interfaz"
	add_child(altavoz)
	for n in ["pulsar", "pasar", "abrir"]:
		if ResourceLoader.exists("res://sonido/interfaz/%s.ogg" % n): sonidos[n] = load("res://sonido/interfaz/%s.ogg" % n)
	for l in [aviso, ayuda, marca, fps, momento, recordatorio]:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.7))
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 2)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		raiz.add_child(l)
	aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	aviso.offset_top = -178
	aviso.offset_left = -500
	aviso.offset_right = 500
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_font_size_override("font_size", 26)
	ayuda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ayuda.offset_top = -52
	ayuda.offset_left = 28
	ayuda.modulate.a = 0.95
	ayuda.add_theme_font_size_override("font_size", 21)
	marca.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	marca.position = Vector2(28, 20)
	marca.add_theme_font_size_override("font_size", 18)
	momento.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	momento.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	momento.offset_top = 92
	momento.visible = false
	recordatorio.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	recordatorio.offset_left = 28
	recordatorio.modulate.a = 0.8
	recordatorio.visible = false
	fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	fps.offset_left = -190
	fps.offset_top = 20
	mira.color = Color(1, 1, 1, 0.55)
	mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mira.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	mira.size = Vector2(4, 4)
	mira.position -= Vector2(2, 2)
	raiz.add_child(mira)
	montar_telon()
	_icono = icono()
	rehacer_marcas()

func montar_telon() -> void:
	rotulo_obra.add_theme_font_size_override("font_size", 20)
	rotulo_obra.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	rotulo_obra.add_theme_constant_override("shadow_offset_y", 2)
	rotulo_obra.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.92))
	rotulo_obra.add_theme_constant_override("outline_size", 7)
	rotulo_obra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo_obra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_obra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo_obra.visible = false
	raiz.add_child(rotulo_obra)
	rotulo_obra.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	rotulo_obra.offset_left = -420
	rotulo_obra.offset_right = 420
	rotulo_obra.offset_top = -136
	rotulo_obra.offset_bottom = -52
	rotulo_obra.grow_vertical = Control.GROW_DIRECTION_BEGIN      # las notas largas crecen hacia arriba, no sobre la ayuda
	rotulo_obra.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	telon.color = Color(0.045, 0.036, 0.028)
	telon.mouse_filter = Control.MOUSE_FILTER_STOP
	telon.visible = false
	telon.z_index = 50
	raiz.add_child(telon)
	telon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	telon.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for par in [[telon_anio, 64, OCRE], [telon_nombre, 34, CREMA]]:
		par[0].add_theme_font_size_override("font_size", par[1])
		par[0].add_theme_color_override("font_color", par[2])
		par[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(par[0])
	telon_barra.show_percentage = false
	telon_barra.custom_minimum_size = Vector2(260, 3)
	telon_barra.max_value = 1.0
	telon_barra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	telon_barra.add_theme_stylebox_override("background", caja(Color(1, 0.93, 0.8, 0.12), 1, 0))
	telon_barra.add_theme_stylebox_override("fill", caja(OCRE, 1, 0))
	v.add_child(telon_barra)

func en_prueba() -> bool:
	return mundo.get_node_or_null("Prueba") != null

func bajar_telon(f: Dictionary) -> void:
	estado = "viaje_en_curso"
	mundo.jugador.controlable = false
	telon_anio.text = f.anio
	telon_nombre.text = f.nombre
	telon_barra.value = 0.0
	telon.modulate.a = 0.0
	telon.visible = true
	telon.move_to_front()
	telon_desde = Time.get_ticks_msec()
	await fundir(1.0)
	if pagina: pagina.queue_free()
	pagina = null
	get_tree().paused = false

func fundir(a: float) -> void:
	var t := create_tween()
	t.tween_property(telon, "modulate:a", a, 0.05 if en_prueba() else 0.6)
	await t.finished

func avance_telon(x: float) -> void:
	telon_barra.value = x

func subir_telon() -> void:
	# que dé tiempo a leer adónde se ha llegado
	while not en_prueba() and Time.get_ticks_msec() - telon_desde < 2600: await get_tree().process_frame
	await fundir(0.0)
	telon.visible = false
	estado = ""      # al final: lo que se abriera durante el fundido lo cerraría la llegada

func rehacer_marcas() -> void:
	for m in marcas: m.queue_free()
	marcas.clear()
	cercano = -1
	for i in mundo.puntos.size():
		var s := Sprite3D.new()
		s.texture = _icono
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.pixel_size = 0.0026
		s.shaded = false
		s.layers = 4      # fuera de las sondas de reflejo
		if mundo.epocas and mundo.epocas.actual != "hoy": s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # al aclararse con la distancia obligaba a rehacer la sombra de las llamas
		s.modulate = Color(1.0, 0.82, 0.5, 0.9) if not mundo.puntos[i].has("certeza") else color_de(mundo.puntos[i].certeza).lightened(0.25)
		var p: Array = mundo.puntos[i].marca
		s.position = Vector3(p[0], p[1], p[2])
		mundo.add_child(s)
		marcas.append(s)

## Las letras de la marca de arriba, algo mayores en el pasado, donde ademas dicen el año
func letra_marca() -> int:
	return roundi((18 if mundo.epocas.actual == "hoy" else 22) * _aumento)

func vistos_aqui() -> int:
	return mundo.puntos.filter(func(p: Dictionary) -> bool: return p.id in Ajustes.vistos).size()

func color_de(c: String) -> Color:
	return CERTEZAS[c][1] if CERTEZAS.has(c) else OCRE

## Etiqueta de color con lo que se sabe
func etiqueta(c: String, n := 16) -> Label:
	var l := rotulo(CERTEZAS[c][0] if CERTEZAS.has(c) else c, n, Color(0.08, 0.06, 0.05))
	var s := caja(color_de(c), 4, 4)
	s.content_margin_top = 1
	s.content_margin_bottom = 2
	l.add_theme_stylebox_override("normal", s)
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return l

func ir_al_inicio() -> void:
	mundo.jugador.colocar(mundo.inicio, mundo.guinada_inicio)
	jugar()

## Elegir época. Al pasar por cada una se explica; al pulsar, se viaja
func viaje() -> void:
	var v := abrir("viaje", Control.PRESET_CENTER)
	sonar("abrir")
	v.add_child(rotulo("Viajar en el tiempo", 34))
	v.add_child(rotulo("Elija una época para ver cómo pudo ser este lugar entonces.", 18, OCRE))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 40)
	v.add_child(h)
	var l := VBoxContainer.new()
	l.custom_minimum_size.x = 470
	l.add_theme_constant_override("separation", 10)
	h.add_child(l)
	# las fichas de todas las épocas, una encima de otra y solo una a la vista: el hueco es siempre el de la más larga y el menú no da saltos
	var pila := MarginContainer.new()
	pila.name = "Detalles"
	pila.custom_minimum_size = Vector2(600, 500)
	h.add_child(pila)
	var propio: Button = null
	for id: String in Epocas.POR_TIEMPO:
		if not Epocas.hay(id): continue
		var f := Epocas.ficha(id)
		var aqui: bool = id == mundo.epocas.actual
		var b := boton("%s · %s" % [f.anio, f.nombre], func() -> void:
			if aqui: jugar()
			else: mundo.epocas.viajar(id, llegar))
		var d := VBoxContainer.new()
		d.name = "Detalle_" + id
		d.add_theme_constant_override("separation", 8)
		d.modulate.a = 1.0 if aqui else 0.0
		pila.add_child(d)
		detalle(d, f, aqui)
		var ver := func() -> void:
			for n: Control in pila.get_children(): n.modulate.a = 1.0 if n == d else 0.0
		b.focus_entered.connect(ver)
		b.mouse_entered.connect(b.grab_focus)
		if aqui:
			b.add_theme_color_override("font_color", OCRE)
			propio = b
		l.add_child(b)
	l.add_child(HSeparator.new())
	for c in CERTEZAS:
		var q := HBoxContainer.new()
		q.add_theme_constant_override("separation", 12)
		var e := etiqueta(c, 15)
		e.custom_minimum_size.x = 132
		q.add_child(e)
		q.add_child(parrafo(CERTEZAS[c][2], 15, 322))
		l.add_child(q)
	v.add_child(boton("Volver", volver))
	if propio: (func() -> void: if is_instance_valid(propio): propio.grab_focus()).call_deferred()

func detalle(d: VBoxContainer, f: Dictionary, aqui: bool) -> void:
	d.add_child(rotulo(f.anio, 34, OCRE))
	d.add_child(parrafo(f.nombre, 25, 600))
	if aqui: d.add_child(rotulo("Está usted aquí", 16, OCRE))
	for c in CERTEZAS:
		if not f.has(c): continue
		d.add_child(etiqueta(c))
		var t := String(f[c])
		d.add_child(parrafo(t.left(1).to_upper() + t.substr(1), 18, 600))
	d.add_child(HSeparator.new())
	d.add_child(parrafo(f.resumen, 17, 600))

func icono() -> ImageTexture:
	var im := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length()
			var a := clampf(1.5 - absf(d - 24.0) * 0.55, 0, 1) + clampf(9.0 - d, 0, 1)
			# borde oscuro para que se lea también sobre la piedra al sol
			var b := clampf(4.0 - absf(d - 24.0) * 0.6, 0, 1) + clampf(12.5 - d, 0, 1)
			a = minf(a, 1.0)
			im.set_pixel(x, y, Color(a, a, a, maxf(a, minf(b, 1.0) * 0.7)))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func caja(c: Color, r := 6, m := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.content_margin_left = m + 6
	s.content_margin_right = m + 6
	s.content_margin_top = m * 0.6
	s.content_margin_bottom = m * 0.6
	return s

func tema() -> Theme:
	var t := Theme.new()
	t.default_font_size = 21
	for c in ["Label", "Button", "CheckButton", "OptionButton", "RichTextLabel"]:
		t.set_color("font_color", c, CREMA)
	t.set_color("default_color", "RichTextLabel", CREMA)
	for c in ["Button", "OptionButton"]:
		t.set_stylebox("normal", c, caja(Color(1, 0.93, 0.8, 0.07)))
		t.set_stylebox("hover", c, caja(Color(0.86, 0.65, 0.34, 0.32)))
		t.set_stylebox("pressed", c, caja(Color(0.86, 0.65, 0.34, 0.5)))
		var f := caja(Color(0, 0, 0, 0))
		f.border_color = OCRE
		f.set_border_width_all(2)
		t.set_stylebox("focus", c, f)
	for e in ["normal", "hover", "pressed", "hover_pressed"]: t.set_stylebox(e, "CheckButton", StyleBoxEmpty.new())
	t.set_icon("unchecked", "CheckButton", interruptor_apagado())
	# el foco se ve también en interruptores y deslizadores al moverse con teclado o mando
	var fc := caja(Color(0, 0, 0, 0), 6, 0)
	fc.border_color = OCRE
	fc.set_border_width_all(2)
	t.set_stylebox("focus", "CheckButton", fc)
	var relleno := caja(OCRE, 4, 0)
	relleno.content_margin_top = 4
	relleno.content_margin_bottom = 4
	t.set_stylebox("grabber_area_highlight", "HSlider", relleno)
	var p := caja(FONDO, 10, 30)
	p.content_margin_top = 28
	p.content_margin_bottom = 28
	p.border_color = Color(0.86, 0.65, 0.34, 0.35)
	p.set_border_width_all(1)
	t.set_stylebox("panel", "PanelContainer", p)
	return t

## El de Godot, apagado, es casi negro: sobre el fondo oscuro del menú solo se ve un punto
func interruptor_apagado() -> ImageTexture:
	var im := Image.create(38, 20, false, Image.FORMAT_RGBA8)
	for y in 20:
		for x in 38:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(Vector2(clampf(p.x, 10.0, 28.0), 10.0))
			var borde := clampf(1.5 - absf(d - 8.0), 0.0, 1.0)
			var bola := clampf(5.5 - p.distance_to(Vector2(10, 10)), 0.0, 1.0)
			im.set_pixel(x, y, Color(CREMA, maxf(borde, bola) * 0.75))
	return ImageTexture.create_from_image(im)

func sonar(n: String) -> void:
	if sonidos.has(n):
		altavoz.stream = sonidos[n]
		altavoz.play()

func rotulo(t: String, n: int, c := CREMA) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", n)
	l.add_theme_color_override("font_color", c)
	return l

func parrafo(t: String, n: int, ancho: float, c := CREMA) -> Label:
	var l := rotulo(t, n, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = ancho
	return l

func boton(t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func() -> void: sonar("pulsar"); f.call())
	b.mouse_entered.connect(sonar.bind("pasar"))
	return b

func abrir(nuevo: String, anclaje: int) -> VBoxContainer:
	if pagina: pagina.queue_free()
	estado = nuevo
	get_tree().paused = nuevo != "inicio"
	mundo.jugador.controlable = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var p := PanelContainer.new()
	raiz.add_child(p)
	pagina = p
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	p.set_anchors_and_offsets_preset(anclaje)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH if anclaje == Control.PRESET_CENTER else (Control.GROW_DIRECTION_BEGIN if anclaje == Control.PRESET_CENTER_RIGHT else Control.GROW_DIRECTION_END)
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	if anclaje == Control.PRESET_CENTER_LEFT: p.offset_left = 90
	if anclaje == Control.PRESET_CENTER_RIGHT: p.offset_right = -50
	(func() -> void:
		var b := v.find_children("*", "Button", true, false)
		if b and estado == nuevo: b[0].grab_focus()).call_deferred()
	return v

func jugar() -> void:
	if pagina: pagina.queue_free()
	pagina = null
	estado = ""
	get_tree().paused = false
	mundo.jugador.controlable = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	letreros()

## Fin de un viaje: si entretanto se ha cambiado de ventana, espera en pausa y sin coger el ratón
func llegar() -> void:
	if Ajustes.detras and not en_prueba(): pausa()
	else: jugar()

func menu_principal() -> void:
	volver_a = "inicio"
	mundo.jugador.primera = false
	mundo.jugador.zoom = 1.0
	mundo.jugador._zoom_mando = false
	var v := abrir("inicio", Control.PRESET_CENTER_LEFT)
	v.add_child(rotulo("Santa María de Melque", 44))
	v.add_child(rotulo("San Martín de Montalbán, Toledo", 21, OCRE))
	if mundo.epocas.actual != "hoy": v.add_child(rotulo("%s · %s" % [mundo.epocas.datos.anio, mundo.epocas.datos.nombre], 21))
	v.add_child(HSeparator.new())
	v.add_child(boton("Comenzar la visita", func() -> void:
		ir_al_inicio()))
	v.add_child(boton("Viajar en el tiempo", viaje))
	v.add_child(boton("Plano y puntos de interés", mapa))
	v.add_child(boton("Opciones", opciones))
	v.add_child(boton("Controles", controles))
	v.add_child(boton("Un secreto", secreto))
	v.add_child(boton("Créditos", creditos))
	v.add_child(boton("Buscar actualizaciones", actualizaciones))
	v.add_child(boton("Salir", salir))
	v.add_child(rotulo("Versión " + Actualizador.version, 16, OCRE))
	v.add_child(parrafo("Para una experiencia más inmersiva, use auriculares y procure que no haya mucha luz en la sala.", 17, 456, OCRE))

func pausa() -> void:
	volver_a = "pausa"
	var v := abrir("pausa", Control.PRESET_CENTER_LEFT)
	v.add_child(rotulo("Pausa", 38))
	v.add_child(boton("Continuar", jugar))
	v.add_child(boton("Viajar en el tiempo", viaje))
	v.add_child(boton("Plano y puntos de interés", mapa))
	v.add_child(boton("Opciones", opciones))
	v.add_child(boton("Controles", controles))
	v.add_child(boton("Un secreto", secreto))
	v.add_child(boton("Volver a la entrada", ir_al_inicio))
	v.add_child(boton("Menú principal", menu_principal))
	v.add_child(boton("Salir", salir))

func salir() -> void:
	Ajustes.guardar()
	get_tree().quit()

func volver() -> void:
	if volver_a == "inicio": menu_principal()
	elif volver_a == "pausa": pausa()
	else: jugar()

## La pista del secreto y, solo si se pide, los pasos. Los textos son de secreto_mesa.gd
func secreto() -> void:
	var textos: Dictionary = load("res://guiones/secreto_mesa.gd").get_script_constant_map()
	var v := abrir("secreto", Control.PRESET_CENTER)
	v.add_child(rotulo("Un secreto", 34))
	v.add_child(parrafo(textos.get("PISTA", ""), 21, 860))
	v.add_child(HSeparator.new())
	var pasos := VBoxContainer.new()
	pasos.name = "Pasos"
	pasos.visible = false
	pasos.add_theme_constant_override("separation", 10)
	pasos.add_child(rotulo("Cómo descubrirlo", 21, OCRE))
	var n := 0
	for t: String in textos.get("SOLUCION", []):
		n += 1
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		var cifra := rotulo("%d." % n, 21, OCRE)
		cifra.custom_minimum_size.x = 34
		cifra.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(cifra)
		h.add_child(parrafo(t, 21, 812))
		pasos.add_child(h)
	var atras := boton("Volver", volver)
	var ver := boton("Mostrar cómo descubrirlo", func() -> void: pass)
	ver.name = "Mostrar"
	ver.pressed.connect(func() -> void:
		pasos.visible = true
		_cabe_cuadros = 0      # la página ha crecido: se vuelve a mirar cuánto cabe
		atras.grab_focus()
		ver.visible = false)
	v.add_child(ver)
	v.add_child(pasos)
	v.add_child(atras)

func controles() -> void:
	var v := abrir("controles", Control.PRESET_CENTER)
	v.add_child(rotulo("Controles", 34))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 50)
	g.add_theme_constant_override("v_separation", 8)
	for f in [["", "Teclado y ratón", "Mando"], ["Caminar", "W A S D o flechas", "Palanca izquierda"], ["Correr", "Mayúsculas", "Gatillo izquierdo"], ["Mirar", "Ratón", "Palanca derecha"],
		["Primera o tercera persona", "V", "Y"], ["Zoom o distancia de cámara", "Rueda del ratón", "Gatillo derecho"], ["Leer un punto de interés", "E", "A"], [mundo.protagonista.nombre_luz().capitalize(), "L", "X"], ["Momento del día", "H", "Cruceta derecha"], ["Plano", "M", "Selección"], ["Viajar en el tiempo", "T", "Cruceta arriba"], ["Ocultar o mostrar los letreros", "O", "Cruceta abajo"], ["Pausa", "Esc", "Inicio"], ["Volver, en los menús", "Esc", "B"]]:
		g.add_child(rotulo(f[0], 20, OCRE))
		g.add_child(rotulo(f[1], 20))
		g.add_child(rotulo(f[2], 20))
	v.add_child(g)
	v.add_child(boton("Volver", volver))

func creditos() -> void:
	var v := abrir("creditos", Control.PRESET_CENTER)
	v.add_child(rotulo("Créditos y licencias", 34))
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.custom_minimum_size = Vector2(1050, 560)
	r.text = FileAccess.get_file_as_string("res://datos/creditos.txt")
	v.add_child(r)
	texto_creditos = r
	v.add_child(boton("Volver", volver))

## Busca una versión nueva y la pone; el trabajo lo hace actualizador/actualizador.gd
func actualizaciones() -> void:
	var v := abrir("actualizaciones", Control.PRESET_CENTER)
	v.add_child(rotulo("Actualizaciones", 34))
	var p = load("res://actualizador/panel.gd").new()
	p.hacer_boton = boton
	p.volver = volver
	p.color_detalle = OCRE
	p.barra(caja(Color(1, 0.93, 0.8, 0.12), 3, 0), caja(OCRE, 3, 0))
	if not Actualizador.antes_de_reiniciar.is_connected(Ajustes.guardar): Actualizador.antes_de_reiniciar.connect(Ajustes.guardar)
	v.add_child(p)

func opciones() -> void:
	var v := abrir("opciones", Control.PRESET_CENTER)
	v.add_child(rotulo("Opciones", 34))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 60)
	v.add_child(h)
	var a := GridContainer.new()
	var b := GridContainer.new()
	for g in [a, b]:
		g.columns = 2
		g.add_theme_constant_override("h_separation", 24)
		g.add_theme_constant_override("v_separation", 9)
		h.add_child(g)
	lista(a, "Calidad gráfica", "calidad", Ajustes.NOMBRES_CALIDADES, true, Ajustes.ORDEN_CALIDADES)
	resoluciones(a)
	lista(a, "Suavizado de bordes", "suavizado", ["MSAA 4×", "FSR 2 temporal", "FXAA"], true, [2, 0, 1])
	lista(a, "Sombras", "sombras", ["Bajas", "Medias", "Altas", "Muy altas", "Ultra"], true)
	lista(a, "Oclusión ambiental", "oclusion", ["No", "Sí", "Con luz indirecta", "Ultra"], true)
	lista(a, "Vegetación", "vegetacion", ["Baja", "Media", "Alta", "Ultra"], true)
	lista(a, "Detalle de las piezas", "detalle", ["Normal", "Alto", "Ultra"], true)
	casilla(a, "Reflejos en el suelo", "reflejos", true)
	casilla(a, "Haces de luz", "niebla", true)
	casilla(a, "Pantalla completa", "pantalla_completa")
	casilla(a, "Sincronización vertical", "vsync")
	lista(a, "Límite de fotogramas", "limite_fps", Ajustes.LIMITES.map(func(x: int) -> String: return "%d por segundo" % x if x else "Sin límite"), false, range(1, Ajustes.LIMITES.size()) + [0])
	casilla(a, "Mostrar fotogramas por segundo", "mostrar_fps")
	lista(b, "Momento del día", "hora", ["Tarde", "Mañana", "Noche"], false, mundo.ORDEN_HORAS)
	valor(b, "Campo de visión", "campo", 50, 95, 1)
	valor(b, "Sensibilidad del ratón", "sensibilidad", 0.2, 3.0, 0.05)
	casilla(b, "Invertir el eje vertical", "invertir_y")
	casilla(b, "Letreros durante la visita", "letreros")
	casilla(b, "Rótulos en las épocas pasadas", "rotulos")
	valor(b, "Volumen general", "vol_general", 0, 1, 0.01)
	valor(b, "Sonidos del entorno", "vol_ambiente", 0, 1, 0.01)
	valor(b, "Pasos", "vol_pasos", 0, 1, 0.01)
	valor(b, "Sonidos de menú", "vol_interfaz", 0, 1, 0.01)
	v.add_child(boton("Volver", volver))

func poner(k: String, x, grafico: bool) -> void:
	if grafico and k != "calidad":
		Ajustes.v.calidad = 4
		if is_instance_valid(sel_calidad): sel_calidad.select(sel_calidad.get_item_index(4))
	Ajustes.poner(k, x)
	if k == "calidad": opciones.call_deferred()

## ops: los nombres por el número que se guarda. orden: en qué orden se enseñan, si no es ese; siempre de menos a más
func lista(g: Control, t: String, k: String, ops: Array, grafico := false, orden: Array = range(ops.size())) -> void:
	g.add_child(rotulo(t, 20))
	var o := OptionButton.new()
	o.custom_minimum_size.x = 230
	o.name = "Lista_" + k
	for i: int in orden: o.add_item(ops[i], i)
	o.select(o.get_item_index(Ajustes.v[k]))
	if k == "calidad": sel_calidad = o
	o.item_selected.connect(func(i: int) -> void: poner(k, o.get_item_id(i), grafico))
	g.add_child(o)

func resoluciones(g: Control) -> void:
	g.add_child(rotulo("Resolución", 20))
	var o := OptionButton.new()
	o.name = "Resolucion"
	o.custom_minimum_size.x = 230
	o.allow_reselect = true      # volver a elegir la misma devuelve la ventana a su tamaño
	var l: Array[Vector2i] = Ajustes.resoluciones()
	l.reverse()      # de menor a mayor, como todas; la última es la de la pantalla
	for r in l: o.add_item("%d × %d%s" % [r.x, r.y, " (su pantalla)" if r == l[-1] else ""])
	o.select(l.find(Ajustes.resolucion()))
	o.item_selected.connect(func(i: int) -> void:
		Ajustes.ventana_puesta = null
		poner("escala", Ajustes.escala_de(l[i]), l[i] != Ajustes.resolucion()))
	g.add_child(o)

func casilla(g: Control, t: String, k: String, grafico := false) -> void:
	g.add_child(rotulo(t, 20))
	var c := CheckButton.new()
	c.button_pressed = Ajustes.v[k]
	c.toggled.connect(func(x: bool) -> void: poner(k, x, grafico))
	g.add_child(c)

func valor(g: Control, t: String, k: String, a: float, b: float, paso: float, grafico := false) -> void:
	g.add_child(rotulo(t, 20))
	var c := HBoxContainer.new()
	var s := HSlider.new()
	var l := rotulo("", 18, OCRE)
	var ver := func(x: float) -> void: l.text = ("%d %%" % roundi(x * 100)) if b <= 1.0 else (("%.2f" % x).replace(".", ",") if paso < 1 else "%d°" % roundi(x))
	s.min_value = a
	s.max_value = b
	s.step = paso
	s.value = Ajustes.v[k]
	s.custom_minimum_size = Vector2(190, 28)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.custom_minimum_size.x = 64
	ver.call(s.value)
	s.value_changed.connect(func(x: float) -> void:
		ver.call(x)
		poner(k, x, grafico))
	c.add_child(s)
	c.add_child(l)
	g.add_child(c)

func mapa() -> void:
	var v := abrir("mapa", Control.PRESET_CENTER)
	sonar("abrir")
	v.add_child(rotulo("Plano de la iglesia y su entorno" + ("" if mundo.epocas.actual == "hoy" else " · " + String(mundo.epocas.datos.anio).to_lower()), 32))
	v.add_child(rotulo("Elija un punto para ir hasta él. Vistos: %d de %d" % [vistos_aqui(), mundo.puntos.size()], 18, OCRE))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	v.add_child(h)
	var lado := 700.0
	var m := TextureRect.new()
	var r_plano: String = Epocas.RAIZ + mundo.epocas.actual + "/plano.png"
	m.texture = load(r_plano if ResourceLoader.exists(r_plano) else "res://texturas/plano.png")
	m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	m.custom_minimum_size = Vector2(lado, lado)
	h.add_child(m)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(430, lado)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	h.add_child(sc)
	var l := VBoxContainer.new()
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(l)
	for i in mundo.puntos.size():
		var p: Dictionary = mundo.puntos[i]
		var ir := func() -> void:
			mundo.ir_a(i)
			volver_a = ""
			jugar()
		var visto: bool = p.id in Ajustes.vistos
		l.add_child(boton("%d. %s%s" % [i + 1, p.titulo, "  ✓" if visto else ""], ir))
		var u := en_mapa(p.marca[0], p.marca[2]) * lado
		var fuera := not Rect2(0, 0, lado, lado).has_point(u)
		u = u.clamp(Vector2(16, 16), Vector2(lado - 16, lado - 16))
		if true:
			var b := Button.new()
			b.text = str(i + 1)
			b.tooltip_text = p.titulo + (" (fuera del plano, a unos %d m de la iglesia)" % roundi(Vector2(p.pos[0], p.pos[2]).length()) if fuera else "")
			b.add_theme_font_size_override("font_size", 14 if pequena() < 1.05 else 17)
			for e in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(e, caja(OCRE if visto else (Color(0.45, 0.16, 0.08) if not p.has("certeza") else color_de(p.certeza).darkened(0.55)), 13, 0 if pequena() < 1.05 else -4))
			if visto:      # crema sobre ocre no se lee
				for e in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(e, Color(0.10, 0.07, 0.04))
			b.custom_minimum_size = Vector2(27, 26)
			b.position = u - Vector2(13, 13)
			b.pressed.connect(ir)
			m.add_child(b)
	var yo := Polygon2D.new()
	yo.polygon = PackedVector2Array([Vector2(0, -14), Vector2(9, 10), Vector2(0, 5), Vector2(-9, 10)])
	yo.color = Color(0.1, 0.45, 0.95)
	yo.position = (en_mapa(mundo.jugador.global_position.x, mundo.jugador.global_position.z) * lado).clamp(Vector2(8, 8), Vector2(lado - 8, lado - 8))
	yo.rotation = -mundo.jugador.guinada
	m.add_child(yo)
	v.add_child(boton("Volver", volver))

func en_mapa(x: float, z: float) -> Vector2:
	if mundo.epocas.datos.has("mapa"):
		var q: Array = mundo.epocas.datos.mapa
		return Vector2(x - q[0], z - q[1]) / float(q[2])
	return (Vector2(x, z) - MAPA.position) / MAPA.size

func ficha(i: int) -> void:
	var p: Dictionary = mundo.puntos[i]
	volver_a = ""
	var v := abrir("ficha", Control.PRESET_CENTER_RIGHT)
	sonar("abrir")
	if not p.id in Ajustes.vistos:
		Ajustes.vistos.append(p.id)
		Ajustes.guardar()
	var an := 560.0 if pequena() < 1.05 else 700.0
	if p.get("imagen") is Dictionary:
		an = minf(an, 600.0)      # en ventanas pequeñas, sitio para la foto
		v = con_foto(v, p.imagen, an)
	v.add_child(parrafo(p.titulo, 32, an))
	if p.has("certeza"): v.add_child(etiqueta(p.certeza))
	v.add_child(parrafo(p.texto, 21, an))
	if p.desacuerdo != "":
		v.add_child(HSeparator.new())
		v.add_child(rotulo("Lo que se discute o no se sabe", 19, OCRE))
		v.add_child(parrafo(p.desacuerdo, 18, an))
	v.add_child(HSeparator.new())
	v.add_child(parrafo("Fuentes: " + p.fuentes, roundi(14 * minf(pequena(), 1.2)), an, Color(0.95, 0.9, 0.8, 0.8)))
	v.add_child(boton("Seguir la visita", jugar))

## La foto antigua con su pie, a la izquierda del texto y tan grande como quepa. Devuelve dónde sigue la ficha
func con_foto(v: VBoxContainer, d: Dictionary, an: float) -> VBoxContainer:
	var r := String(d.get("archivo", ""))
	var t: Texture2D = load(r) if ResourceLoader.exists(r) else null
	if t == null:
		push_warning("ficha: falta la foto " + r)
		return v
	var w := Vector2(get_window().size)
	var hueco := w / maxf(minf(w.x / 1920.0, w.y / 1080.0), 0.1) / pequena()      # lo que mide la pantalla con las letras ya agrandadas
	var pie := String(d.get("pie", ""))
	var tope := Vector2(clampf(hueco.x - an - 220.0, 320.0, 860.0), clampf(hueco.y - (230.0 if pie != "" else 110.0), 300.0, 800.0))
	var tam := t.get_size() * minf(tope.x / t.get_width(), tope.y / t.get_height())
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 34)
	v.add_child(h)
	var a := VBoxContainer.new()
	a.alignment = BoxContainer.ALIGNMENT_CENTER
	a.add_theme_constant_override("separation", 10)
	h.add_child(a)
	var f := TextureRect.new()
	f.name = "Foto"
	f.texture = t
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	f.custom_minimum_size = tam.floor()
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	a.add_child(f)
	if pie != "": a.add_child(parrafo(pie, 17, maxf(tam.x, 320.0), Color(0.95, 0.9, 0.8, 0.9)))
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 10)
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(b)
	return b

## Aviso breve arriba: el momento del día que se acaba de elegir
func anunciar(t: String) -> void:
	momento.text = "Momento del día   ·   " + t
	_momento_queda = 2.5
	sonar("pasar")

## Al cambiar de ventana el juego se queda en pausa y suelta el ratón
func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and estado == "" and mundo.get_node_or_null("Prueba") == null: pausa()

func _input(e: InputEvent) -> void:
	# el mando llega también con la ventana detrás: jugando con él a otra cosa, este salía de la pausa y se quedaba con el ratón
	if Ajustes.detras and not en_prueba() and (e is InputEventJoypadButton or e is InputEventJoypadMotion):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4): con_mando = true
	elif e is InputEventKey or e is InputEventMouse: con_mando = false
	if estado == "viaje_en_curso": get_viewport().set_input_as_handled()      # que no llegue a los botones del menú que hay bajo el telón

func _unhandled_input(e: InputEvent) -> void:
	if estado == "viaje_en_curso": return
	if e.is_action_pressed("pausa"):
		if estado == "": pausa()
		elif estado == "pausa" or estado == "ficha": jugar()
		elif estado != "inicio": volver()
	elif e.is_action_pressed("ui_cancel") and estado != "":
		if estado == "pausa" or estado == "ficha": jugar()
		elif estado != "inicio": volver()
	elif e.is_action_pressed("mapa"):
		if estado == "":
			volver_a = ""
			mapa()
		elif estado == "mapa": volver()
	elif e.is_action_pressed("viajar") and estado in ["", "viaje"]:
		if estado == "":
			volver_a = ""
			viaje()
		elif not e is InputEventJoypadButton: volver()      # con mando es también «subir» por la lista; se vuelve con B
	elif e.is_action_pressed("letreros") and estado == "": Ajustes.poner("letreros", not Ajustes.v.letreros)
	elif e.is_action_pressed("usar"):
		if estado == "" and cercano >= 0: ficha(cercano)
		elif estado == "ficha": jugar()
	else: return
	get_viewport().set_input_as_handled()

var _aumento := 1.0                  # de las letras sobre la imagen; más de 1 en ventanas pequeñas

var _cabe := 1.0                     # cuánto se agranda la página abierta
var _cabe_de := []                   # página y ventana para las que se calculó
var _cabe_cuadros := 0
var _alto_aviso := -202.0            # en las épocas pasadas, por encima del rótulo de lo que se mira

## Lo que hay que agrandar las letras para que en una ventana pequeña se lean como a 1080 líneas; 1 de ahí en adelante
func pequena() -> float:
	var w := Vector2(get_window().size)
	return clampf(1.0 / maxf(minf(w.x / 1920.0, w.y / 1080.0), 0.1), 1.0, 1.4)

## Menús, plano y fichas crecen en las ventanas pequeñas hasta donde quepan; de 1080 líneas en adelante se quedan como estaban
func agrandar() -> void:
	var w := get_window()
	var s := Vector2(w.size)
	var e := minf(s.x / 1920.0, s.y / 1080.0)
	if e < 0.1: return
	if is_instance_valid(pagina) and not pagina.is_queued_for_deletion():
		if _cabe_de != [pagina, s]:
			_cabe_de = [pagina, s]
			_cabe_cuadros = 0
			# las rayas que separan los párrafos, de un punto, se perdían al encogerse según dónde cayeran
			ThemeDB.get_default_theme().get_stylebox("separator", "HSeparator").thickness = 1 if pequena() < 1.05 else 2
		var m := pagina.get_combined_minimum_size()
		var f := clampf(minf((s.x / e - 110.0) / m.x, (s.y / e - 24.0) / m.y), 1.0, pequena())
		# los párrafos tardan algún cuadro en saber su alto; después ya solo encoge, para que no baile al pasar de una época a otra
		_cabe = f if _cabe_cuadros < 6 else minf(_cabe, f)
		_cabe_cuadros += 1
	elif not telon.visible: _cabe = 1.0
	if absf(w.content_scale_factor - _cabe) > 0.002: w.content_scale_factor = _cabe

## En tercera persona, hoy, el aviso va a la derecha y no sobre las piernas de quien visita
func a_un_lado() -> bool:
	return mundo.epocas.actual == "hoy" and not mundo.jugador.primera

## Todo se dibuja como a 1080 líneas y se encoge con la ventana: a 720 la ayuda quedaba en 14 puntos. Los letreros del juego se encogen menos
func letreros() -> void:
	agrandar()
	var k := pequena() / get_window().content_scale_factor
	if absf(k - _aumento) > 0.01:
		_aumento = k
		for par in [[aviso, 26], [ayuda, 21], [fps, 21], [rotulo_obra, 20], [momento, 26], [recordatorio, 17]]: par[0].add_theme_font_size_override("font_size", roundi(par[1] * k))
	# hoy no hay rótulo de obra debajo: el aviso baja a su sitio, justo encima de la ayuda, y tapa menos al personaje
	# si la ayuda ocupa varios renglones, lo de en medio sube con ella
	var sube := 0.0 if a_un_lado() else ayuda.text.count("\n") * (ayuda.get_line_height() + 3.0)
	var alto := _alto_aviso - 40.0 * (k - 1.0)
	if a_un_lado(): alto = -20.0 - 36.0 * k
	elif mundo.epocas.actual == "hoy": alto = -72.0 - 36.0 * k - sube
	aviso.offset_top = alto
	aviso.offset_bottom = alto + 4.0
	ayuda.offset_top = -52.0 - ayuda.text.count("\n") * (ayuda.get_line_height() + 3.0)
	ayuda.offset_bottom = ayuda.offset_top + 4.0
	rotulo_obra.offset_bottom = -68.0 - sube
	rotulo_obra.offset_top = -72.0 - sube
	recordatorio.offset_top = -24.0 - 22.0 * k
	recordatorio.offset_bottom = recordatorio.offset_top + 4.0

## La ayuda en un solo renglón llegaba a los pies de quien visita: en varios, se queda a la izquierda
func en_filas(t: String) -> String:
	var p := t.split("   ·   ")
	var n := 2 if con_mando else 3
	if not a_un_lado():
		var ancho := ayuda.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, ayuda.get_theme_font_size("font_size")).x
		if ancho < raiz.size.x - 70.0: return t
		n = ceili(p.size() / 2.0)
	var l := PackedStringArray()
	for i in range(0, p.size(), n): l.append("   ·   ".join(p.slice(i, i + n)))
	return "\n".join(l)

## Desde un punto no se ofrece lo que queda al otro lado de un muro
func a_la_vista(p: Array) -> bool:
	var a: Vector3 = mundo.jugador.global_position + Vector3.UP * 1.5
	var b := Vector3(p[0], p[1] + 1.5, p[2])
	if a.distance_to(b) < 0.4: return true
	return mundo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()

func _process(dt: float) -> void:
	var j: Jugador = mundo.jugador
	var en_juego := estado == ""
	var ver: bool = en_juego and Ajustes.v.letreros      # ocultos, la tecla de leer sigue valiendo
	mira.visible = ver and j.primera
	ayuda.visible = ver
	marca.visible = ver
	aviso.modulate.a = 1.0 if ver else 0.0      # así tampoco sale el que ponga el secreto de la mesa
	recordatorio.visible = en_juego and not ver
	recordatorio.text = ("Cruceta abajo" if con_mando else "O") + "   ·   mostrar los letreros"
	if en_juego: _momento_queda = maxf(_momento_queda - dt, 0.0)
	momento.visible = ver and _momento_queda > 0.0
	momento.modulate.a = clampf(_momento_queda / 0.5, 0.0, 1.0)
	if momento.visible: cenir(momento, 1000.0)
	fps.visible = Ajustes.v.mostrar_fps
	fps.text = "%d fps" % Engine.get_frames_per_second()
	marca.text = ("" if mundo.epocas.actual == "hoy" else String(mundo.epocas.datos.anio) + "   ·   ") + "Puntos vistos: %d de %d" % [vistos_aqui(), mundo.puntos.size()]
	if marca.get_theme_font_size("font_size") != letra_marca(): marca.add_theme_font_size_override("font_size", letra_marca())
	var t: String = ("Y vista   ·   Gatillo derecho %s   ·   X linterna   ·   Cruceta derecha momento del día   ·   Selección plano   ·   Cruceta arriba épocas   ·   Cruceta abajo ocultar letreros   ·   Inicio menú" if con_mando else "V vista   ·   Rueda %s   ·   L linterna   ·   H momento del día   ·   M plano   ·   T épocas   ·   O ocultar letreros   ·   Esc menú") % [("zoom (%.1f×)" % j.zoom).replace(".", ",") if j.primera else "distancia"]
	if mundo.epocas.actual != "hoy": t = t.replace("linterna", mundo.protagonista.nombre_luz())
	ayuda.text = en_filas(t)      # de una vez: escribirla dos veces por cuadro obligaba a componer sus letras otra vez
	if estado == "creditos" and is_instance_valid(texto_creditos): texto_creditos.get_v_scroll_bar().value += Input.get_axis("ui_up", "ui_down") * 900.0 * dt
	cercano = -1
	var mejor := 3.4
	for i in mundo.puntos.size():
		var p: Array = mundo.puntos[i].pos
		var d := Vector2(p[0] - j.global_position.x, p[2] - j.global_position.z).length()
		var c: float = marcas[i].global_position.distance_to(j.camara.global_position)
		marcas[i].visible = ver and c > 0.8 and c < 28.0 and j.zoom < 1.5
		marcas[i].modulate.a = clampf((28.0 - c) / 8.0, 0, 1) * (0.4 if mundo.puntos[i].id in Ajustes.vistos else 0.95)
		if d < mejor and a_la_vista(p):
			mejor = d
			cercano = i
	aviso.visible = en_juego and cercano >= 0
	_alto_aviso = minf(-202.0, rotulo_obra.offset_bottom - 50.0 - rotulo_obra.size.y if rotulo_obra.visible else 0.0)      # deja sitio al rótulo, tenga las líneas que tenga
	if cercano >= 0: aviso.text = ("A   ·   " if con_mando else "E   ·   ") + mundo.puntos[cercano].titulo
	if aviso.visible: cenir(aviso, 1000.0)
	if _legible != mundo.epocas.actual: legibles()
	_cuadro += 1
	if _cuadro % 6 == 0 or not ver: rotular(ver)
	letreros()
	if estado == "inicio" and not Ajustes.v.is_empty() and mundo.get_node_or_null("Prueba") == null:
		# Paseo lento de cámara detrás del menú
		giro_menu += dt * 0.035
		var a := 0.62 + sin(giro_menu) * 0.35
		var hoy: bool = mundo.epocas.actual == "hoy"
		j.camara.global_position = Vector3(sin(a) * 25.0, 3.6, cos(a) * 25.0) if hoy else Vector3(sin(a) * 31.0, 9.5, cos(a) * 31.0)
		j.camara.look_at(Vector3(-3.0, 4.6, 0))

## Nombre y certeza de lo que se tiene delante; solo en las épocas pasadas
func rotular(en_juego: bool) -> void:
	var m: Dictionary = mundo.epocas.mirado() if en_juego and Ajustes.v.rotulos and mundo.epocas.actual != "hoy" and not mundo.epocas.ocupada else {}
	rotulo_obra.visible = not m.is_empty()
	if m.is_empty(): return
	rotulo_obra.text = m.nombre + ("   ·   " + CERTEZAS[m.certeza][0] if CERTEZAS.has(m.certeza) else "") + ("\n" + String(m.nota) if String(m.get("nota", "")) != "" else "")
	rotulo_obra.add_theme_color_override("font_color", color_de(m.certeza).lightened(0.72))
	cenir(rotulo_obra, 840.0)

## Todos los letreros sobre la imagen, igual en todas las épocas y hoy: contorno oscuro y un fondo suave detrás. La tierra y la piedra son claras y la letra crema se perdía
func legibles() -> void:
	_legible = mundo.epocas.actual
	for l: Label in [aviso, ayuda, marca, fps, rotulo_obra, momento, recordatorio]:
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.95))
		l.add_theme_constant_override("outline_size", 8 if l != recordatorio else 5)
		if l == fps or l == recordatorio: continue
		var f := caja(Color(FONDO, 0.55), 6, 0)
		f.content_margin_left = 0      # el margen va hacia fuera: la letra no se mueve de su sitio
		f.content_margin_right = 0
		f.expand_margin_left = 12
		f.expand_margin_right = 12
		f.expand_margin_top = 3
		f.expand_margin_bottom = 5
		l.add_theme_stylebox_override("normal", f)
	ayuda.offset_bottom = ayuda.offset_top + 4.0

## El letrero centrado, tan ancho como su texto: así el fondo no cruza la pantalla
func cenir(l: Label, tope: float) -> void:
	var w := minf(l.get_theme_font("font").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x + 8.0, tope)
	var x := raiz.size.x * 0.5 - 34.0 - w if l == aviso and a_un_lado() else -w * 0.5
	l.offset_left = x
	l.offset_right = x + w
