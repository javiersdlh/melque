extends Node
## Preferencias del usuario: se guardan en user://ajustes.cfg

signal cambiado
const RUTA := "user://ajustes.cfg"
const DEFECTO := {
	"calidad": 3, "escala": 1.0, "sombras": 3, "oclusion": 2, "reflejos": true, "niebla": true, "suavizado": 1,
	"vegetacion": 3, "detalle": 1, "pantalla_completa": true, "vsync": true, "mostrar_fps": false, "limite_fps": 2, "hora": 0, "campo": 70.0,
	"sensibilidad": 1.0, "invertir_y": false, "vol_general": 1.0, "vol_ambiente": 1.0, "vol_pasos": 0.25, "vol_interfaz": 1.0,
	"epoca": 0, "rotulos": true, "letreros": true,
}
# Mínimo y máximo de cada valor numérico: un archivo dañado no debe dejar el juego sin arrancar
const RANGOS := {
	"calidad": [0, 5], "escala": [0.3, 1.0], "sombras": [0, 4], "oclusion": [0, 3], "suavizado": [0, 2], "vegetacion": [0, 3], "detalle": [0, 2], "hora": [0, 2], "limite_fps": [0, 6],
	"campo": [50.0, 95.0], "sensibilidad": [0.2, 3.0], "vol_general": [0.0, 1.0], "vol_ambiente": [0.0, 1.0], "vol_pasos": [0.0, 1.0], "vol_interfaz": [0.0, 1.0],
	"epoca": [0, 5],
}
const LIMITES := [0, 30, 60, 72, 90, 120, 144]      # fotogramas por segundo; 0, sin límite
# Resoluciones habituales; las de cada proporción, de mayor a menor. Se ofrecen las que tienen la proporción de la pantalla
const HABITUALES: Array[Vector2i] = [
	Vector2i(7680, 4320), Vector2i(5120, 2880), Vector2i(3840, 2160), Vector2i(3200, 1800), Vector2i(2560, 1440), Vector2i(1920, 1080), Vector2i(1600, 900), Vector2i(1366, 768), Vector2i(1280, 720), Vector2i(1024, 576), Vector2i(960, 540),
	Vector2i(3840, 2400), Vector2i(2880, 1800), Vector2i(2560, 1600), Vector2i(1920, 1200), Vector2i(1680, 1050), Vector2i(1440, 900), Vector2i(1280, 800), Vector2i(1024, 640), Vector2i(960, 600),
	Vector2i(5120, 2160), Vector2i(3840, 1600), Vector2i(3440, 1440), Vector2i(2560, 1080), Vector2i(1920, 800), Vector2i(1720, 720),
	Vector2i(5120, 1440), Vector2i(3840, 1080), Vector2i(2560, 720),
	Vector2i(3000, 2000), Vector2i(2880, 1920), Vector2i(2256, 1504), Vector2i(1920, 1280), Vector2i(1440, 960), Vector2i(1080, 720),
	Vector2i(1600, 1200), Vector2i(1400, 1050), Vector2i(1280, 960), Vector2i(1024, 768), Vector2i(800, 600)]
const MENOR := 0.333               # FSR 2 amplía, como mucho, al triple
const CALIDADES := [
	{"escala": 0.67, "sombras": 0, "oclusion": 0, "reflejos": false, "niebla": false, "suavizado": 2, "vegetacion": 0, "detalle": 0},
	{"escala": 0.77, "sombras": 1, "oclusion": 1, "reflejos": false, "niebla": false, "suavizado": 1, "vegetacion": 1, "detalle": 0},
	{"escala": 1.0, "sombras": 2, "oclusion": 1, "reflejos": true, "niebla": true, "suavizado": 1, "vegetacion": 2, "detalle": 0},
	{"escala": 1.0, "sombras": 3, "oclusion": 2, "reflejos": true, "niebla": true, "suavizado": 1, "vegetacion": 3, "detalle": 1},
	{},      # 4 es Personalizada: no cambia nada
	{"escala": 1.0, "sombras": 4, "oclusion": 3, "reflejos": true, "niebla": true, "suavizado": 1, "vegetacion": 3, "detalle": 2},      # Ultra: cada opción, en la última de su lista. Con más vegetación se caía la gráfica
]
const PERSONALIZADA := 4
const ULTRA := 5
# Para la lista del menú, de menor a mayor. Los números guardados no cambian: por eso Ultra es el 5 y va delante de Personalizada (4)
const ORDEN_CALIDADES := [0, 1, 2, 3, 5, 4]
const NOMBRES_CALIDADES := ["Baja", "Media", "Alta", "Muy alta", "Personalizada", "Ultra"]      # por número guardado
var v := DEFECTO.duplicate()
var vistos: Array = []
var guardar_en_disco := true
var _espera := -1.0                # segundos hasta guardar; así un deslizador no escribe en disco a cada paso
var ventana_puesta = null          # último modo y tamaño de ventana aplicados
var _vsync = null
var detras := false                # la ventana no tiene el foco
var _sin_estrenar := false         # ha arrancado sin foco y aún no lo ha tenido
var _de_viaje := false             # mientras se carga una época no se baja a 10 fotogramas: la carga avanza con ellos

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--prueba"): guardar_en_disco = false
	detras = guardar_en_disco and not DisplayServer.window_is_focused()
	_sin_estrenar = detras
	get_window().size_changed.connect(ajustar_imagen)
	if guardar_en_disco: leer()
	for nombre in ["Ambiente", "Pasos", "Interfaz", "Eco"]:
		if AudioServer.get_bus_index(nombre) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, nombre)
	AudioServer.set_bus_send(AudioServer.get_bus_index("Pasos"), "Eco")

func leer(ruta := RUTA) -> void:
	var c := guardado(ruta)
	if c:
		for k in DEFECTO:
			v[k] = valido(k, c.get_value("ajustes", k, DEFECTO[k]))
		v.merge(CALIDADES[v.calidad], true)      # el archivo guarda también lo que valía cada nivel en su versión: manda lo que vale ahora
		if v.calidad == PERSONALIZADA and not c.has_section_key("ajustes", "detalle"): v.detalle = 0      # personalizada antes de que existiera
		var l = c.get_value("progreso", "vistos", [])
		if l is Array:
			for x in l:
				if x is String and not x in vistos: vistos.append(x)

## Lo último guardado que esté entero. Un apagón o un cierre a la fuerza mientras se escribía dejaba el archivo vacío o cortado, y con él se
## perdían los ajustes y todos los puntos vistos. Si no está ni el archivo ni otro a medias, es que lo han borrado: se empieza de cero
func guardado(ruta: String) -> ConfigFile:
	var l := [ruta, ruta + ".nuevo"]
	if FileAccess.file_exists(l[0]) or FileAccess.file_exists(l[1]): l.append(ruta + ".anterior")
	for r: String in l:
		var c := ConfigFile.new()
		if not FileAccess.file_exists(r) or c.load(r) != OK or not c.has_section("ajustes"): continue
		if r != ruta: DirAccess.copy_absolute(r, ruta)
		return c
	return null

func valido(k: String, x) -> Variant:
	var d = DEFECTO[k]
	if d is bool: return x if x is bool else d
	if not (x is int or x is float) or not is_finite(x): return d
	if k == "suavizado" and x == 3: return 1      # el supermuestreo, que ya no está: se veía más borroso que FSR 2 e iba mucho más lento
	if k == "calidad" and (x < RANGOS[k][0] or x > RANGOS[k][1]): return d      # un número imposible no debe acabar en Ultra, que es el último
	x = clampf(x, RANGOS[k][0], RANGOS[k][1])
	return int(x) if d is int else x

func _process(dt: float) -> void:
	if _sin_estrenar and DisplayServer.window_is_focused():
		_sin_estrenar = false
		detras = false
		limitar()
	if _espera < 0.0: return
	_espera -= dt
	if _espera < 0.0: guardar()

func _exit_tree() -> void:
	if _espera >= 0.0: guardar()

func poner(clave: String, valor) -> void:
	v[clave] = valor
	if clave == "calidad" and valor < CALIDADES.size():
		v.merge(CALIDADES[valor], true)
	_espera = 0.5
	cambiado.emit()

func guardar(ruta := RUTA) -> void:
	_espera = -1.0
	if not guardar_en_disco and ruta == RUTA: return
	var c := ConfigFile.new()
	for k in v: c.set_value("ajustes", k, v[k])
	c.set_value("progreso", "vistos", vistos)
	# se escribe aparte y se cambia de una vez. El de antes se conserva si lleva ya un rato en el disco
	if c.save(ruta + ".nuevo") == OK:
		if FileAccess.get_file_as_bytes(ruta + ".nuevo") != c.encode_to_text().to_utf8_buffer(): return      # con el disco lleno queda vacío y save() no lo dice: vale más el de antes
		if FileAccess.file_exists(ruta) and Time.get_unix_time_from_system() - FileAccess.get_modified_time(ruta) > 60.0: DirAccess.rename_absolute(ruta, ruta + ".anterior")
		if DirAccess.rename_absolute(ruta + ".nuevo", ruta) == OK: return
	c.save(ruta)

## Tamaño de la pantalla del jugador. En las pruebas hace de pantalla la ventana, que está a otro tamaño
func pantalla() -> Vector2i:
	var p := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen()) if guardar_en_disco else get_window().size
	return p if p.x > 0 and p.y > 0 else Vector2i(1920, 1080)

## Las que se pueden elegir: la de la pantalla y las habituales menores con su misma proporción
func resoluciones(p := pantalla()) -> Array[Vector2i]:
	var l: Array[Vector2i] = [p]
	for r in HABITUALES:
		if r.x >= p.x or r.y >= p.y or r.y < p.y * MENOR or (r.y < 720 and p.y > 1200): continue
		if absf(float(r.x * p.y) / (r.y * p.x) - 1.0) < 0.015: l.append(r)
	if l.size() == 1:      # pantalla de proporción rara
		for k: float in [0.75, 0.667, 0.5]: l.append(Vector2i((Vector2(p) * k * 0.5).round()) * 2)
	return l

## La elegida. Se guarda como parte de la pantalla («escala», como siempre) y aquí pasa a la más cercana de la lista:
## así valen los ajustes antiguos y, con otro monitor, nunca queda una imposible
func resolucion(p := pantalla()) -> Vector2i:
	var l := resoluciones(p)
	var m := l[0]
	for r in l:
		if absf(escala_de(r, p) - v.escala) < absf(escala_de(m, p) - v.escala) - 0.0001: m = r
	return m

func escala_de(r: Vector2i, p := pantalla()) -> float:
	return float(r.y) / p.y

## Cuánto se encoge la imagen 3D para dibujarla a la resolución elegida; las letras y los menús van siempre al tamaño de la ventana
func escala_real() -> float:
	var alto := get_window().size.y
	var r := resolucion()
	return (1.0 if alto <= r.y or r == pantalla() else (r.y + 0.01) / alto)      # la centésima evita perder una línea al redondear

func ajustar_imagen() -> void:
	if get_window().mode != Window.MODE_MINIMIZED: get_window().scaling_3d_scale = escala_real()

## Tamaño de la ventana para una resolución, encogida si no cabe en el hueco
func encajar(r: Vector2i, hueco: Vector2i) -> Vector2i:
	return Vector2i((Vector2(r) * minf(1.0, minf(float(hueco.x) / r.x, float(hueco.y) / r.y))).round())

## Ventana del tamaño pedido, centrada en el sitio libre de la pantalla
func poner_ventana(r: Vector2i, util := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var marco := DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
	var t := encajar(r, util.size - marco)
	DisplayServer.window_set_size(t)
	DisplayServer.window_set_position(util.position + (util.size - marco - t) / 2 + DisplayServer.window_get_position() - DisplayServer.window_get_position_with_decorations())

## La gráfica no dibuja más fotogramas de los pedidos; con la ventana en segundo plano, casi ninguno
func limitar() -> void:
	Engine.max_fps = 10 if detras and not _de_viaje else LIMITES[v.limite_fps]

func en_viaje(si: bool) -> void:
	_de_viaje = si
	if guardar_en_disco: limitar()

func _notification(que: int) -> void:
	if que != NOTIFICATION_APPLICATION_FOCUS_OUT and que != NOTIFICATION_APPLICATION_FOCUS_IN: return
	detras = que == NOTIFICATION_APPLICATION_FOCUS_OUT
	_sin_estrenar = false
	if guardar_en_disco: limitar()      # las pruebas miden sin límite

func aplicar(vp: Viewport, env: Environment, sol: DirectionalLight3D) -> void:
	# solo al cambiar: si no, mover cualquier otro ajuste volvería a maximizar la ventana
	var r := resolucion()
	var modo := [v.pantalla_completa, Vector2i.ZERO if v.pantalla_completa else r]
	if guardar_en_disco and ventana_puesta != modo:
		ventana_puesta = modo
		if v.pantalla_completa: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif r == pantalla(): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
		else: poner_ventana(r)
	if guardar_en_disco and _vsync != v.vsync:
		_vsync = v.vsync
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
	if guardar_en_disco: limitar()
	var fsr: bool = v.suavizado == 1
	vp.use_taa = false
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if fsr else Viewport.SCALING_3D_MODE_FSR
	vp.scaling_3d_scale = escala_real()
	vp.msaa_3d = Viewport.MSAA_4X if v.suavizado == 0 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if v.suavizado == 2 else Viewport.SCREEN_SPACE_AA_DISABLED
	var tam: int = [2048, 4096, 8192, 8192, 16384][v.sombras]
	RenderingServer.directional_shadow_atlas_set_size(tam, false)
	# el filtro de la sombra del sol lo pone Epocas.sol_ligero(), que va siempre detrás
	sol.directional_shadow_max_distance = [60.0, 110.0, 160.0, 160.0, 250.0][v.sombras]
	env.ssao_enabled = v.oclusion > 0
	env.ssil_enabled = v.oclusion > 1
	env.ssr_enabled = v.reflejos
	env.volumetric_fog_enabled = v.niebla
	afinar(vp, env)
	for p in [["Master", "vol_general"], ["Ambiente", "vol_ambiente"], ["Pasos", "vol_pasos"], ["Interfaz", "vol_interfaz"]]:
		var i := AudioServer.get_bus_index(p[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v[p[1]], 0.0001)))
		AudioServer.set_bus_mute(i, v[p[1]] <= 0.001)

var _afinado := []
## Lo que el motor calcula a media resolución o con menos muestras y solo Ultra sube al tope. Los demás niveles, como viene de fábrica
func afinar(vp: Viewport, env: Environment) -> void:
	var q := [v.oclusion > 2, v.detalle > 1]
	if _afinado == q: return
	_afinado = q
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_ULTRA if q[0] else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, not q[0], 1.0 if q[0] else 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_ULTRA if q[0] else RenderingServer.ENV_SSIL_QUALITY_MEDIUM, not q[0], 1.0 if q[0] else 0.5, 4, 50.0, 300.0)
	RenderingServer.environment_set_ssr_half_size(not q[1])
	env.ssr_max_steps = 256 if q[1] else 96
	RenderingServer.environment_set_volumetric_fog_volume_size(256 if q[1] else 64, 128 if q[1] else 64)
	vp.mesh_lod_threshold = 0.0 if q[1] else 1.0