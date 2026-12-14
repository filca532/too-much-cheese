extends StaticBody3D

var rng := RandomNumberGenerator.new()
const WOOD := Color("#aa6840")

func _ready() -> void:
	rng.seed = 827
	Geometry.box(self, Vector3(0,-.25,0), Vector3(40,.5,40), Color("#94c954"), true)
	for i in 14:
		var t := i/13.0
		var pos := Vector3(1.5, .002, 2.7).lerp(Vector3(7,.002,-5.7),t)
		pos.x += sin(t*PI)*.85
		_cone(pos, 1.45+rng.randf_range(-.12,.12),1.4,.009+i*.0004,Color("#e9bf7e"),10)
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
		_cone(foot-Vector3.UP*3,14,0,h+3,Color("#7595ab").lerp(Color("#92b6bc"),rng.randf()),7)
		_cone(foot+Vector3.UP*(h*.7-.9),4.3,0,h*.3+.95,Color("#fff9ec"),7)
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
		var tint := Color("#fff8cf") if i%3 else Color("#ff9062")
		for j in 3:
			var base := p+Vector3(rng.randf_range(-.4,.4),0,rng.randf_range(-.4,.4))
			var h := rng.randf_range(.12,.28)
			_cone(base,.09,.0,h,Color("#629e45"),4)
			if j == 0:
				_cone(base+Vector3.UP*h,.07,.1,.07,tint,6)

func _tree(foot: Vector3, s: float) -> void:
	Geometry.box(self,foot+Vector3.UP*s,Vector3(.42,2,.42)*s, WOOD,true)
	for j in 3:
		var color := Color("#206c55").lerp(Color("#509b54"), j*.38)
		_cone(foot+Vector3.UP*(1.15+j*.92)*s,(1.55-j*.29)*s,0,2.48*s,color,8)

func _cone(base: Vector3, bottom: float, top: float, height: float, color: Color, sides: int) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = sides
	mesh.rings = 0
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	Geometry.piece(self, mesh, base+Vector3.UP*height*.5, color)
