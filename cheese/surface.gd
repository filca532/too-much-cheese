class_name CheeseSurface
extends RefCounted

const EDGES := [0, 1, 2, 3, 4, 5, 6, 7, 0, 2, 1, 3, 4, 6, 5, 7, 0, 4, 1, 5, 2, 6, 3, 7]
const CORNERS := [Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3(1, 1, 0),
	Vector3.BACK, Vector3(1, 0, 1), Vector3(0, 1, 1), Vector3.ONE]

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var indices := PackedInt32Array()
var _ids := PackedInt32Array()

# Surface Nets. Each mixed cell gets the centroid of its interpolated crossings.
# Only the chunk owning the low endpoint of a crossing emits its quad.
func build(snapshot: Dictionary) -> void:
	var start: Vector3i = snapshot.start
	var dims: Vector3i = snapshot.dims
	var data: PackedFloat32Array = snapshot.data
	var step: float = snapshot.step
	var row := dims.x
	var plane := row*dims.y
	_ids.resize(plane*dims.z)
	var offsets := PackedInt32Array([0, 1, row, row+1, plane, plane+1, plane+row, plane+row+1])
	var values := PackedFloat32Array()
	values.resize(8)
	for z in dims.z-1:
		for y in dims.y-1:
			for x in dims.x-1:
				var i := x+y*row+z*plane
				var positive := data[i] > 0
				var mixed := false
				for c in range(1, 8):
					if (data[i+offsets[c]] > 0) != positive:
						mixed = true
						break
				if not mixed:
					continue
				for c in 8:
					values[c] = data[i+offsets[c]]
				var sum := Vector3.ZERO
				var count := 0
				for e in range(0, 24, 2):
					var a: int = EDGES[e]
					var b: int = EDGES[e+1]
					if (values[a] > 0) != (values[b] > 0):
						sum += CORNERS[a].lerp(CORNERS[b], values[a]/(values[a]-values[b]))
						count += 1
				var p := start+Vector3i(x, y, z)-Vector3i.ONE
				_ids[i] = vertices.size()
				vertices.append((Vector3(p)+Vector3.ONE*0.5+sum/count)*step)
				var n := Vector3(
					values[0]+values[2]+values[4]+values[6]-values[1]-values[3]-values[5]-values[7],
					values[0]+values[1]+values[4]+values[5]-values[2]-values[3]-values[6]-values[7],
					values[0]+values[1]+values[2]+values[3]-values[4]-values[5]-values[6]-values[7])
				normals.append(n.normalized() if n.length_squared() > 0.000001 else Vector3.UP)
				if (x == 0 and start.x > 0) or (y == 0 and start.y > 0) or (z == 0 and start.z > 0):
					continue
				if (values[1] > 0) != positive:
					_quad(i, row, plane, positive)
				if (values[2] > 0) != positive:
					_quad(i, plane, 1, positive)
				if (values[4] > 0) != positive:
					_quad(i, 1, row, positive)
	_ids.clear()

func _quad(i: int, u: int, v: int, positive: bool) -> void:
	var a := _ids[i]
	var b := _ids[i-v if positive else i-u]
	var c := _ids[i-u-v]
	var d := _ids[i-u if positive else i-v]
	if vertices[a].distance_squared_to(vertices[c]) <= vertices[b].distance_squared_to(vertices[d]):
		indices.append_array(PackedInt32Array([a, b, c, a, c, d]))
	else:
		indices.append_array(PackedInt32Array([a, b, d, b, c, d]))
