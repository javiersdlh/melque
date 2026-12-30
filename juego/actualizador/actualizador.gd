extends Node
## Carga las partes del juego y las actualiza desde cualquier sitio con https (pensado para GitHub Releases, sin cuenta). Sirve para cualquier juego
## de Godot en Windows: va como PRIMER autoload, con el nombre «Actualizador»: así las partes están puestas antes de que se lea nada de
## ellas. Las direcciones están en configuracion.json. Las versiones las prepara preparar_version.py, que divide según reparto.json.
##
## Al lado del .exe solo hay un .pck pequeño (el principal), que lleva dentro la lista de los demás (instalado.json). Los grandes están
## en paquetes\ y su nombre lleva la huella del contenido: los nuevos se ponen junto a los viejos sin tocarlos, y la versión cambia
## de golpe al sustituir el .pck principal. Antes de ese instante abre la versión anterior; después, la nueva.
##
## Un segundo juego abierto se nota por paquetes\abierto-<proceso>.lock: Windows no deja borrarlo mientras quien lo hizo siga vivo.
## Con dos abiertos no se cambia ni se limpia nada. Si a la versión recién puesta le falta algo, se vuelve sola a la anterior.
##
## Si al abrir faltan partes (es lo normal con la descarga pequeña, que trae solo el .exe y el .pck principal), en lugar de la escena del
## juego se abre instalar.gd, que las descarga con estas mismas comprobaciones y vuelve a abrir el juego. Ver «instalando».
##
## No hace nada con la red hasta que se llama a buscar(). No envía datos: solo pide archivos.

signal antes_de_reiniciar

const AQUI := "res://actualizador/"
const FORMATO := 2
const HILOS := 4
const TRAMO := 8 * 1024 * 1024           # lo que se pide de una vez
const HUECO := 32 * 1024                 # por menos de esto no compensa otra petición
const MARGEN := 200 * 1024 * 1024        # disco que se deja libre
const ESPERA := 20000                    # ms sin recibir nada: se da por cortado
const AGUANTE := 90000                    # ms sin recibir nada nuevo antes de dar la descarga por cortada: un corte breve no la detiene
const PACIENCIA := 6000                   # ms que se espera a un archivo ocupado (antivirus)

enum { REPOSO, BUSCANDO, AL_DIA, HAY, PREPARANDO, BAJANDO, COMPROBANDO, LISTO, CANCELADO, ERROR }

const TEXTOS := {
	"sin_configurar": "Las actualizaciones aún no están configuradas en este juego.\nTodavía no se ha publicado ningún sitio desde el que descargarlas.",
	"editor": "Las actualizaciones solo funcionan en el juego ya instalado.",
	"direccion": "La dirección de las actualizaciones no es válida o no es segura.\nNo se ha descargado nada.",
	"sin_red": "No se ha podido conectar.\nCompruebe la conexión a internet y pruebe otra vez.",
	"servidor": "El sitio de las descargas no responde ahora mismo.\nPruebe otra vez dentro de un rato.",
	"limite": "El sitio de las descargas ha puesto un límite por exceso de peticiones.\nPruebe otra vez dentro de una hora.",
	"no_hay": "Todavía no hay ninguna versión publicada.",
	"falta": "La versión nueva está incompleta en el sitio de las descargas.\nPruebe otra vez más tarde.",
	"cortado": "La descarga se ha cortado.\nLo que ya se ha bajado se guarda: al volver a intentarlo seguirá por donde iba.",
	"danado": "Lo descargado ha llegado dañado y no se ha usado.\nPruebe otra vez; si se repite, espere a la próxima versión.",
	"manifiesto": "La lista de archivos de la versión nueva no es correcta y no se ha usado.",
	"formato": "Esta actualización necesita descargar el juego completo desde su página.",
	"permiso": "No se puede escribir en la carpeta del juego.\nMueva la carpeta entera a otro sitio, por ejemplo a Documentos, y pruebe otra vez.",
	"espacio": "No hay sitio en el disco: hacen falta %s libres y hay %s.\nLibere espacio y pruebe otra vez.",
	"escritura": "No se han podido guardar los archivos nuevos. Puede que el disco esté lleno.",
	"abierto": "Hay otra ventana de este juego abierta.\nCiérrela y pruebe otra vez.",
	"faltan_partes": "Faltan archivos del juego y esta copia no sabe de dónde descargarlos.\nVuelva a descargar el juego desde su página.",
	"vieja": "Esta copia del juego es más nueva que la que hay publicada, y le faltan archivos.\nVuelva a descargar el juego desde su página.",
	"no_abre": "Está todo descargado, pero Windows no ha dejado volver a abrir el juego.\nCiérrelo y ábralo usted de nuevo.",
	"sustituir": "No se ha podido poner la versión nueva porque Windows tiene ocupado un archivo.\nCierre el juego y vuelva a abrirlo: se terminará solo.",
	"bloqueado": "Windows no ha dejado abrir el programa de la versión nueva. Sigue puesta la de antes, entera.\nPruebe otra vez dentro de unos días.",
}

var version := "0"
var estado := REPOSO
var error := ""                          # clave de TEXTOS
var mensaje := ""
var nueva := ""                          # versión encontrada
var novedades := ""
var por_bajar := 0
var hecho := 0                           # bytes de la fase en curso
var total := 0
var bajado := 0                          # bytes recibidos de verdad, con lo que se haya repetido
var peticiones := 0
var conf := {}
var instalado := {}
var carpeta := ""                        # la del .exe
var ms_partes := 0                       # lo que ha costado poner las partes al abrir
var espacio_fingido := -1                # solo para los ensayos
var instalando := false                  # faltan partes: no se puede abrir el juego, solo descargarlas
var primera_vez := false                 # y no hay ninguna: es la descarga pequeña recién abierta
var ocupara := 0                         # disco que hace falta tener libre, con el margen
var libre := -1                          # el que hay; -1, no se sabe
var cortada := false                     # sin conexión a mitad de la descarga: se está volviendo a intentar
var ya_estaba := 0                       # bytes de la descarga que quedaron hechos otro día

var _hilo: Thread
var _parar := false
var _saliendo := false
var _pega := "sustituir"                 # por qué no se pudo poner: clave de TEXTOS
var _m := Mutex.new()
var _finales := {}                       # dirección publicada -> dirección definitiva, tras las redirecciones
var _sin_tramos := {}                    # archivos que el sitio solo sabe dar enteros
var _resumen := {}
var _elegidos: Array = []                # paquetes opcionales que se piden además de los ya puestos
var _diarios := {}
var _medias := {}                         # archivos a medio bajar, abiertos mientras dura la descarga
var _me := Mutex.new()
var _cerrojo: FileAccess
var _escena: PackedScene                 # la de instalar, puesta en el lugar de la del juego
var _aceptado := false                   # ya se ha dicho que sí a la descarga: al seguir no se vuelve a preguntar
var _sanos := {}                         # partes ya puestas cuya huella se ha mirado entera
var _sueltos := []                       # instalando la misma versión: archivos sueltos por poner en su sitio

# ---------------------------------------------------------------- arranque

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	conf = _json(FileAccess.get_file_as_string(AQUI + "configuracion.json"))
	instalado = _json(FileAccess.get_file_as_string(AQUI + "instalado.json"))
	version = String(instalado.get("version", ProjectSettings.get_setting("application/config/version", "0")))
	if not OS.has_feature("template"): return
	carpeta = OS.get_executable_path().get_base_dir() + "/"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--terminar-cambio="):
			_ayudante(a.get_slice("=", 1))
			return
	_cerrojo = FileAccess.open(_p(_mio()), FileAccess.WRITE)
	if FileAccess.file_exists(_p("cambio.json")): _al_abrir()
	if FileAccess.file_exists(_p("estreno.json")): _estreno()
	var faltan: Array[String] = []
	var t := Time.get_ticks_msec()
	var completa := FileAccess.file_exists(_p("lista-%s.json" % version))      # estuvo entera: si falta algo, puede ser cosa de un momento
	for q in instalado.get("paquetes", []):
		var r := _p(q.archivo)
		var opcional: bool = q.get("opcional", false) == true
		# recién puesto, el antivirus puede tenerlo ocupado un momento
		while completa and not opcional and _tam(r) != int(q.tam) and Time.get_ticks_msec() - t < PACIENCIA: OS.delay_msec(100)
		if _tam(r) == int(q.tam) and ProjectSettings.load_resource_pack(r, false): continue
		if not opcional: faltan.append(String(q.id))
	ms_partes = Time.get_ticks_msec() - t
	if faltan and _volver_atras(): _morir()
	elif faltan: _instalar(faltan.size())

## Pone la pantalla de descarga en el lugar de la escena del juego: Godot la pide por su ruta y encuentra esta ya cargada. Así no se llega
## a cargar nada del juego, que sin sus partes fallaría
func _instalar(n: int) -> void:
	instalando = true
	primera_vez = n == instalado.paquetes.size()
	if DirAccess.dir_exists_absolute(carpeta + "paquetes") or DirAccess.make_dir_absolute(carpeta + "paquetes") == OK:
		if _cerrojo == null: _cerrojo = FileAccess.open(_p(_mio()), FileAccess.WRITE)
	var r := Control.new()
	r.set_script(load(AQUI + "instalar.gd"))
	_escena = PackedScene.new()
	_escena.pack(r)
	r.free()
	_escena.take_over_path(ResourceUID.ensure_path(ProjectSettings.get_setting("application/run/main_scene")))

func _ready() -> void:
	if carpeta == "" or instalando or not DirAccess.dir_exists_absolute(carpeta + "paquetes"): return
	await get_tree().create_timer(6.0).timeout
	for i in 60: await get_tree().process_frame      # que esté funcionando de verdad, no solo cargando
	_limpiar()

## La versión recién puesta aún no ha llegado nunca a funcionar unos segundos. Si se cierra sola tres veces, se vuelve a la anterior
func _estreno() -> void:
	var e := _json(FileAccess.get_file_as_string(_p("estreno.json")))
	if e.get("version") != version: return
	e.veces = int(e.get("veces", 0)) + 1
	if e.veces > 3 and _volver_atras(): _morir()
	_guardar_json("estreno.json", e)

func _exit_tree() -> void:
	_parar = true
	if _hilo: _hilo.wait_to_finish()
	_hilo = null
	if _cerrojo:
		_cerrojo.close()
		DirAccess.remove_absolute(_p(_mio()))

func _morir() -> void:
	OS.kill(OS.get_process_id())

func _p(n: String) -> String: return carpeta + "paquetes/" + n

func _mio() -> String: return "abierto-%d.lock" % OS.get_process_id()

## ¿Hay otro juego abierto desde esta misma carpeta? Los restos de uno que se cerró de golpe sí se dejan borrar
func _otros() -> bool:
	for vez in 5:
		var hay := false
		for f in DirAccess.get_files_at(carpeta + "paquetes"):
			if f.begins_with("abierto-") and f.ends_with(".lock") and f != _mio() and DirAccess.remove_absolute(_p(f)) != OK: hay = true
		if not hay: return false
		OS.delay_msec(100)
	return true

func _abrir(r: String, modo: int) -> FileAccess:
	var t := Time.get_ticks_msec()
	while true:
		var f := FileAccess.open(r, modo)
		if f or _parar or Time.get_ticks_msec() - t > PACIENCIA: return f
		OS.delay_msec(50)
	return null

## Un antivirus puede estar mirando los archivos recién puestos: si se abre el juego entonces, Windows da un error y no arranca
func _abrir_juego(exe: String, argumentos: Array) -> bool:
	OS.delay_msec(200)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 20000:
		if FileAccess.open(exe, FileAccess.READ) and FileAccess.open(exe.get_basename() + ".pck", FileAccess.READ):
			if OS.create_process(exe, PackedStringArray(argumentos)) > 0: return true
		OS.delay_msec(100)
	return false

## La versión recién puesta no está completa (se llevó algo el antivirus): se repone el .pck principal de la anterior y se abre
func _volver_atras() -> bool:
	for f in DirAccess.get_files_at(carpeta + "paquetes"):
		if not f.begins_with("anterior-") or not f.ends_with(".pck") or FileAccess.get_sha256(_p(f)).left(12) != f.get_basename().trim_prefix("anterior-"): continue
		var exe := OS.get_executable_path()
		return _sustituir(_p(f), exe.get_basename() + ".pck", PACIENCIA) and _abrir_juego(exe, _argumentos())
	return false

func _tam(r: String) -> int:
	var f := FileAccess.open(r, FileAccess.READ)
	return f.get_length() if f else -1

func _json(t: String) -> Dictionary:
	if t == "": return {}
	var j := JSON.new()
	return j.data if j.parse(t) == OK and j.data is Dictionary else {}

## Hay un cambio ya descargado y comprobado que no llegó a ponerse (se cerró el juego o se fue la luz): se termina ahora
func _al_abrir() -> void:
	var c := _json(FileAccess.get_file_as_string(_p("cambio.json")))
	if _version_valida(c.get("version")) and mayor(c.version, version) and _otros(): return      # lo termina el que está abierto, u otro día
	c.intentos = int(c.get("intentos", 0)) + 1
	c.argumentos = _argumentos()
	# ya puesta, más vieja que la que hay, o no hay manera: se sigue con la versión que hay
	if not _version_valida(c.get("version")) or not mayor(c.version, version) or c.intentos > 3 or not _guardar_json("cambio.json", c):
		DirAccess.remove_absolute(_p("cambio.json"))
		return
	if c.get("aplazado", false):
		c.erase("aplazado")
		_guardar_json("cambio.json", c)
		return
	if not _cambio_valido(c): return
	if _poner(c): _morir()

func _argumentos() -> Array:
	var a := Array(OS.get_cmdline_args())
	var u := Array(OS.get_cmdline_user_args())
	return a + (["--"] + u if u else []) if not "--" in a else a

func _cambio_valido(c: Dictionary) -> bool:
	for k in ["principal", "programa"]:
		if c.get(k) == null: continue
		var r := _p(String(c[k].archivo).get_file())
		# el programa pudo ponerse ya; el principal es siempre lo último
		if k == "programa" and not FileAccess.file_exists(r): r = OS.get_executable_path()
		if FileAccess.get_sha256(r) != c[k].sha256: return false
	for q in c.get("paquetes", []):
		if _tam(_p(String(q[0]).get_file())) != int(q[1]): return false
	return c.get("principal") != null

## Pone la versión nueva y la abre. Devuelve verdadero si este proceso debe cerrarse ya
func _poner(c: Dictionary) -> bool:
	var exe := OS.get_executable_path()
	_pega = "sustituir"
	if c.get("programa") != null and FileAccess.file_exists(_p(String(c.programa.archivo).get_file())):
		# Windows no deja sustituir un .exe abierto. Lo hace el nuevo, que se abre desde paquetes\ y se pone él mismo en su sitio de un
		# solo paso: así nunca falta el .exe, ni un instante. Lleva al lado una copia del .pck principal porque Godot lo busca por el nombre.
		var a := _p(String(c.programa.archivo).get_file())
		if DirAccess.copy_absolute(carpeta + exe.get_file().get_basename() + ".pck", a.get_basename() + ".pck") != OK: return false
		DirAccess.remove_absolute(_p("ayudante.tmp"))
		var pid := OS.create_process(a, ["--headless", "--", "--terminar-cambio=" + exe.get_file()])
		# no se cierra este juego hasta saber que el nuevo ha arrancado: un antivirus puede pararlo nada más nacer
		var t := Time.get_ticks_msec()
		while pid > 0 and Time.get_ticks_msec() - t < 20000:
			if FileAccess.file_exists(_p("ayudante.tmp")): return true
			OS.delay_msec(50)
		if pid > 0: OS.kill(pid)
		_pega = "bloqueado"      # un antivirus, o el Control inteligente de aplicaciones con un .exe que no conoce
		return false
	if not _poner_principal(c, exe.get_file()): return false
	return _abrir_juego(exe, c.get("argumentos", []))

func _poner_principal(c: Dictionary, exe: String) -> bool:
	for s in c.get("sueltos", []): _sustituir(_p(String(s[0]).get_file()), carpeta + String(s[1]).get_file(), 500)
	var pck := carpeta + exe.get_basename() + ".pck"
	for f in DirAccess.get_files_at(carpeta + "paquetes"):
		if f.begins_with("anterior-"): DirAccess.remove_absolute(_p(f))
	# al instalar no hay una versión anterior a la que volver: solo la descarga pequeña, que no se puede jugar
	if not c.get("sin_anterior", false) and DirAccess.copy_absolute(pck, _p("anterior.tmp")) == OK: _mover(_p("anterior.tmp"), _p("anterior-%s.pck" % FileAccess.get_sha256(pck).left(12)))
	_guardar_json("estreno.json", {"version": c.version, "veces": 0})
	if not _sustituir(_p(String(c.principal.archivo).get_file()), pck, 8000): return false
	DirAccess.remove_absolute(_p("cambio.json"))
	return true

func _quitar(r: String) -> bool:
	var t := Time.get_ticks_msec()
	while DirAccess.remove_absolute(r) != OK:
		if Time.get_ticks_msec() - t > PACIENCIA: return false
		OS.delay_msec(50)
	return true

## Para lo que no pasa nada si falta un instante
func _mover(de: String, a: String) -> bool:
	var t := Time.get_ticks_msec()
	while DirAccess.rename_absolute(de, a) != OK:
		if Time.get_ticks_msec() - t > PACIENCIA: return false
		OS.delay_msec(50)
	return true

## Para el .exe y el .pck principal. rename_absolute de Godot BORRA el destino antes de mover: si el origen está ocupado, o se va la luz
## en medio, el juego se queda sin él. «move» de Windows lo hace en un solo paso: o está el viejo o está el nuevo. Las rutas van en
## variables para que valga cualquier nombre de carpeta; las comillas ya las pone Godot.
func _sustituir(de: String, a: String, paciencia: int) -> bool:
	if FileAccess.file_exists(a): FileAccess.set_read_only_attribute(a, false)
	var t := Time.get_ticks_msec()
	OS.set_environment("ACTUALIZADOR_DE", de.replace("/", "\\"))
	OS.set_environment("ACTUALIZADOR_A", a.replace("/", "\\"))
	while OS.execute("cmd.exe", ["/d", "/v:on", "/c", "move", "/y", "!ACTUALIZADOR_DE!", "!ACTUALIZADOR_A!"]) != 0:
		if Time.get_ticks_msec() - t > paciencia: return false
		OS.delay_msec(100)
	return true

func _ayudante(nombre: String) -> void:
	carpeta = carpeta.trim_suffix("/").get_base_dir() + "/"
	nombre = nombre.get_file()
	var c := _json(FileAccess.get_file_as_string(_p("cambio.json")))
	var yo := OS.get_executable_path()
	var senal := FileAccess.open(_p("ayudante.tmp"), FileAccess.WRITE)
	if senal: senal.close()
	if c.get("programa") != null and yo.get_file() == c.programa.archivo and nombre.ends_with(".exe"):
		var t := Time.get_ticks_msec()
		while _otros() and Time.get_ticks_msec() - t < 60000: OS.delay_msec(100)      # el juego viejo aún se está cerrando
		if _otros(): _morir()      # sigue, o se ha abierto otro mientras tanto: no se abre uno más; se terminará otro día
		if _sustituir(yo, carpeta + nombre, 15000): _poner_principal(c, nombre)
		else:
			c.aplazado = true      # que abra ya la versión de antes, sin volver a intentarlo en el acto
			_guardar_json("cambio.json", c)
		_abrir_juego(carpeta + nombre, c.get("argumentos", []))
	_morir()

## Quita los paquetes de la versión anterior y los restos. Las descargas a medias se conservan
func _limpiar() -> void:
	if estado != REPOSO or FileAccess.file_exists(_p("cambio.json")): return
	if _otros():
		get_tree().create_timer(15.0).timeout.connect(_limpiar)
		return
	var d := DirAccess.open(carpeta + "paquetes")
	if d == null: return
	var sirven: Array = instalado.get("paquetes", []).map(func(q: Dictionary) -> String: return q.archivo)
	sirven.append("lista-%s.json" % version)
	for f in d.get_files():
		if f in sirven or f.ends_with(".parcial") or f.ends_with(".hecho"): continue
		if f.get_extension() in ["pck", "json", "exe", "nuevo", "tmp"]:
			FileAccess.set_read_only_attribute(_p(f), false)      # copiado de un disco o de una memoria
			d.remove(f)

# ---------------------------------------------------------------- lo que usa el menú

func ocupado() -> bool: return estado in [BUSCANDO, PREPARANDO, BAJANDO, COMPROBANDO]

## Busca y, si la descarga no es enorme, la hace del tirón. Si pasa de «preguntar_desde_mb» se queda en HAY hasta que se llame a bajar()
func buscar(opcionales: Array = []) -> void:
	if ocupado() or estado == LISTO: return
	_elegidos = opcionales
	_lanzar(_buscar)

func bajar() -> void:
	if estado != HAY: return
	_aceptado = true
	_lanzar(_bajar)

func cancelar() -> void: _parar = true

func puestos() -> Array:
	return instalado.get("paquetes", []).filter(func(q: Dictionary) -> bool: return FileAccess.file_exists(_p(q.archivo)))

## Con todo comprobado (LISTO): pone la versión nueva y la abre
func reiniciar() -> void:
	if estado != LISTO or _saliendo: return
	if instalando and not FileAccess.file_exists(_p("cambio.json")):      # solo faltaban partes: no hay nada que cambiar, basta con volver a abrir
		for s in _sueltos: _sustituir(_p(s[0]), carpeta + String(s[1]).get_file(), 500)
		_saliendo = true
		if _abrir_juego(OS.get_executable_path(), _argumentos()): get_tree().quit()
		else:
			_saliendo = false
			_error("no_abre")
			estado = ERROR
		return
	var c := _json(FileAccess.get_file_as_string(_p("cambio.json")))
	var pega := "abierto" if _otros() else ("" if _cambio_valido(c) else "danado")      # algo pudo desaparecer desde que se comprobó
	if pega == "danado": DirAccess.remove_absolute(_p("cambio.json"))
	c.argumentos = _argumentos()
	if pega == "" and not _guardar_json("cambio.json", c): pega = "escritura"
	if pega != "":
		_error(pega)
		estado = ERROR
		return
	_saliendo = true      # una sola vez: el juego tarda algo en cerrarse
	antes_de_reiniciar.emit()
	if _poner(c): get_tree().quit()
	else:
		_saliendo = false
		_error(_pega)
		estado = ERROR

func _lanzar(f: Callable) -> void:
	if _hilo: _hilo.wait_to_finish()
	_parar = false
	error = ""
	mensaje = ""
	hecho = 0
	total = 0
	cortada = false
	estado = BUSCANDO if f == _buscar else PREPARANDO
	_hilo = Thread.new()
	_hilo.start(_correr.bind(f))

## Si algo inesperado en lo recibido hace que el trabajo se interrumpa, que el menú no se quede esperando para siempre
func _correr(f: Callable) -> void:
	f.call()
	if not ocupado(): return
	_error("manifiesto")
	_fin()

func _error(clave: String, datos: Array = []) -> void:
	_m.lock()
	if error == "" and not _parar:
		error = clave
		mensaje = TEXTOS[clave] % datos if datos else TEXTOS[clave]
	_m.unlock()

## Cierra el trabajo del hilo: verdadero si hay que dejarlo
func _fin() -> bool:
	if error != "": estado = ERROR
	elif _parar: estado = CANCELADO
	else: return false
	return true

static func tamano(n: float) -> String:
	if n >= 1e9: return ("%.1f GB" % (n / 1e9)).replace(".", ",")
	if n >= 1e7: return "%d MB" % roundi(n / 1e6)
	if n >= 1e5: return ("%.1f MB" % (n / 1e6)).replace(".", ",")
	return "%d KB" % ceili(n / 1e3)

# ---------------------------------------------------------------- buscar

## «version»: dirección de version.json, que es siempre la misma. «archivos»: carpeta donde están las partes y las listas de todas las versiones
func _dire(k: String) -> String: return String(conf.get(k, "")).strip_edges()

## n: «versión/archivo». Si la dirección lleva {version}, cada archivo se busca en la carpeta de la versión en que salió (en GitHub, su
## etiqueta): los que no han cambiado se siguen bajando de la publicación antigua. Si no la lleva, están todos juntos.
func _de(n: String) -> String: return _dire("archivos").trim_suffix("/").replace("{version}", n.get_slice("/", 0)) + "/" + n.get_slice("/", 1)

func _buscar() -> void:
	if _dire("version") == "" or _dire("archivos") == "": _error("faltan_partes" if instalando else "sin_configurar")
	elif carpeta == "": _error("editor")
	elif not _segura(_dire("version")) or not _segura(_dire("archivos")): _error("direccion")
	elif instalando and not _se_puede_escribir(): _error("permiso")
	if _fin(): return
	var b := _texto(_dire("version"), 1 << 20, "no_hay")
	if _fin(): return
	_resumen = _json(b.get_string_from_utf8())
	if not _version_valida(_resumen.get("version")) or not _huella_valida(_resumen.get("sha256")) or not _resumen.get("formato") is float: _error("manifiesto")
	elif int(_resumen.get("formato", 0)) > FORMATO: _error("formato")
	if _fin(): return
	nueva = _resumen.version
	novedades = String(_resumen.get("novedades", "")).left(1500)
	var pide := _elegidos.any(func(i: String) -> bool: return not puestos().any(func(q: Dictionary) -> bool: return q.id == i))
	if instalando and mayor(version, nueva): _error("vieja")
	if _fin(): return
	if not mayor(nueva, version) and not ((pide or instalando) and nueva == version):
		estado = AL_DIA
		return
	estado = PREPARANDO
	if not _se_puede_escribir(): _error("permiso")
	if _fin(): return
	_bajar(true)

func _version_valida(v) -> bool:
	return v is String and v.length() < 20 and RegEx.create_from_string("^\\d{1,9}(\\.\\d{1,9}){0,3}\\z").search(v) != null

func _huella_valida(h) -> bool: return h is String and RegEx.create_from_string("^[0-9a-f]{64}\\z").search(h) != null

static func mayor(a: String, b: String) -> bool:
	var x := a.split(".")
	var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var p := int(x[i]) if i < x.size() else 0
		var q := int(y[i]) if i < y.size() else 0
		if p != q: return p > q
	return false

func _se_puede_escribir() -> bool:
	if not DirAccess.dir_exists_absolute(carpeta + "paquetes") and DirAccess.make_dir_absolute(carpeta + "paquetes") != OK: return false
	for r: String in [carpeta + "prueba_escritura.tmp", _p("prueba_escritura.tmp")]:
		var f := FileAccess.open(r, FileAccess.WRITE)
		if f == null: return false
		f.store_8(1)
		f.close()
		if not _quitar(r): return false
	return true

## El manifiesto viene de fuera: nada se usa sin mirarlo. No trae rutas; los nombres de los archivos los forma este guion
func _manifiesto_valido(m: Dictionary) -> bool:
	if m.get("version") != nueva or not m.get("partes") is Array: return false
	var ident := RegEx.create_from_string("^[a-z0-9_]{1,40}\\z")
	var suelto := RegEx.create_from_string("^(?!(?i:con|nul|aux|prn|com\\d|lpt\\d)\\.)[A-Za-z0-9_-]{1,60}\\.(md|txt)\\z")
	var ids := {}
	var unicos := {}
	for p in m.partes:
		if not p is Dictionary or not p.get("id") is String or ident.search(p.id) == null or ids.has(p.id): return false
		ids[p.id] = true
		if not _version_valida(p.get("version")) or mayor(p.version, nueva): return false      # la publicación en la que salió
		if not p.get("tipo") in ["principal", "programa", "paquete", "suelto"] or not _huella_valida(p.get("sha256")) or not p.get("trozos") is Array: return false
		if p.tipo in ["principal", "programa"]:
			if unicos.has(p.tipo): return false
			unicos[p.tipo] = true
		if p.tipo == "suelto" and (not p.get("nombre") is String or suelto.search(p.nombre) == null): return false
		var n := 0
		# el nombre publicado también lo forma este guion: parte y huella
		var publicado := "%s/%s-%s.bin" % [p.version, p.id, String(p.sha256).left(12)]
		for t in p.trozos:
			if not t is Array or t.size() != 4 or not _huella_valida(t[0]): return false
			for i in range(1, 4):
				if not t[i] is float or t[i] < 0 or t[i] != floorf(t[i]) or t[i] > 1e12: return false
				t[i] = int(t[i])
			t.insert(2, publicado)      # queda: huella, tamaño, archivo publicado, sitio en él, tamaño comprimido
			if t[1] < 1 or t[1] > 1 << 26 or t[4] < 1 or t[4] > t[1]: return false
			n += t[1]
		if not p.get("tam") is float or p.tam != n or n < 1: return false
	return unicos.has("principal")

# ---------------------------------------------------------------- bajar

func _bajar(primera := false) -> void:
	if _otros(): _error("abierto")
	if _fin(): return
	_diarios.clear()
	_medias.clear()
	var gz := _texto(_de("%s/lista-%s.json.gz" % [nueva, String(_resumen.sha256).left(12)]), 1 << 26, "falta")
	if _fin(): return
	if _sha(gz) != _resumen.sha256: _error("danado")
	if _fin(): return
	var crudo := gz.decompress_dynamic(1 << 28, FileAccess.COMPRESSION_GZIP)
	var m := _json(crudo.get_string_from_utf8())
	if not _manifiesto_valido(m): _error("manifiesto")
	if _fin(): return

	# qué partes hacen falta
	var viejas: Array = []
	for f in DirAccess.get_files_at(carpeta + "paquetes"):      # normalmente una; otra, si se ha extraído encima el .zip de otra versión
		if f.begins_with("lista-") and f.ends_with(".json"): viejas.append_array(_json(FileAccess.get_file_as_string(_p(f))).get("partes", []))
	var tengo: Array = puestos().map(func(q: Dictionary) -> String: return q.id)
	var exe := OS.get_executable_path()
	var cambio := {"version": nueva, "principal": null, "programa": null, "sueltos": [], "paquetes": []}
	var misma: bool = instalando and nueva == version      # solo se completa la que hay
	if instalando: cambio.sin_anterior = true
	_sueltos = []
	var faltan: Array[Dictionary] = []
	for p in m.partes:
		if _parar: break
		var corta: String = String(p.sha256).left(12)
		if p.get("opcional", false) and not p.id in tengo and not p.id in _elegidos: continue
		match p.tipo:
			"paquete":
				p.archivo = "%s-%s.pck" % [p.id, corta]
				cambio.paquetes.append([p.archivo, int(p.tam)])
				if _tam(_p(p.archivo)) == int(p.tam) and (not instalando or _sano(p)): continue
			"principal":
				if misma and FileAccess.get_sha256(exe.get_basename() + ".pck") == p.sha256: continue
				p.archivo = "principal-%s.nuevo" % corta
				cambio.principal = {"archivo": p.archivo, "sha256": p.sha256}
			"programa":
				if misma: continue
				if _tam(exe) == int(p.tam) and FileAccess.get_sha256(exe) == p.sha256: continue
				p.archivo = "programa-%s.exe" % corta
				cambio.programa = {"archivo": p.archivo, "sha256": p.sha256}
			"suelto":
				if FileAccess.file_exists(carpeta + p.nombre) and FileAccess.get_sha256(carpeta + p.nombre) == p.sha256: continue
				p.archivo = "%s-%s.nuevo" % [p.id, corta]
				cambio.sueltos.append([p.archivo, p.nombre])
				_sueltos.append([p.archivo, p.nombre])
		if _tam(_p(p.archivo)) == int(p.tam) and FileAccess.get_sha256(_p(p.archivo)) == p.sha256: continue      # de un intento anterior
		faltan.append(p)
	if _fin(): return

	# restos de descargas de otra versión
	var utiles := {}
	for p in faltan: utiles[p.archivo] = true
	for f in DirAccess.get_files_at(carpeta + "paquetes"):
		if (f.ends_with(".parcial") or f.ends_with(".hecho")) and not utiles.has(f.get_basename()): DirAccess.remove_absolute(_p(f))

	# dónde está ya, en el disco, cada trozo de la versión instalada
	var sitios := {}
	for p in viejas:
		var r := ""
		match p.tipo:
			"paquete": r = _p("%s-%s.pck" % [p.id, String(p.sha256).left(12)])
			"principal": r = exe.get_basename() + ".pck"
			"programa": r = exe
			"suelto": r = carpeta + String(p.nombre).get_file()
		if r == "" or _tam(r) != int(p.tam): continue
		var o := 0
		for t in p.trozos:
			if not sitios.has(t[0]): sitios[t[0]] = [r, o]
			o += int(t[1])

	# reparto: ya hecho, se copia de aquí o se baja
	var copiar: Array = []
	var revisar: Array = []
	var pedir: Array = []
	var pedidos := {}
	var repetidos: Array = []
	var ocupa := 0
	for p in faltan:
		var r := _p(p.archivo) + ".parcial"
		ocupa += maxi(0, int(p.tam) - maxi(0, _tam(r)))
		var hechos := _leer_diario(r, p)
		var o := 0
		for i in p.trozos.size():
			var t: Array = p.trozos[i]
			var x := {"r": r, "i": i, "o": o, "t": t}
			o += t[1]
			if hechos.has(i): revisar.append(x)
			else: _repartir(x, sitios, copiar, pedir, pedidos, repetidos)
	libre = _libre()
	ocupara = ocupa + MARGEN
	por_bajar = 0
	for x in pedir: por_bajar += x.t[4]
	ya_estaba = 0
	for x in revisar: ya_estaba += x.t[4]
	if libre >= 0 and ocupara > libre: _error("espacio", [tamano(ocupara), tamano(libre)])
	if _fin(): return
	if primera and instalando and not _aceptado:      # nadie ha pedido aún la descarga: primero se dice lo que ocupa
		estado = HAY
		return
	if primera and por_bajar > float(conf.get("preguntar_desde_mb", 1000)) * 1e6 and revisar.is_empty():
		estado = HAY
		return

	# archivos del tamaño final, para escribir cada trozo en su sitio
	for p in faltan:
		var r := _p(p.archivo) + ".parcial"
		var f := _abrir(r, FileAccess.READ_WRITE if FileAccess.file_exists(r) else FileAccess.WRITE_READ)
		if f == null or (f.get_length() != int(p.tam) and f.resize(int(p.tam)) != OK): _error("escritura")
		_medias[r] = f
		if error != "" or _parar: break      # con el disco lleno, no seguir ocupandolo; y reservar gigas en un disco lento lleva un rato
		_diarios[r] = _abrir(r.get_basename() + ".hecho", FileAccess.READ_WRITE if FileAccess.file_exists(r.get_basename() + ".hecho") else FileAccess.WRITE)
		if _diarios[r] == null: _error("escritura")
		else: _diarios[r].seek_end()
	if not _fin():
		for l: Array in [revisar, copiar]:
			for x in l: total += x.t[1]
		# lo que un corte dejara a medio escribir se nota aquí y se vuelve a pedir
		_a_la_vez(revisar, func(x: Dictionary) -> void:
			if _sha(_leer(x.r, x.o, x.t[1])) == x.t[0]: _sumar(x.t[1])
			else:
				_m.lock()
				_repartir(x, sitios, copiar, pedir, pedidos, repetidos)
				_m.unlock())
		_a_la_vez(copiar, func(x: Dictionary) -> void:
			var s: Array = sitios[x.t[0]]
			var b := _leer(s[0], s[1], x.t[1])
			if _sha(b) == x.t[0]: _guardar(x, b)
			else:
				_m.lock()
				_repartir(x, {}, copiar, pedir, pedidos, repetidos)
				_m.unlock()
			_sumar(x.t[1]))
		_descargar(pedir)
		_a_la_vez(repetidos, func(x: Dictionary) -> void:
			var s: Dictionary = pedidos[x.t[0]]
			var b := _leer(s.r, s.o, x.t[1])
			if _sha(b) == x.t[0]: _guardar(x, b)
			else: _error("danado"))
	for r in _diarios:
		if _diarios[r]: _diarios[r].close()
	_diarios.clear()
	for r in _medias:
		if _medias[r]: _medias[r].close()
	_medias.clear()
	if _fin(): return
	_comprobar(faltan)
	if _fin(): return
	if not _guardar_texto("lista-%s.json" % nueva, crudo): _error("escritura")
	if _fin(): return
	_a_disco(faltan.map(func(p: Dictionary) -> String: return _p(p.archivo)) + [_p("lista-%s.json" % nueva)])
	if cambio.principal == null:      # la misma versión, ya completa
		if not _fin(): estado = LISTO
		return
	if not _guardar_json("cambio.json", cambio): _error("escritura")
	if _fin():
		DirAccess.remove_absolute(_p("cambio.json"))      # se canceló en el último instante
		return
	estado = LISTO

## Al reparar no basta con el tamaño: algo de lo puesto está mal y puede ser esto
func _sano(p: Dictionary) -> bool:
	if not _sanos.get(p.archivo, false): _sanos[p.archivo] = FileAccess.get_sha256(_p(p.archivo)) == p.sha256
	return _sanos[p.archivo]

func _repartir(x: Dictionary, sitios: Dictionary, copiar: Array, pedir: Array, pedidos: Dictionary, repetidos: Array) -> void:
	var h: String = x.t[0]
	if sitios.has(h): copiar.append(x)
	elif pedidos.has(h): repetidos.append(x)
	else:
		pedidos[h] = x
		pedir.append(x)

func _libre() -> int:
	if espacio_fingido >= 0: return espacio_fingido
	var d := DirAccess.open(carpeta + "paquetes")
	return d.get_space_left() if d else -1

## Qué trozos se dieron por escritos en un intento anterior
func _leer_diario(r: String, p: Dictionary) -> Dictionary:
	var l := {}
	if _tam(r) != int(p.tam): return l
	var f := FileAccess.open(r.get_basename() + ".hecho", FileAccess.READ)
	if f == null: return l
	for i in f.get_length() / 4:
		var k := f.get_32()
		if k < p.trozos.size(): l[k] = true
	return l

func _descargar(pedir: Array) -> void:
	if error != "" or _parar or pedir.is_empty(): return
	pedir.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t[3] < b.t[3] if a.t[2] == b.t[2] else a.t[2] < b.t[2])
	var tramos: Array = []
	por_bajar = 0
	for x in pedir:
		var u: Dictionary = tramos[-1] if tramos else {}
		por_bajar += x.t[4]
		if u and u.a == x.t[2] and x.t[3] >= u.fin and x.t[3] - u.fin <= HUECO and x.t[3] + x.t[4] - u.ini <= TRAMO:
			u.fin = x.t[3] + x.t[4]
			u.l.append(x)
		else: tramos.append({"a": x.t[2], "ini": x.t[3], "fin": x.t[3] + x.t[4], "l": [x]})
	hecho = 0
	total = 0
	for u in tramos: total += u.fin - u.ini
	estado = BAJANDO
	_a_la_vez(tramos, func(u: Dictionary, red: Red) -> void:
		for vez in 2:      # un tramo dañado se pide una vez más
			if _sin_tramos.has(_de(u.a)): return
			var k := [0, false]      # trozos ya mirados, y si alguno venía mal. Se guardan según llegan: si se cierra el juego, no se pierden
			red.avance = func(b: PackedByteArray) -> void:
				while k[0] < u.l.size():
					var x: Dictionary = u.l[k[0]]
					if x.t[3] + x.t[4] - u.ini > b.size(): return
					var q := b.slice(x.t[3] - u.ini, x.t[3] - u.ini + x.t[4])
					if x.t[4] < x.t[1]: q = q.decompress(x.t[1], FileAccess.COMPRESSION_DEFLATE)
					if q.size() == x.t[1] and _sha(q) == x.t[0]: _guardar(x, q)
					else: k[1] = true
					k[0] += 1
			red.traer(_de(u.a), u.ini, u.fin - u.ini, "falta")
			red.avance = Callable()
			if _sin_tramos.has(_de(u.a)): return
			if not k[1] or error != "" or _parar: return
			_sumar(u.ini - u.fin)
		_error("danado"), true)
	if _sin_tramos.is_empty() or error != "" or _parar: return
	# el sitio no admite pedir trozos de un archivo: se bajan enteras las partes que han cambiado
	var enteros := {}
	hecho = 0
	total = 0
	for x in pedir:
		if not _sin_tramos.has(_de(x.t[2])): continue
		if not enteros.has(x.t[2]): enteros[x.t[2]] = []
		enteros[x.t[2]].append(x)
	for k in enteros: total += enteros[k][-1].t[3] + enteros[k][-1].t[4]
	_a_la_vez(enteros.values(), func(l: Array, red: Red) -> void: red.entero(l), true)

func _comprobar(faltan: Array[Dictionary]) -> void:
	hecho = 0
	total = 0
	for p in faltan: total += int(p.tam)
	estado = COMPROBANDO
	_a_la_vez(faltan, func(p: Dictionary) -> void:
		var r := _p(p.archivo)
		var f := _abrir(r + ".parcial", FileAccess.READ)
		if f == null:
			_error("escritura")
			return
		var firma: String = {"principal": "GDPC", "programa": "MZ"}.get(p.tipo, "")      # que no se ponga en su sitio otra cosa
		var bien := f.get_buffer(firma.length()) == firma.to_ascii_buffer()
		f.seek(0)
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		while not _parar and f.get_position() < f.get_length():
			var b := f.get_buffer(1 << 22)
			if b.is_empty(): break
			h.update(b)
			_sumar(b.size())
		if _parar: return
		f.close()
		if h.finish().hex_encode() != p.sha256 or not bien:
			DirAccess.remove_absolute(r + ".hecho")
			_error("danado")
		elif not _mover(r + ".parcial", r): _error("escritura")
		else: _quitar(r + ".hecho"))

## Pide a Windows que lo escrito llegue de verdad al disco antes de dar el cambio por preparado: Godot no sabe hacerlo solo.
## Si no se puede, se espera a que Windows lo haga por su cuenta.
func _a_disco(l: Array) -> void:
	for n in range(0, l.size(), 20):
		var t := ""
		for r in l.slice(n, n + 20): t += "$f=[IO.File]::Open((Join-Path $env:ACTUALIZADOR_EN '%s'),'Open','ReadWrite','ReadWrite');$f.Flush($true);$f.Close();" % String(r).get_file()
		OS.set_environment("ACTUALIZADOR_EN", (carpeta + "paquetes").replace("/", "\\"))
		if OS.execute("powershell.exe", ["-NoProfile", "-NonInteractive", "-Command", "$ErrorActionPreference='Stop';" + t]) == 0: continue
		for i in 120:
			if _parar: return
			OS.delay_msec(100)
		return

func _a_la_vez(l: Array, f: Callable, con_red := false) -> void:
	if l.is_empty() or error != "" or _parar: return
	var sig := [0]
	var hilos: Array[Thread] = []
	var faena := func() -> void:
		var red := Red.new(self) if con_red else null
		while error == "" and not _parar:
			_m.lock()
			var i: int = sig[0]
			sig[0] += 1
			_m.unlock()
			if i >= l.size(): return
			if con_red: f.call(l[i], red)
			else: f.call(l[i])
	for i in mini(HILOS, l.size()):
		hilos.append(Thread.new())
		hilos[-1].start(faena)
	for h in hilos: h.wait_to_finish()

func _sumar(n: int) -> void:
	_m.lock()
	hecho += n
	_m.unlock()

func _leer(r: String, o: int, n: int) -> PackedByteArray:
	var f := _abrir(r, FileAccess.READ)
	if f == null: return PackedByteArray()
	f.seek(o)
	return f.get_buffer(n)

func _guardar(x: Dictionary, b: PackedByteArray) -> void:
	var f: FileAccess = _medias[x.r]
	_me.lock()
	f.seek(x.o)
	var bien := f.store_buffer(b)
	f.flush()
	bien = bien and f.get_error() == OK
	_me.unlock()
	if not bien:
		_error("escritura")
		return
	_m.lock()
	var d: FileAccess = _diarios[x.r]
	d.store_32(x.i)
	d.flush()
	_m.unlock()

func _guardar_texto(n: String, b: PackedByteArray) -> bool:
	var f := _abrir(_p(n + ".tmp"), FileAccess.WRITE)
	if f == null: return false
	f.store_buffer(b)
	f.close()
	# con el disco lleno el archivo queda vacío y Godot no lo dice: se relee
	return FileAccess.get_file_as_bytes(_p(n + ".tmp")) == b and _mover(_p(n + ".tmp"), _p(n))

func _guardar_json(n: String, d: Dictionary) -> bool: return _guardar_texto(n, JSON.stringify(d).to_utf8_buffer())

func _sha(b: PackedByteArray) -> String:
	if b.is_empty(): return ""
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode()

# ---------------------------------------------------------------- la red

## Solo https. La única excepción es el propio equipo (127.0.0.1) y con «ensayo» puesto, que preparar_version.py no deja publicar
func _segura(u: String) -> bool:
	return u.begins_with("https://") or (conf.get("ensayo", false) == true and u.begins_with("http://127.0.0.1:"))

func _texto(u: String, tope: int, si_404: String) -> PackedByteArray: return Red.new(self).traer(u, 0, -tope, si_404)

## Una conexión que se aprovecha de una petición a otra
class Red:
	var a
	var c := HTTPClient.new()
	var donde := ""
	var avance := Callable()        # si está, mira lo recibido cada vez que llega algo
	var sumidero := Callable()      # si está, se queda con lo recibido y dice cuánto se puede olvidar

	func _init(actualizador) -> void:
		a = actualizador
		c.read_chunk_size = 1 << 18

	## n > 0: ese tramo exacto; si no se consigue entero, devuelve lo que haya llegado. n < 0: el archivo entero, con ese tope
	func traer(url: String, ini: int, n: int, si_404: String) -> PackedByteArray:
		var clave := ""
		var b := PackedByteArray()
		var vez := 0
		var desde := Time.get_ticks_msec()
		while true:
			var habia := b.size()
			if n < 0: b.clear()
			clave = una(url, ini + b.size(), n - b.size() if n > 0 else n, si_404, b)
			if clave == "": return b
			if a._parar or not clave in ["sin_red", "servidor", "cortado"]: break
			if a.error != "": return b
			vez += 1
			if n < 0:
				if vez >= 2: break      # al buscar no se hace esperar tanto
			else:
				if b.size() > habia:      # mientras avance, no se rinde
					vez = 1
					desde = Time.get_ticks_msec()
				# las veces cuentan además del tiempo: si el ordenador se ha dormido, al despertar hay que darle ocasión de conectarse
				if vez > 5 and Time.get_ticks_msec() - desde > a.AGUANTE: break
				if vez > 1: a.cortada = true
			for i in mini(10 << (vez - 1), 100):      # 1, 2, 4, 8 y luego 10 s
				if a._parar or a.error != "": return b
				OS.delay_msec(100)
		if not clave in ["parado", "entero"]: a._error(clave)
		return b

	## Un archivo de principio a fin, guardando sobre la marcha los trozos que hacen falta (van por orden)
	func entero(l: Array) -> void:
		for vez in 2:
			var i := [0, 0]      # trozo que toca y sitio del archivo en que empieza lo que hay en b
			var mal := [false]
			sumidero = func(b: PackedByteArray) -> int:
				while i[0] < l.size():
					var x: Dictionary = l[i[0]]
					var de: int = x.t[3] - i[1]
					if de + x.t[4] > b.size():
						var fuera := clampi(de, 0, b.size())
						i[1] += fuera
						return fuera
					var q := b.slice(de, de + x.t[4])
					if x.t[4] < x.t[1]: q = q.decompress(x.t[1], FileAccess.COMPRESSION_DEFLATE)
					if q.size() == x.t[1] and a._sha(q) == x.t[0]: a._guardar(x, q)
					else: mal[0] = true
					i[0] += 1
				i[1] += b.size()
				return b.size()
			traer(a._de(l[0].t[2]), 0, -(1 << 33), "falta")
			sumidero = Callable()
			if a.error != "" or a._parar: return
			if not mal[0] and i[0] == l.size(): return
		a._error("danado")

	func una(url: String, ini: int, n: int, si_404: String, b: PackedByteArray) -> String:
		a._m.lock()
		var u: String = a._finales.get(url, url)
		a._m.unlock()
		var guardada := u != url
		for salto in 7:
			if not a._segura(u): return "direccion"
			var e := pedir(u, ini, n)
			if e != "": return e
			var k := c.get_response_code()
			if k in [301, 302, 303, 307, 308]:
				var l := cabecera("location")
				if l == "": return "servidor"
				if l.begins_with("/"): l = "/".join(u.split("/").slice(0, 3)) + l
				vaciar()
				u = l
				continue
			if guardada and k >= 400:      # las direcciones definitivas pueden caducar al rato
				cerrar()
				guardada = false
				u = url
				a._m.lock()
				a._finales.erase(url)
				a._m.unlock()
				continue
			if k == 404 or k == 410: cerrar(); return si_404
			if k == 403 or k == 429: cerrar(); return "limite"
			if n > 0 and k == 200:
				cerrar()
				a._m.lock()
				a._sin_tramos[url] = true
				a._m.unlock()
				return "entero"
			if k != (206 if n > 0 else 200): cerrar(); return "servidor"
			if n > 0 and not cabecera("content-range").begins_with("bytes %d-%d/" % [ini, ini + n - 1]): cerrar(); return "servidor"
			var error_cuerpo := cuerpo(n, b)
			if error_cuerpo == "" and n > 0 and u != url:
				a._m.lock()
				a._finales[url] = u
				a._m.unlock()
			return error_cuerpo
		return "servidor"

	func pedir(u: String, ini: int, n: int) -> String:
		var m := RegEx.create_from_string("^(https?)://([A-Za-z0-9.-]+)(?::(\\d+))?(/.*)$").search(u)
		if m == null: return "direccion"
		var sitio := m.get_string(1) + m.get_string(2) + m.get_string(3)
		var t := Time.get_ticks_msec()
		var nueva_conexion := donde != sitio or c.get_status() != HTTPClient.STATUS_CONNECTED
		if nueva_conexion:
			cerrar()
			var tls := m.get_string(1) == "https"
			var puerto := int(m.get_string(3)) if m.get_string(3) else (443 if tls else 80)
			if c.connect_to_host(m.get_string(2), puerto, TLSOptions.client() if tls else null) != OK: return "sin_red"
			while c.get_status() in [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING]:
				if a._parar: return "parado"
				if Time.get_ticks_msec() - t > a.ESPERA: cerrar(); return "sin_red"
				c.poll()
				OS.delay_msec(2)
			if c.get_status() != HTTPClient.STATUS_CONNECTED: cerrar(); return "sin_red"      # sin salida a internet, o un wifi que pide entrar antes en su página
			donde = sitio
		var cab := PackedStringArray(["User-Agent: actualizador", "Accept: */*"])
		if n > 0: cab.append("Range: bytes=%d-%d" % [ini, ini + n - 1])
		if c.request(HTTPClient.METHOD_GET, m.get_string(4), cab) != OK: cerrar(); return "cortado"
		a._m.lock()
		a.peticiones += 1
		a._m.unlock()
		t = Time.get_ticks_msec()
		while c.get_status() == HTTPClient.STATUS_REQUESTING:
			if a._parar: cerrar(); return "parado"
			if Time.get_ticks_msec() - t > a.ESPERA: cerrar(); return "servidor"
			c.poll()
			OS.delay_msec(1)
		if not c.has_response(): cerrar(); return "cortado"
		return ""

	func cabecera(k: String) -> String:
		var d := c.get_response_headers_as_dictionary()
		for x: String in d:
			if x.to_lower() == k: return String(d[x])
		return ""

	func cuerpo(n: int, b: PackedByteArray) -> String:
		var visto := Time.get_ticks_msec()
		var llegado := 0
		var mal := ""
		while c.get_status() == HTTPClient.STATUS_BODY:
			c.poll()
			var q := c.read_response_body_chunk()
			if a._parar: mal = "parado"; break
			if q.is_empty():
				if Time.get_ticks_msec() - visto > a.ESPERA: mal = "cortado"; break
				OS.delay_msec(1)
				continue
			visto = Time.get_ticks_msec()
			a.cortada = false
			llegado += q.size()
			if llegado > absi(n):
				mal = "servidor"
				break
			b.append_array(q)
			a._m.lock()
			a.bajado += q.size()
			if n > 0 or sumidero.is_valid(): a.hecho += q.size()
			a._m.unlock()
			if avance.is_valid(): avance.call(b)
			if sumidero.is_valid():
				var fuera: int = sumidero.call(b)
				if fuera > 0:
					var queda := b.slice(fuera)
					b.clear()
					b.append_array(queda)
		if mal == "" and ((n > 0 and llegado != n) or (n < 0 and c.get_response_body_length() > llegado)): mal = "cortado"
		if mal != "": cerrar()
		return mal

	func vaciar() -> void:
		while c.get_status() == HTTPClient.STATUS_BODY and c.get_response_body_length() < 65536:
			c.poll()
			if c.read_response_body_chunk().is_empty(): break
		if c.get_status() != HTTPClient.STATUS_CONNECTED: cerrar()

	func cerrar() -> void:
		c.close()
		donde = ""
