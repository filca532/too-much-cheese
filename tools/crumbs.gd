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
			var scale_m: Vector3 = [Vector3(.009,.007,.01),Vector3(.014,.007,.068),Vector3(.051,.031,.042)][i]
			for j in points.size():
				var p := points[j]
				var wobble := 1.0 + 0.31*sin(p.dot(Vector3(5, 3, 7))+float(i)*2.1)
				points[j] = p*scale_m*wobble
			arrays[Mesh.ARRAY_VERTEX] = points
			var fragment := ArrayMesh.new()
			fragment.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			fragment.surface_set_material(0, material)
			fragments.append(fragment)
	mesh = fragments.pick_random()
	var fade := Curve.new()
	fade.add_point(Vector2(0,1))
	fade.add_point(Vector2(.55,.94))
	fade.add_point(Vector2(1,0))
	scale_amount_curve = fade

func fire(origin: Vector3, material: Material, shape: int, count: int, strength: float) -> void:
	global_position = origin
	mesh = fragments[shape]
	material_override = material
	amount = count
	lifetime = .32 if shape == 0 else .44
	initial_velocity_min = strength*.5
	initial_velocity_max = strength*1.65
	gravity = Vector3.DOWN*(3 if shape == 0 else 8)
	restart()
	emitting = true
