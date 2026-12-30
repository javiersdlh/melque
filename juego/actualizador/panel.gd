extends VBoxContainer
## Página «Actualizaciones» del menú. Hereda el tema del menú en que se ponga; los botones los hace quien la abre, con su estilo y sus
## sonidos. Al quitarla mientras trabaja, la descarga se para y lo bajado se guarda.

var hacer_boton := func(t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.pressed.connect(f)
	return b
var volver := Callable()
var ancho := 640.0
var texto_volver := "Volver"
var color_detalle := Color(1, 1, 1, 0.75)

var _texto := Label.new()
var _detalle := Label.new()
var _barra := ProgressBar.new()
var _botones := {}
var _visibles := []
var _antes := -1
var _listo_desde := 0
var _ritmo := 0.0
var _t := 0
var _b := 0

func _ready() -> void:
	add_theme_constant_override("separation", 12)
	for l: Label in [_texto, _detalle]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = ancho
		add_child(l)
	_texto.custom_minimum_size.y = 92
	_texto.max_lines_visible = 14      # unas novedades muy largas sacarían los botones de la pantalla
	_texto.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_detalle.custom_minimum_size.y = 28
	_detalle.add_theme_font_size_override("font_size", 18)
	_detalle.add_theme_color_override("font_color", color_detalle)
	_barra.show_percentage = false
	_barra.custom_minimum_size = Vector2(ancho, 10)
	_barra.max_value = 1.0
	add_child(_barra)
	move_child(_barra, 1)
	for b in [["bajar", "Descargar ahora", Actualizador.bajar], ["otra", "Buscar otra vez", Actualizador.buscar], ["cancelar", "Cancelar", Actualizador.cancelar], ["volver", texto_volver, volver]]:
		_botones[b[0]] = hacer_boton.call(b[1], b[2])
		add_child(_botones[b[0]])
	Actualizador.buscar()
	_process(0.0)

func barra(fondo: StyleBox, lleno: StyleBox) -> void:
	_barra.add_theme_stylebox_override("background", fondo)
	_barra.add_theme_stylebox_override("fill", lleno)

func _exit_tree() -> void:
	if Actualizador.ocupado(): Actualizador.cancelar()

func _process(_dt: float) -> void:
	var a := Actualizador
	var e: int = a.estado
	var tarea := e in [a.PREPARANDO, a.BAJANDO, a.COMPROBANDO]
	if e != _antes:
		_antes = e
		_t = 0
		_ritmo = 0.0
		if e == a.LISTO: _listo_desde = Time.get_ticks_msec()
	var texto := ""
	var ver := ["volver"]
	match e:
		a.BUSCANDO:
			texto = "Buscando si hay una versión nueva…"
			ver = ["cancelar"]
		a.AL_DIA:
			texto = "Ya tiene la última versión."
		a.HAY:
			texto = "Hay una versión nueva: la %s.\n%s" % [a.nueva, a.novedades]
			ver = ["bajar", "volver"]
		a.PREPARANDO:
			texto = "Hay una versión nueva: la %s.\nPreparando la descarga…" % a.nueva
			ver = ["cancelar"]
		a.BAJANDO:
			texto = "Descargando la versión %s.\n%s" % [a.nueva, a.novedades]
			ver = ["cancelar"]
		a.COMPROBANDO:
			texto = "Comprobando que todo ha llegado bien…"
			ver = ["cancelar"]
		a.LISTO:
			texto = "Todo listo. El juego se va a cerrar y a abrir solo, ya con la versión %s." % a.nueva
			ver = []
			if Time.get_ticks_msec() - _listo_desde > 2500: a.reiniciar()
		a.CANCELADO:
			texto = "Descarga cancelada. Lo que ya se ha bajado se guarda: la próxima vez seguirá por donde iba." if a.nueva != "" else "Búsqueda cancelada."
			ver = ["otra", "volver"]
		a.ERROR:
			texto = a.mensaje
			ver = ["volver"] if a.error in ["sin_configurar", "editor"] else ["otra", "volver"]
	if a.instalando: texto = _al_instalar(e, texto)
	_texto.text = texto.strip_edges()
	_barra.modulate.a = 1.0 if tarea or e == a.LISTO else 0.0
	_barra.value = 1.0 if e == a.LISTO else (float(a.hecho) / a.total if a.total > 0 else 0.0)
	_detalle.text = "Versión instalada: " + a.version
	if a.instalando:
		_detalle.text = _tamanos() if e == a.HAY else ""
		_botones.bajar.text = "Seguir descargando" if a.ya_estaba > 0 else "Descargar ahora"
		_botones.otra.text = "Seguir descargando" if e == a.CANCELADO else "Probar otra vez"
		_botones.cancelar.text = "Parar la descarga" if e == a.BAJANDO else "Cancelar"
	elif e == a.HAY: _detalle.text += "   ·   Descarga: " + a.tamano(a.por_bajar)
	if e == a.BAJANDO: _detalle.text = "Se ha cortado la conexión. Se vuelve a intentar solo: no tiene que hacer nada." if a.cortada else _marcha()
	if ver != _visibles:
		_visibles = ver
		for k in _botones: _botones[k].visible = k in ver
		if ver: _botones[ver[0]].grab_focus.call_deferred()

## Lo mismo, dicho para quien aún no tiene el juego entero
func _al_instalar(e: int, t: String) -> String:
	var a := Actualizador
	match e:
		a.BUSCANDO: return "Mirando lo que hay que descargar…"
		a.PREPARANDO: return "Preparando la descarga…"
		a.HAY:
			if a.ya_estaba > 0: return "La descarga del juego quedó a medias. Puede seguir por donde iba."
			if a.primera_vez: return "Bienvenido. Para poder jugar falta descargar el resto del juego. Solo hay que hacerlo una vez.\nPuede parar cuando quiera y seguir otro día."
			return "Al juego le faltan archivos o están dañados. Se pueden volver a descargar solo esos."
		a.BAJANDO: return "Descargando el juego. Puede usar el ordenador para otras cosas mientras tanto.\nSi cierra esta ventana, lo descargado se guarda."
		a.LISTO: return "Todo listo. El juego se va a abrir solo dentro de un momento."
		a.CANCELADO: return "Descarga parada. Lo que ya se ha bajado se guarda: puede seguir ahora o la próxima vez que abra el juego."
	return t

func _tamanos() -> String:
	var a := Actualizador
	var s: String = "Quedan %s por descargar" % a.tamano(a.por_bajar)
	if a.ya_estaba > 0: s += "   ·   Ya hay descargados %s" % a.tamano(a.ya_estaba)
	s += "\nEspacio libre necesario en el disco: %s" % a.tamano(a.ocupara)
	if a.libre >= 0: s += "   ·   Hay %s" % a.tamano(a.libre)
	return s

func _marcha() -> String:
	var a := Actualizador
	var t := Time.get_ticks_msec()
	if _t == 0:
		_t = t
		_b = a.hecho
	elif t - _t >= 1000:
		var r := maxf(0.0, (a.hecho - _b) * 1000.0 / (t - _t))
		_ritmo = r if _ritmo == 0.0 else lerpf(_ritmo, r, 0.3)
		_t = t
		_b = a.hecho
	var s := "%s de %s" % [a.tamano(a.hecho), a.tamano(a.total)]
	if _ritmo < 1000.0: return s
	var q: float = (a.total - a.hecho) / _ritmo
	return s + "   ·   %s por segundo   ·   " % a.tamano(_ritmo) + ("queda menos de un minuto" if q < 60 else ("quedan unos %d minutos" % ceili(q / 60) if q < 5400 else "quedan unas %d horas" % roundi(q / 3600)))
