class_name MaterialesEpoca
extends RefCounted
## Biblioteca de materiales de las épocas. El nombre del material del GLB decide el aspecto.
##   MaterialesEpoca.aplicar(nodo)          pone a cada superficie el material de su nombre
##   MaterialesEpoca.material("teja")       un material suelto (compartido: no cambiarlo; duplicar)
##   MaterialesEpoca.con_luz("cal", tex)    copia con la luz calculada en UV2
## Proyección triplanar de mundo, sin UV. Si la malla trae UV en metros (V a lo largo de la fibra), se usan: madera y tela.
## `mamposteria_cal` y `mamposteria_seca` dibujan el muro en la textura: son para caras lisas y lejanas. De cerca,
## piedras de geometría con `granito_viejo` y mortero `cal_vieja` o `revoco_barro`, como hace sillares.py.
## `teja` es para tejas de geometría; `teja_lejos`, para faldones lisos lejanos.

const SH := preload("obra_epoca.gdshader")
const SH2 := preload("obra_epoca_dos_caras.gdshader")
const TEJA_LEJOS := preload("teja_lejos.gdshader")
const AGUA := preload("agua_epoca.gdshader")
const LLAMA := preload("llama.gdshader")

## t textura, n normal (si es otra), c color sRGB, e repeticiones por metro, r relieve, k contraste, cr croma,
## g grano de granito, m manchas, cm color de mancha, b briznas, ru rugosidad, br brillo, me metal, tr traslúcido (dos caras)
const TABLA := {
	"granito_sillar": {"t": "piedra", "c": "bfad8f", "e": 0.43, "r": 0.60, "k": 0.60, "g": 0.55, "m": 0.30, "cm": "857660", "ru": 0.90, "br": 0.06, "en": 1.9},
	"granito_viejo": {"t": "piedra", "c": "ae9d81", "e": 0.43, "r": 0.75, "k": 0.60, "g": 0.55, "m": 0.55, "ru": 0.92, "br": 0.05, "en": 1.9},
	"granito_oscuro": {"t": "piedra", "c": "958870", "e": 0.43, "r": 0.85, "k": 0.70, "g": 0.55, "m": 0.60, "ru": 0.93, "br": 0.05, "en": 1.9},
	"mamposteria_cal": {"t": "muro", "c": "a89a82", "e": 0.42, "r": 0.7, "cr": 0.5, "g": 0.3, "m": 0.15},
	"mamposteria_seca": {"t": "muro", "c": "918570", "e": 0.42, "r": 1.0, "cr": 0.35, "k": 1.25, "g": 0.3, "m": 0.5},
	"teja": {"t": "barro", "c": "a8765a", "e": 1.3, "r": 0.5, "k": 0.9, "cr": 0.6, "g": 0.25, "m": 0.75, "cm": "817866", "ru": 0.93},
	"adobe": {"t": "revoco", "c": "927f63", "e": 0.8, "r": 1.0, "k": 0.8, "b": 0.35, "m": 0.15},
	"revoco_barro": {"t": "revoco", "c": "9b8261", "e": 0.42, "r": 1.0, "k": 0.8, "b": 0.22, "m": 0.25, "cm": "7d6a52"},
	"cal": {"t": "revoco", "c": "c9c3b4", "e": 0.45, "r": 0.5, "k": 0.35, "cr": 0.35, "m": 0.10},
	"cal_vieja": {"t": "revoco", "c": "bcae94", "e": 0.45, "r": 0.6, "k": 0.55, "cr": 0.5, "g": 0.15, "m": 0.60, "cm": "75695a"},
	"madera": {"t": "roble", "c": "795a3c", "e": 0.8, "r": 0.8, "k": 1.1, "cr": 0.7, "m": 0.15, "cm": "4a3828", "ru": 0.78, "br": 0.3},
	"madera_gris": {"t": "madera_vieja", "c": "7d756a", "e": 0.7, "r": 1.0, "cr": 0.6, "ru": 0.9, "br": 0.15},
	"suelo_rojizo": {"t": "signinum", "c": "86695b", "e": 0.62, "r": 0.35, "k": 0.85, "m": 0.30, "cm": "6d4a3a", "ru": 0.50, "br": 0.35},
	"roca_suelo": {"t": "piedra", "n": "roca", "c": "a5987f", "e": 0.40, "en": 0.45, "r": 0.8, "k": 0.7, "g": 0.55, "m": 0.35, "ru": 0.85, "br": 0.1},
	"tierra": {"t": "tierra", "c": "9b8263", "e": 0.45, "r": 1.0, "cr": 0.6, "k": 0.9},
	"tierra_paja": {"t": "tierra", "c": "88724f", "e": 0.45, "r": 1.0, "cr": 0.6, "k": 0.9, "b": 0.85},
	"marmol": {"t": "revoco", "n": "piedra", "c": "ada088", "e": 0.7, "en": 1.4, "r": 0.18, "k": 0.16, "cr": 0.3, "g": 0.07, "m": 0.38, "cm": "a08a62", "ru": 0.42, "br": 0.4},
	"estuco": {"t": "revoco", "c": "d2cab8", "e": 0.9, "r": 0.35, "k": 0.25, "cr": 0.4, "m": 0.18, "cm": "9c8f77"},
	"hierro": {"t": "oxido", "c": "4c4038", "e": 1.6, "r": 0.8, "k": 0.9, "cr": 0.7, "ru": 0.72, "br": 0.45, "me": 0.35},
	"paja": {"t": "paja", "c": "a98f58", "e": 0.9, "r": 1.2, "cr": 0.2, "k": 0.7, "b": 1.0},
	"tela_cruda": {"t": "lino", "c": "b5a78c", "e": 2.6, "r": 1.0, "cr": 0.0, "k": 0.9, "m": 0.10, "tr": 0.25},
	"tela_color": {"t": "lino", "c": "ffffff", "e": 2.6, "r": 1.0, "cr": 0.0, "k": 0.9, "tr": 0.2},
	"ramaje": {"t": "paja", "c": "6b5a40", "e": 0.6, "r": 1.4, "cr": 0.4, "k": 1.2},
	"barro_cocido": {"t": "barro", "c": "a86d4b", "e": 1.6, "r": 0.4, "k": 0.6, "cr": 0.5, "g": 0.12, "ru": 0.8, "br": 0.25},
	"bronce": {"t": "oxido", "c": "8c6a3a", "e": 2.2, "r": 0.35, "k": 0.6, "cr": 0.3, "ru": 0.45, "br": 0.5, "me": 0.8},
	"cuero": {"t": "cuero", "c": "644630", "e": 1.6, "r": 1.0, "cr": 0.5, "ru": 0.68, "br": 0.35},
}
const NOMBRES_APARTE := ["agua", "llama", "teja_lejos"]

static var _hechos := {}
static var _tex := {}

static func nombres() -> Array:
	return TABLA.keys() + NOMBRES_APARTE

static func _textura(n: String) -> Texture2D:
	if not _tex.has(n):
		var base := SH.resource_path.get_base_dir() + "/texturas/"
		_tex[n] = load(base + n)
	return _tex[n]

static func material(nombre: String) -> Material:
	# Blender añade .001 a los nombres repetidos
	var k := nombre.get_slice(".", 0)
	if not _hechos.has(k):
		_hechos[k] = _hacer(k)
	return _hechos[k]

static func _hacer(k: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = k
	match k:
		"agua":
			m.shader = AGUA
			m.set_shader_parameter("normal_tex", _textura("revoco_n.jpg"))
			return m
		"llama":
			m.shader = LLAMA
			return m
		"teja_lejos":
			m.shader = TEJA_LEJOS
			m.set_shader_parameter("ruido_tex", _textura("piedra_c.jpg"))
			return m
	if not TABLA.has(k):
		push_warning("Material de época desconocido: %s" % k)
	var d: Dictionary = TABLA.get(k, {"t": "revoco", "c": "ff00ff"})
	m.shader = SH2 if d.has("tr") else SH
	m.set_shader_parameter("color_tex", _textura(d.t + "_c.jpg"))
	m.set_shader_parameter("normal_tex", _textura(d.get("n", d.t) + "_n.jpg"))
	m.set_shader_parameter("grano_tex", _textura("granito_c.jpg"))
	m.set_shader_parameter("mancha_tex", _textura("piedra_c.jpg"))
	m.set_shader_parameter("briznas_tex", _textura("briznas.png"))
	m.set_shader_parameter("tinte", Color(String(d.c)))
	m.set_shader_parameter("color_mancha", Color(String(d.get("cm", "6f6a5c"))))
	for p in [["escala", "e", 0.5], ["relieve", "r", 1.0], ["contraste", "k", 1.0], ["croma", "cr", 1.0], ["grano", "g", 0.0], ["manchas", "m", 0.0],
			["briznas", "b", 0.0], ["rugosidad", "ru", 0.92], ["brillo", "br", 0.1], ["metal", "me", 0.0], ["traslucido", "tr", 0.0]]:
		m.set_shader_parameter(p[0], d.get(p[1], p[2]))
	m.set_shader_parameter("escala_normal", d.get("en", d.get("e", 0.5)))
	return m

## Recorre el nodo y pone los materiales por nombre. Devuelve los nombres que no conoce.
static func aplicar(nodo: Node) -> Array:
	var raros := []
	var l := nodo.find_children("*", "MeshInstance3D", true, false)
	if nodo is MeshInstance3D: l.append(nodo)
	for g: MeshInstance3D in l:
		if g.mesh == null: continue
		for s in g.mesh.get_surface_count():
			var a := g.mesh.surface_get_material(s)
			var n := (a.resource_name if a else "").get_slice(".", 0)
			if not (n in TABLA or n in NOMBRES_APARTE):
				raros.append(n)
				continue
			g.set_surface_override_material(s, material(n))
			if n == "llama": g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return raros

static func con_luz(nombre: String, luz: Texture2D, fuerza := 1.0) -> ShaderMaterial:
	var m: ShaderMaterial = material(nombre).duplicate()
	m.set_shader_parameter("luz_tex", luz)
	m.set_shader_parameter("con_luz_uv", 1.0)     # LUZ-EPOCAS
	m.set_shader_parameter("fuerza_luz", fuerza)
	return m
