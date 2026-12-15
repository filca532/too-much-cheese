class_name CheeseProfile
extends Resource

@export var shape := "round_box"
@export var shape_seed := 731
@export_range(0.0, 0.5) var corner_radius := 0.15
@export_range(0.0, 0.02) var roughness_m := 0.009
@export var holes := true
@export_range(0, 5000) var hole_count := 125
@export var hole_radii_m := Vector2(0.083, 0.19)
@export_range(0.0, 1.0) var surface_fraction := 0.55

# Positive inside. Subclasses can replace the outline independently of the eyes.
func outline(point: Vector3, half: Vector3, radius: float) -> float:
	if shape == "wheel":
		var rim := half.x - Vector2(point.x,point.z).length()
		var lid := half.y - absf(point.y)
		return minf(minf(rim,lid),(rim+lid-radius*.56)*.707)
	if shape == "wedge":
		return minf(half.y-absf(point.y),minf(half.z-absf(point.z),half.x*(.57+.43*point.z/half.z)-absf(point.x)))
	if shape == "rustic":
		var bulge := .055*sin(point.z*.41)+.04*cos(point.x*.32+point.y*.23)
		return (1.0+bulge-(point/half).length())*half.y
	var q := point.abs() - half + Vector3.ONE * radius
	return radius - q.max(Vector3.ZERO).length() - minf(0.0, maxf(q.x, maxf(q.y, q.z)))

func generate(v: CheeseVolume) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = shape_seed
	noise.frequency = 0.18
	noise.fractal_octaves = 2
	var half := Vector3(v.size) * 0.5
	var radius := minf(corner_radius / v.step, half[half.min_axis_index()] * 0.45)
	var amplitude := minf(0.4, roughness_m / v.step)
	for z in v.size.z:
		for y in v.size.y:
			for x in v.size.x:
				var p := Vector3i(x, y, z)
				var d := outline(Vector3(p) + Vector3.ONE * 0.5 - half, half, radius)
				if d < 1.5:
					d += amplitude * noise.get_noise_3d(x, y, z)
				v.set_initial(p, d)
	if not holes:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = shape_seed
	var extent := Vector3(v.size)
	var limit := extent[extent.min_axis_index()] * 0.19
	if limit < 1.0:
		return
	for i in hole_count:
		var r := clampf(rng.randf_range(hole_radii_m.x, hole_radii_m.y) / v.step, 1.0, limit)
		var center := Vector3.ZERO
		for axis in 3:
			center[axis] = rng.randf_range(r*1.25, extent[axis]-r*1.25)
		if rng.randf() < surface_fraction:
			# Weight the faces by area.
			var weights := Vector3.ONE / extent
			var pick := rng.randf() * (weights.x + weights.y + weights.z)
			var face := 0 if pick < weights.x else (1 if pick < weights.x+weights.y else 2)
			var inset := r * rng.randf_range(-0.15, 0.65)
			center[face] = inset if rng.randf() < 0.5 else extent[face]-inset
		_eye(v, center - Vector3.ONE*0.5, r, noise)

func _eye(v: CheeseVolume, center: Vector3, radius: float, noise: FastNoiseLite) -> void:
	var span := Vector3.ONE * (radius*1.25 + 2.0)
	var lo := Vector3i((center-span).floor()).max(Vector3i.ZERO)
	var hi := Vector3i((center+span).ceil()).min(v.size-Vector3i.ONE)
	for z in range(lo.z, hi.z+1):
		for y in range(lo.y, hi.y+1):
			for x in range(lo.x, hi.x+1):
				var p := Vector3i(x, y, z)
				var d := Vector3(p).distance_to(center) - radius * (1.0 + 0.15*noise.get_noise_3d(x, y, z))
				var old := v.sample(p)
				# Polynomial smooth minimum rounds the lips of intersecting cavities.
				var h := maxf(0.0, 0.8-absf(old-d))
				v.set_initial(p, minf(old, d) - h*h/3.2)
