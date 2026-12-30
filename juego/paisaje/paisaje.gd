extends Node3D
## Paisaje de Santa Maria de Melque. Instanciar en el origen, sin girar ni escalar.
## Consultas: altura(x, z), tipo_suelo(posicion), normal(x, z), dentro_de_limites(posicion).

const TIPOS := ["hierba", "tierra", "camino", "roca", "plaza", "asfalto"]
## Posicion (x, z) en el juego de las cinco presas; precision en metros en w. Ver USO.md
const PRESAS := {
	"Melque I": Vector3(180, -214, 10), "Melque II": Vector3(48, -126, 10), "Melque III": Vector3(-56, -249, 60), "Melque IV": Vector3(-99, -1, 8), "Melque V": Vector3(-149, -127, 30)}
## Contorno transitable recomendado (x, z)
const LIMITE: PackedVector2Array = [Vector2(-113.6, -8.3), Vector2(-83.9, -19.6), Vector2(-86.3, -49.3), Vector2(-85.5, -77.8), Vector2(-79.2, -111.2), Vector2(-57.5, -138.4), Vector2(-15.3, -153.7), Vector2(36.0, -147.3), Vector2(80.7, -186.8), Vector2(120.9, -170.5), Vector2(118.8, -103.1), Vector2(103.1, -37.5), Vector2(98.0, 10.7), Vector2(121.4, 41.8), Vector2(132.5, 67.8), Vector2(122.5, 92.5), Vector2(87.7, 125.2), Vector2(50.0, 120.8), Vector2(12.3, 98.3), Vector2(-13.7, 91.4), Vector2(-27.8, 64.2), Vector2(-46.3, 38.7), Vector2(-72.2, 13.9)]

@export var limite_activo := true: ## muro invisible en el contorno recomendado
	set(v): limite_activo = v; _aplicar()
@export_range(0.0, 1.5) var distancia_hierba := 1.0: ## 0 = sin hierba; 1 = 60 m, cada vez mas rala desde los 13 m
	set(v): distancia_hierba = v; _aplicar()
@export_range(0.4, 2.0) var calidad_arboles := 1.0: ## escala las distancias de detalle de arboles y rocas y las de sus sombras
	set(v): calidad_arboles = v; _aplicar()
@export_range(0.2, 1.5) var detalle_suelo := 1.0: ## escala las distancias de las texturas de cerca del terreno
	set(v): detalle_suelo = v; _aplicar()
var _alt: PackedFloat32Array
var _sue: PackedByteArray

func _ready() -> void:
	_cargar(); _aplicar()

func _cargar() -> void:
	if _alt.is_empty():
		var d: Resource = load("res://paisaje/mallas/consulta.res")
		_alt = d.get_meta("alturas"); _sue = d.get_meta("suelos")

## Cota del terreno (sin la parcela del escaneo ni edificios). Valida en +-256 m; fuera devuelve NAN.
func altura(x: float, z: float) -> float:
	_cargar()
	var u := x + 256.0; var v := z + 256.0
	if u < 0.0 or v < 0.0 or u >= 512.0 or v >= 512.0: return NAN
	var i := int(u); var j := int(v); var a := u - i; var b := v - j; var k := j * 513 + i
	return lerpf(lerpf(_alt[k], _alt[k + 1], a), lerpf(_alt[k + 513], _alt[k + 514], a), b)

func normal(x: float, z: float) -> Vector3:
	return Vector3(altura(x - 0.5, z) - altura(x + 0.5, z), 1.0, altura(x, z - 0.5) - altura(x, z + 0.5)).normalized()

const PISADA := {"camino": "grava", "roca": "piedra", "plaza": "piedra", "asfalto": "piedra"}
## Para el sonido de pasos: "hierba", "tierra", "grava" o "piedra"
func tipo_suelo(p: Vector3) -> String:
	var t := suelo_detallado(p); return PISADA.get(t, t)

## 0 baja, 1 media, 2 alta
func poner_calidad(n: int) -> void:
	n = clampi(n, 0, 2); distancia_hierba = [0.4, 0.7, 1.0][n]; calidad_arboles = [0.5, 0.75, 1.0][n]; detalle_suelo = [0.4, 0.7, 1.0][n]

## "hierba", "tierra", "camino" (grava), "roca", "plaza" (pavimento) o "asfalto". Dentro de la parcela del escaneo devuelve "plaza".
func suelo_detallado(p: Vector3) -> String:
	_cargar()
	var i := int((p.x + 256.0) * 2.0); var j := int((p.z + 256.0) * 2.0)
	if i < 0 or j < 0 or i >= 1024 or j >= 1024: return "hierba"
	return TIPOS[_sue[j * 1024 + i]]

func dentro_de_limites(p: Vector3) -> bool:
	return Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), LIMITE)

func _aplicar() -> void:
	if not is_inside_tree(): return
	var l := get_node_or_null("Colision/Limite") as StaticBody3D
	if l: l.process_mode = Node.PROCESS_MODE_INHERIT if limite_activo else Node.PROCESS_MODE_DISABLED; l.collision_layer = 1 if limite_activo else 0
	var h := get_node_or_null("Vegetacion/Hierba")
	if h:
		h.visible = distancia_hierba > 0.0
		for n: GeometryInstance3D in h.get_children(): _rango(n, distancia_hierba)
	for g in ["Vegetacion/Arboles", "Vegetacion/Lejanos", "Vegetacion/Rocas"]:
		var q := get_node_or_null(g)
		if q:
			for n: GeometryInstance3D in q.get_children(): _rango(n, calidad_arboles)
	var t := get_node_or_null("Terreno")
	if t and t.get_child_count() > 0:
		var m := (t.get_child(0) as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
		m.set_shader_parameter("alcance_detalle", 70.0 * detalle_suelo); m.set_shader_parameter("alcance_relieve", 34.0 * detalle_suelo)

var _hechos := {}
## Metadato "rango" = (a, b, c, d): el nodo se dibuja de a*k+b a c*k+d metros (c = 0: sin limite)
func _rango(n: GeometryInstance3D, k: float) -> void:
	var r: PackedFloat32Array = n.get_meta("rango", PackedFloat32Array())
	if r.size() < 4: return
	n.visibility_range_begin = maxf(r[0] * k + r[1], 0.0)
	n.visibility_range_end = r[2] * k + r[3] if r[2] > 0.0 else 0.0
	var m := (n as MultiMeshInstance3D).multimesh.mesh
	for s in m.get_surface_count():
		var t := m.surface_get_material(s) as ShaderMaterial
		if t == null or _hechos.get(t, -1.0) == k: continue
		_hechos[t] = k; t.set_shader_parameter("k", k)