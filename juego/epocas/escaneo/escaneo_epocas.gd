class_name EscaneoEpocas
extends Node3D
## Escaneo dividido por elementos. Ocultar uno apaga su malla y su colision y pone la tapa del hueco.
## Uso:  var e := EscaneoEpocas.new(); add_child(e); e.montar(materiales); e.poner(EscaneoEpocas.MODERNO)
## `materiales`: los cinco ShaderMaterial (paginas 0 a 4) que ya monta principal.gd. Sustituye a melque.glb y melque_colision.glb.

enum { ORIGINAL, TORRE, TORRE_CUBIERTA, BARANDILLAS, REJAS, TARIMA, LUCES, PUERTAS_CHAPAS, MURETES, ACERA_RAMPA, ANEXO_NORTE,
	CIMIENTOS_PORTICO, CIMIENTOS_MURALLA, HABITACION_SUR, TEJAS, SOLADO_INTERIOR, SUELO_PARCELA, EXTERIOR, MURO_OESTE, PIEDRAS_SUELTAS, ALTAR_CAPILLA_NORTE, POZO, SUELO_ANEXO }
## Lo que se puso en las restauraciones o para la visita
const MODERNO := [BARANDILLAS, REJAS, TARIMA, LUCES, PUERTAS_CHAPAS, MURETES, ACERA_RAMPA, SOLADO_INTERIOR]
## Tapa -> elementos: aparece si falta alguno de ellos. Los de un mismo grupo hay que ocultarlos juntos.
const TAPAS := {"t01": [TORRE], "t05": [TARIMA], "t07": [PUERTAS_CHAPAS], "t09": [ACERA_RAMPA], "t10": [ANEXO_NORTE], "t11": [CIMIENTOS_PORTICO, CIMIENTOS_MURALLA],
	"t08": [MURETES, ACERA_RAMPA, ANEXO_NORTE, CIMIENTOS_PORTICO, CIMIENTOS_MURALLA, HABITACION_SUR, MURO_OESTE, PIEDRAS_SUELTAS, SUELO_PARCELA]}
const GRUPOS := [[TORRE, TORRE_CUBIERTA], [TARIMA, SOLADO_INTERIOR, LUCES], [MURETES, BARANDILLAS], [ANEXO_NORTE, SUELO_ANEXO]]

var mallas := {}
var formas := {}
var tapas := {}
var formas_tapa := {}
var material_tapa := ShaderMaterial.new()

func _forma(m: Mesh) -> CollisionShape3D:
	var f := ConcavePolygonShape3D.new()
	f.set_faces(m.get_faces())
	f.backface_collision = true
	var c := CollisionShape3D.new()
	c.shape = f
	return c

func montar(materiales: Array[ShaderMaterial], carpeta := "res://modelos/") -> void:
	var e: Node3D = load(carpeta + "melque_epocas.glb").instantiate()
	add_child(e)
	for g: MeshInstance3D in e.find_children("*", "MeshInstance3D", true, false):
		var n := int(String(g.name).substr(1, 2))
		for s in g.mesh.get_surface_count():
			g.set_surface_override_material(s, materiales[int(g.mesh.surface_get_material(s).resource_name.get_slice("_", 1))])
		g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if not mallas.has(n): mallas[n] = []
		mallas[n].append(g)
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "ColisionIglesia"
	add_child(cuerpo)
	var c: Node3D = load(carpeta + "colision_epocas.glb").instantiate()
	for g: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		var f := _forma(g.mesh)
		formas[int(String(g.name).substr(1, 2))] = f
		cuerpo.add_child(f)
	c.free()
	material_tapa.shader = load(carpeta + "tapas.gdshader")
	for k in ["piedra_color", "piedra_normal"]: material_tapa.set_shader_parameter(k, load("res://texturas/detalle/%s.jpg" % k))
	var t: Node3D = load(carpeta + "tapas.glb").instantiate()
	add_child(t)
	for g: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
		var n := String(g.name).substr(0, 3)
		g.material_override = material_tapa
		g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		g.visible = false
		var f := _forma(g.mesh)
		f.disabled = true
		cuerpo.add_child(f)
		if not tapas.has(n): tapas[n] = []; formas_tapa[n] = []
		tapas[n].append(g)
		formas_tapa[n].append(f)

func poner(ocultos: Array, con_tapas := true) -> void:
	var o := {}
	for n in ocultos: o[n] = true
	for g in GRUPOS:
		if o.has(g[0]):
			for n in g: o[n] = true
	for n in mallas:
		for g in mallas[n]: g.visible = not o.has(n)
	for n in formas: formas[n].set_deferred("disabled", o.has(n))
	for t in TAPAS:
		var si: bool = con_tapas and TAPAS[t].any(func(n: int) -> bool: return o.has(n)) and not (t == "t09" and o.has(ANEXO_NORTE))
		for g in tapas.get(t, []): g.visible = si
		for f in formas_tapa.get(t, []): f.set_deferred("disabled", not si)

func poner_hora(i: int) -> void:
	material_tapa.set_shader_parameter("hora", i)
