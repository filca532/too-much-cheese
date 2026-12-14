class_name CheeseChunk
extends MeshInstance3D

var collider := CollisionShape3D.new()

func setup(body: StaticBody3D, skin: Material) -> void:
	body.add_child(self)
	body.add_child(collider)
	material_override = skin

func rebuild(v: CheeseVolume, chunk: Vector3i) -> void:
	var start := chunk * CheeseVolume.SIDE
	var end := (start + Vector3i.ONE * CheeseVolume.SIDE).min(v.size)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for z in range(start.z, end.z):
		for y in range(start.y, end.y):
			for x in range(start.x, end.x):
				var p := Vector3i(x, y, z)
				if not v.solid(p):
					continue
				for dir in CheeseVolume.DIRS:
					if v.solid(p + dir):
						continue
					var n := Vector3(dir)
					var a := Vector3.RIGHT if dir.x == 0 else Vector3.UP
					var b := a.cross(n)
					var c := Vector3(p) + (Vector3.ONE + n - a - b) * 0.5
					var i := vertices.size()
					vertices.append_array(PackedVector3Array([c*v.step, (c+a)*v.step, (c+a+b)*v.step, (c+b)*v.step]))
					normals.append_array(PackedVector3Array([n,n,n,n]))
					indices.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))
	if vertices.is_empty():
		mesh = null
		collider.shape = null
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = surface
	collider.shape = surface.create_trimesh_shape()
