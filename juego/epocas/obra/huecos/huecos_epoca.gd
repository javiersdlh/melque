class_name HuecosEpoca
extends Node3D
## Lo que el equipo «huecos» pone y quita en el escaneo de cada época. Uso:
##   var h := HuecosEpoca.new(); add_child(h)
##   h.montar(escaneo, "a770", mats_melque, "res://.../huecos/", MaterialesEpoca)
## `escaneo` es un EscaneoEpocas ya montado; `mats_melque`, los cinco ShaderMaterial de sus páginas.
## Llamar después de escaneo.poner(...). `retirar()` lo deja como estaba.

var _e: Node3D
var _tapados: Array[Node3D] = []

static func etiquetas(epoca: String, carpeta: String) -> Array:
	return _datos(epoca, carpeta).etiquetas.map(func(x: float) -> int: return int(x))

static func _datos(epoca: String, carpeta: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(carpeta + "ocultar.json")).epocas[epoca]

func montar(escaneo: Node3D, epoca: String, mats: Array, carpeta: String, materiales_epoca: GDScript) -> void:
	_e = escaneo
	var d := _datos(epoca, carpeta)
	# mallas del escaneo que se cambian por su copia recortada
	for g: MeshInstance3D in escaneo.find_children("*", "MeshInstance3D", true, false):
		var n := String(g.name)
		if n in d.mallas or d.tapas.any(func(t: String) -> bool: return n.begins_with(t)):
			if g.visible:
				g.visible = false
				_tapados.append(g)
	escaneo.formas[0].set_deferred("disabled", true)
	for n in escaneo.formas_tapa:
		for i in escaneo.formas_tapa[n].size():
			var t := String(escaneo.tapas[n][i].name)
			if d.tapas.any(func(x: String) -> bool: return t.begins_with(x)):
				escaneo.formas_tapa[n][i].set_deferred("disabled", true)
	for a in ["silleria", "cubiertas", "suelos", "carpinteria"]:
		var s: Node3D = load("%s%s_%s.glb" % [carpeta, a, epoca]).instantiate()
		s.name = a
		add_child(s)
		if a == "silleria":
			for g: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
				for k in g.mesh.get_surface_count():
					g.set_surface_override_material(k, mats[int(g.mesh.surface_get_material(k).resource_name.get_slice("_", 1))])
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
				g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		else:
			materiales_epoca.aplicar(s)
	var cuerpo := StaticBody3D.new()
	cuerpo.name = "ColisionHuecos"
	add_child(cuerpo)
	var c: Node3D = load("%scolision_%s.glb" % [carpeta, epoca]).instantiate()
	for g: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		var f := ConcavePolygonShape3D.new()
		f.set_faces(g.mesh.get_faces())
		f.backface_collision = true
		var q := CollisionShape3D.new()
		q.shape = f
		cuerpo.add_child(q)
	c.free()

func retirar() -> void:
	for g in _tapados: g.visible = true
	_tapados.clear()
	if _e: _e.formas[0].set_deferred("disabled", false)
	for h in get_children(): h.queue_free()
