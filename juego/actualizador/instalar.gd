extends Control
## Pantalla que sale en lugar del juego mientras le falten partes: la pone actualizador.gd. No usa nada del juego salvo su nombre.

const CREMA := Color(0.95, 0.90, 0.80)
const OCRE := Color(0.86, 0.65, 0.34)

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = _tema()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_ventana()
	var fondo := ColorRect.new()
	fondo.color = Color(0.075, 0.062, 0.05)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	add_child(centro)
	centro.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	centro.add_child(v)
	var t := Label.new()
	t.text = ProjectSettings.get_setting("application/config/name", "")
	t.add_theme_font_size_override("font_size", 38)
	v.add_child(t)
	v.add_child(HSeparator.new())
	var p = load("res://actualizador/panel.gd").new()
	p.ancho = 780.0
	p.color_detalle = OCRE
	p.texto_volver = "Salir"
	p.volver = func() -> void: get_tree().quit()
	p.barra(_caja(Color(1, 0.93, 0.8, 0.12), 3, 0), _caja(OCRE, 3, 0))
	v.add_child(p)

## Una descarga larga no debe ocupar la pantalla entera: ventana normal, centrada
func _ventana() -> void:
	if DisplayServer.get_name() == "headless": return
	var w := get_window()
	w.mode = Window.MODE_WINDOWED
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_size = Vector2i(960, 540)
	var sitio := DisplayServer.screen_get_usable_rect(w.current_screen)
	w.size = Vector2i(Vector2(960, 540) * maxf(1.0, sitio.size.y / 1080.0))
	if ProjectSettings.get_setting("display/window/size/initial_position_type", 1) != 0: w.move_to_center()

func _caja(c: Color, r := 6, m := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.content_margin_left = m + 6
	s.content_margin_right = m + 6
	s.content_margin_top = m * 0.6
	s.content_margin_bottom = m * 0.6
	return s

func _tema() -> Theme:
	var t := Theme.new()
	t.default_font_size = 21
	for c in ["Label", "Button"]: t.set_color("font_color", c, CREMA)
	t.set_stylebox("normal", "Button", _caja(Color(1, 0.93, 0.8, 0.07)))
	t.set_stylebox("hover", "Button", _caja(Color(0.86, 0.65, 0.34, 0.32)))
	t.set_stylebox("pressed", "Button", _caja(Color(0.86, 0.65, 0.34, 0.5)))
	var f := _caja(Color(0, 0, 0, 0))
	f.border_color = OCRE
	f.set_border_width_all(2)
	t.set_stylebox("focus", "Button", f)
	return t
