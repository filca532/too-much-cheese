class_name CheeseChunk
extends MeshInstance3D

var collider := CollisionShape3D.new()

func setup(body: StaticBody3D, skin: Material) -> void:
	body.add_child(self)
	body.add_child(collider)
	material_override = skin

func apply(surface: CheeseSurface) -> void:
	if surface.indices.is_empty():
		mesh = null
		collider.shape = null
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = surface.vertices
	arrays[Mesh.ARRAY_NORMAL] = surface.normals
	arrays[Mesh.ARRAY_INDEX] = surface.indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = result
	collider.shape = result.create_trimesh_shape()
