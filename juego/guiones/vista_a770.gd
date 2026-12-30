extends Node
## Hacia 770: la vista se hace a la oscuridad y a la sombra nadie se vuelve azul marino. Solo toca la exposición, una luz floja
## que alumbra a las personas y no a los muros, y el color de la luz de la sombra. Lo pone epocas.gd y se va con la época.

const YO := 2                         # capas: el protagonista y la gente
const GENTE := 1 << 4
const LUNA := Color(0.80, 0.88, 1.0)
const TIERRA := Color(1.0, 0.86, 0.68)      # la tierra al sol devuelve luz cálida: compensa el azul del cielo a la sombra
## sensibilidad máxima y brillo buscado: de noche fuera, de noche bajo techo y sin luz en la mano, de día bajo techo
const NOCHE_FUERA := [15000.0, 0.25]
const NOCHE_DENTRO := [60000.0, 0.5]
const DIA_DENTRO := [2600.0, 0.36]
const RELLENO_DIA := 0.60
const RELLENO_NOCHE := 0.022
const SOMBRA := Color(1.0, 0.90, 0.76)      # de día, parte de la luz de la sombra viene del suelo claro y no del cielo
const DEL_CIELO := 0.55

var mundo
var relleno := OmniLight3D.new()
var techo := 0.0
var _hay := false
var _t := 0.0

func _ready() -> void:
	name = "VistaA770"
	process_priority = 6                # después de epocas.gd y del protagonista
	relleno.omni_range = 34.0
	relleno.omni_attenuation = 0.25
	relleno.light_specular = 0.0
	relleno.light_size = 0.5
	relleno.light_cull_mask = YO | GENTE
	relleno.shadow_enabled = false
	add_child(relleno)

func _exit_tree() -> void:
	mundo.entorno.ambient_light_sky_contribution = 1.0
	mundo.entorno.ambient_light_color = Color.BLACK

func _process(dt: float) -> void:
	if mundo.epocas.actual != "a770": return
	_t -= dt
	var p: Vector3 = mundo.jugador.global_position + Vector3.UP * 1.7
	if _t <= 0.0:
		_t = 0.2
		_hay = not mundo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.UP * 14.0, 1)).is_empty()
	var noche: bool = mundo.hora_puesta == 2
	var a_mano: bool = noche and mundo.linterna.visible      # con el candil en la mano, como siempre
	techo = move_toward(techo, 1.0 if _hay and not a_mano else 0.0, dt * 0.8)
	var a: CameraAttributes = mundo.atributos
	var f: Array = [6000.0, 0.25] if a_mano else (NOCHE_FUERA if noche else [900.0, 0.36])
	var d: Array = NOCHE_DENTRO if noche else DIA_DENTRO
	a.auto_exposure_max_sensitivity = lerpf(f[0], d[0], techo)
	a.auto_exposure_scale = lerpf(f[1], d[1], techo)
	var e: Environment = mundo.entorno
	e.ambient_light_color = SOMBRA
	e.ambient_light_sky_contribution = 1.0 if noche else DEL_CIELO
	var c: Transform3D = mundo.jugador.camara.global_transform
	relleno.global_position = c.origin + Vector3.UP * 1.2 + c.basis.x * 0.8
	relleno.light_color = LUNA if noche else TIERRA
	relleno.light_energy = (RELLENO_NOCHE if noche else RELLENO_DIA) * (1.0 - 0.75 * techo)
