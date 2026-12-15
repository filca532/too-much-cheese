class_name Geometry
extends RefCounted

const P := preload("res://art/palette.gd")
static var paints: Dictionary[Color, ShaderMaterial] = {}

static func paint(color: Color) -> ShaderMaterial:
	if not paints.has(color):
		var mat := preload("res://art/matte.tres").duplicate() as ShaderMaterial
		var shade := color * Color(.72,.72,.77)
		if color == P.GRASS:
			shade = P.MEADOW
		elif color == P.CHEESE:
			shade = P.OCHRE
		mat.set_shader_parameter("base_color",color)
		mat.set_shader_parameter("shadow_color",shade)
		paints[color] = mat
	return paints[color]

static func piece(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint(color)
	parent.add_child(part)
	part.position = pos
	return part

static func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, solid: bool = false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part := piece(parent, mesh, pos, color)
	if solid:
		var shape := BoxShape3D.new()
		shape.size = size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		parent.add_child(collision)
		collision.position = pos
	return part
