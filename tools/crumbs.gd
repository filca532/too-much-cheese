extends CPUParticles3D

static var fragments: Array[ArrayMesh] = []

func _ready() -> void:
	if fragments.is_empty():
		var material := Geometry.paint(Geometry.P.CHEESE)
		for i in 3:
			var sphere := SphereMesh.new()
			sphere.radial_segments = 7
			sphere.rings = 3
			var arrays := sphere.get_mesh_arrays()
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var scale_m := Vector3(0.042, 0.016+i*0.003, 0.052-i*0.006)
			for j in points.size():
				var p := points[j]
				var wobble := 1.0 + 0.16*sin(p.dot(Vector3(5, 3, 7))+float(i)*2.1)
				points[j] = p*scale_m*wobble
			arrays[Mesh.ARRAY_VERTEX] = points
			var fragment := ArrayMesh.new()
			fragment.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			fragment.surface_set_material(0, material)
			fragments.append(fragment)
	mesh = fragments.pick_random()
	# Three short cream strokes expand with the burst.
	var marks := Node3D.new()
	add_child(marks)
	for i in 3:
		var ray := Node3D.new()
		marks.add_child(ray)
		ray.rotation.z = (i-1)*.92
		var stroke := Geometry.box(ray, Vector3.UP*.105, Vector3(.009,.058,.009), Geometry.P.CLOUD)
		stroke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marks.scale = Vector3.ONE*.2
	var tween := create_tween()
	tween.tween_property(marks,"scale",Vector3.ONE,.085)
	tween.tween_callback(marks.hide)
