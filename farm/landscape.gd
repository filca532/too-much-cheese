extends StaticBody3D

var rng := RandomNumberGenerator.new()
const P := Geometry.P
const WOOD := P.WOOD
var batches := {}

func _ready() -> void:
	rng.seed = 827
	Geometry.box(self, Vector3(0,-.25,0), Vector3(40,.5,40), P.GRASS, true)
	var path := SurfaceTool.new()
	path.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	path.set_normal(Vector3.UP)
	for i in 8:
		var t := i/7.0
		var pos := Vector3(.4, .002, 1.15).lerp(Vector3(4.8,.002,-.25),t)
		pos.z += sin(t*PI)*.45
		var width := 1.04+rng.randf_range(-.12,.12)
		path.add_vertex(pos + Vector3(.21,0,width))
		path.add_vertex(pos - Vector3(.21,0,width))
	var trail := Geometry.piece(self,path.commit(),Vector3.ZERO,P.EARTH)
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1,1]:
		for i in range(-20,21,4):
			for swap: bool in [true,false]:
				var pos := Vector3(i,0,side*19.8)
				if swap:
					pos = Vector3(pos.z,0,pos.x)
				Geometry.box(self,pos+Vector3.UP*.65,Vector3(.22,1.3,.22),WOOD,true)
		for y: float in [.42,1.0]:
			Geometry.box(self,Vector3(0,y,side*19.8),Vector3(40,.16,.12),WOOD,true)
			Geometry.box(self,Vector3(side*19.8,y,0),Vector3(.12,.16,40),WOOD,true)
		for swap: bool in [false,true]:
			var wall := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(40,5,.1) if swap else Vector3(.1,5,40)
			wall.shape = shape
			add_child(wall)
			wall.position = Vector3(0,2.5,side*19.9) if swap else Vector3(side*19.9,2.5,0)
	for i in 22:
		var angle := TAU*i/22
		var foot := Vector3(sin(angle),0,cos(angle))*rng.randf_range(37,49)
		var h := rng.randf_range(11,26)
		var tint := Color("#819ba8") if rng.randf() < .5 else Color("#99aeb4")
		_peak(foot, h, tint, i)
	for i in 58:
		var angle := TAU*i/58
		var foot := Vector3(sin(angle),0,cos(angle))*rng.randf_range(13,25)
		_tree(foot,rng.randf_range(.66,1.6))
	_tree(Vector3(-7,0,-5),1.3)
	_tree(Vector3(-9,0,-3),.87)
	for i in 210:
		var p := Vector3(rng.randf_range(-18,18),0,rng.randf_range(-18,18))
		if p.length() < 4 or (p.x > 0 and p.x < 10 and absf(p.x+p.z-3)<3):
			continue
		var tint := P.CLOUD if i%3 else P.RED
		for j in 3:
			var base := p+Vector3(rng.randf_range(-.4,.4),0,rng.randf_range(-.4,.4))
			var h := rng.randf_range(.12,.28)
			_cone(base,.09,.0,h,P.MEADOW,4)
			if j == 0:
				_cone(base+Vector3.UP*h,.07,.1,.07,tint,6)

	# Additional silhouettes use their own sequence to preserve trunk colliders.
	for i in 32:
		var angle := TAU*i/32
		var point := Vector3(sin(angle),0,cos(angle))*rng.randf_range(7,17)
		if point.x > 0 and (point.z > -3 or absf(point.x+point.z) < 3):
			continue
		if point.distance_to(Vector3(-7,0,5)) < 3 or point.distance_to(Vector3(-2,0,-7)) < 3:
			continue
		for j in 4:
			var size := rng.randf_range(.28,.92)
			var pos := point + Vector3(j*.52,size*.18,sin(j)*.4)
			var color: Color = Color("#91958b") if j == 0 else [P.MEADOW,Color("#52845a")][j%2]
			_round(pos,Vector3(size,size*.81,size*.8),color)
	for i in 12:
		var a := i*TAU/12
		var center := Vector3(sin(a)*54, rng.randf_range(14,32), cos(a)*54)
		for j in 4:
			_round(center+Vector3(cos(a)*j*3,sin(j)*1.3,-sin(a)*j*3),Vector3(5,1.3+sin(j),3),P.CLOUD)
	# Pale chips along the path and paired grass blades on the verge.
	for i in 38:
		var t := rng.randf()
		var p := Vector3(.4,.003,1.15).lerp(Vector3(4.8,.003,-.25),t)
		var side := 1 if i%2 else -1
		p.z += sin(t*PI)*.45 + side*rng.randf_range(.62,1.2)
		_round(p,Vector3(.09,.013,.043), Color("#e6c49c"))
		if i%3 == 0:
			p.z += side*.53
			for j in 3:
				_cone(p+Vector3.RIGHT*.054*j,.034,0,.095+.05*sin(j*2.0),P.MEADOW,4)
	_flush()

func _tree(foot: Vector3, s: float) -> void:
	Geometry.box(self,foot+Vector3.UP*s,Vector3(.42,2,.42)*s, WOOD,true)
	for j in 3:
		var color := Color("#206c55").lerp(Color("#609848"), j*.38)
		var tier := foot+Vector3.UP*(1.15+j*.92)*s
		var radius := (1.55-j*.29)*s
		_cone(tier,radius,0,2.48*s,color,8)
		for k in 5:
			var a := k*TAU/5.0+foot.x+j
			var offset := Vector3(cos(a),0,sin(a))*radius*.72
			_cone(tier+offset-Vector3.UP*s*(.09+.13*sin(a*4)),radius*.39,0,s*.93,color,6)

func _cone(base: Vector3, bottom: float, top: float, height: float, color: Color, sides: int) -> void:
	_batch(Vector2(sides, snappedf(top/bottom,.1)),color,base+Vector3.UP*height*.5,Vector3(bottom,height,bottom))

func _round(pos: Vector3, size: Vector3, color: Color) -> void:
	_batch(Vector2.ZERO,color,pos,size)

func _batch(shape: Vector2, color: Color, pos: Vector3, size: Vector3) -> void:
	if not batches.has(shape):
		batches[shape] = {}
	if not batches[shape].has(color):
		batches[shape][color] = []
	batches[shape][color].append(Transform3D(Basis.from_scale(size),pos))

func _flush() -> void:
	for shape: Vector2 in batches:
		var mesh: PrimitiveMesh
		if shape == Vector2.ZERO:
			var sphere := SphereMesh.new()
			sphere.radial_segments = 9
			sphere.rings = 5
			sphere.radius = 1
			sphere.height = 2
			mesh = sphere
		else:
			var cone := CylinderMesh.new()
			cone.radial_segments = int(shape.x)
			cone.rings = 0
			cone.top_radius = shape.y
			cone.bottom_radius = 1
			cone.height = 1
			mesh = cone
		for tint: Color in batches[shape]:
			var transforms: Array = batches[shape][tint]
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = mesh
			batch.instance_count = transforms.size()
			for i in transforms.size():
				batch.set_instance_transform(i,transforms[i])
			var part := MultiMeshInstance3D.new()
			part.multimesh = batch
			part.material_override = Geometry.paint(tint)
			if tint == P.CLOUD or shape.x == 4:
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(part)
	batches.clear()

func _peak(foot: Vector3, height: float, tint: Color, index: int) -> void:
	var rock := SurfaceTool.new()
	var snow := SurfaceTool.new()
	for st in [rock,snow]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
	var summit := foot + Vector3(5*sin(index),height,3*cos(index))
	var rim := PackedVector3Array()
	var line := PackedVector3Array()
	for i in 12:
		var a := TAU*i/12
		var base := foot + Vector3(cos(a)*17,-4,sin(a)*14)*(1.0+.19*sin(i*7+index))
		rim.append(base)
		line.append(base.lerp(summit,.74+.095*cos(i*9+index)))
	for i in 12:
		var j := (i+1)%12
		for v in [rim[i],rim[j],line[i],line[i],rim[j],line[j]]:
			rock.add_vertex(v)
		for v in [line[i],line[j],summit]:
			snow.add_vertex(v)
	for st in [rock,snow]:
		st.generate_normals()
		var part := Geometry.piece(self,st.commit(),Vector3.ZERO,tint if st == rock else P.CLOUD)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
