extends Node3D
const D = preload("res://data/world.gd")
const P = Geometry.P
var gates := {}
var signs := {}
var workshop: StaticBody3D
var board: Label3D

func sign_at(pos: Vector3, title: String) -> Label3D:
	var text := Label3D.new()
	add_child(text)
	text.position = pos
	text.text = title
	text.font_size = 38
	text.outline_size = 10
	text.outline_modulate = P.INK
	text.modulate = P.CREAM
	text.pixel_size = .0028
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.visibility_range_end = 12
	text.visibility_range_end_margin = 2
	return text

func path_to(end: Vector3, index: int) -> void:
	var start := Vector3(0,0,1.5)
	end.y = 0
	var mid := (end+start)*.5
	mid.y = .003+index*.0006
	var path_mesh := SurfaceTool.new()
	path_mesh.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	path_mesh.set_normal(Vector3.UP)
	var side := (end-start).normalized().cross(Vector3.UP)
	for j in 17:
		var t := j/16.0
		var point := start.lerp(end,t)+side*sin(PI*t)*sin(index+1.5)*.64
		point.y = mid.y
		var width := .46+.06*cos(j*3.4+index)
		path_mesh.add_vertex(point+side*width)
		path_mesh.add_vertex(point-side*width)
		if j%3 == 2:
			var chip := Geometry.box(self,point+side*(width+.08),Vector3(.14,.02,.08),Color("#edc99c"))
			chip.rotation.y = index+j
	var path := Geometry.piece(self,path_mesh.commit(),Vector3.ZERO,P.EARTH)
	path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func body(pos: Vector3) -> StaticBody3D:
	var result := StaticBody3D.new()
	add_child(result)
	result.position = pos
	return result

func setup(world) -> void:
	var i := 0
	for id in world.blocks(world.active):
		var b: Dictionary = D.BLOCKS[id]
		var pos: Vector3 = b.pos
		var span := Vector3(b.size)*D.STEP
		var stand := body(Vector3(pos.x,0,pos.z))
		Geometry.box(stand,Vector3.UP*(pos.y-.06),Vector3(span.x+.16,.12,span.z+.16),P.WOOD,true)
		Geometry.box(stand,Vector3.UP*(pos.y-.12)*.5,Vector3(span.x*.94,pos.y-.12,span.z*.94),P.PINE,true)
		for y in [.08,pos.y-.21]:
			Geometry.box(stand,Vector3.UP*y,Vector3(span.x+.04,.07,span.z+.04),P.WOOD)
		for x in [-1,1]:
			for z in [-1,1]:
				Geometry.box(stand,Vector3(x*span.x*.46,(pos.y-.12)*.5,z*span.z*.46),Vector3(.07,pos.y-.12,.07),P.WOOD)
		var badge := Vector3(0,pos.y*.54,span.z*.48)
		Geometry.box(stand,badge,Vector3(.17,.17,.03),P.CHEESE).rotation.z = PI/4
		Geometry.box(stand,badge+Vector3.BACK*.02,Vector3(.08,.08,.03),P.PINE).rotation.z = PI/4
		signs[id] = sign_at(Vector3(pos.x,maxf(2.26,pos.y+span.y+.38),pos.z),"")
		if not world.opened.has(id):
			var fence := body(stand.position)
			gates[id] = fence
			var w := maxf(span.x,span.z)*.5+.45
			for side in [-w,w]:
				for other in [-w,w]:
					Geometry.box(fence,Vector3(side,1,other),Vector3(.14,2,.14),P.WOOD,true)
				for y in [.38,.99,1.72]:
					Geometry.box(fence,Vector3(side,y,0),Vector3(.09,.15,2*w),P.WOOD,true)
					Geometry.box(fence,Vector3(0,y,side),Vector3(2*w,.15,.09),P.WOOD,true)
		path_to(pos,i)
		i += 1
		update_sign(id,world)
	if world.active != "farm":
		return
	for point in [Vector3(5,0,3),Vector3(1,0,6),Vector3(9,0,-8),Vector3(0,0,-19)]:
		path_to(point,i)
		i += 1
	var hut := body(Vector3(9,0,-9))
	for side in [-1,1]:
		Geometry.box(hut,Vector3(side*1.95,1.4,0),Vector3(.22,2.8,3.8),P.PINE,true)
		Geometry.box(hut,Vector3(side*1.5,1.4,1.8),Vector3(1,2.8,.22),P.WOOD,true)
		Geometry.box(hut,Vector3(side*1.12,3.24,0),Vector3(2.6,.21,4.6),P.RED).rotation.z = -side*.38
	Geometry.box(hut,Vector3(0,1.4,-1.8),Vector3(4,2.8,.2),P.PINE,true)
	Geometry.box(hut,Vector3(0,2.75,0),Vector3(4,.25,4),P.WOOD,true)
	Geometry.box(hut,Vector3(0,.5,-1),Vector3(3,1,.8),P.STEEL,true)
	for tooth in 4:
		var bar := Geometry.box(hut,Vector3(0,3.04,1.97),Vector3(.13,.74,.08),P.STEEL)
		bar.rotation.z = PI*tooth/4
	Geometry.box(hut,Vector3(0,3.04,2.04),Vector3(.32,.32,.1),P.CHEESE).rotation.z = PI/4
	workshop = body(hut.position+Vector3.BACK*1.8)
	Geometry.box(workshop,Vector3.UP*1.3,Vector3(2,2.6,.15),P.RED,true)
	board = sign_at(hut.position+Vector3(0,2.36,2.1),"")
	set_workshop(world.rewards.has("workshop"))
	var exit := body(Vector3(0,0,-19))
	for side in [-1,1]:
		Geometry.box(exit,Vector3(side*1.4,1.5,0),Vector3(.25,3,.25),P.WOOD,true)
	Geometry.box(exit,Vector3(0,2.75,0),Vector3(3.4,.55,.3),P.PINE,true)
	sign_at(Vector3(0,2.75,-18.8),D.ZONES.pass.name+"   ·   "+("J para viajar" if world.opened.has("pass") else "Próximamente"))

func set_workshop(open: bool) -> void:
	board.text = "Taller del poblado   ·   "+("Abierto" if open else "Granja al %d %%" % (D.WORKSHOP.progress*100))
	if open and is_instance_valid(workshop):
		workshop.queue_free()

func update_sign(id: String, world) -> void:
	var b: Dictionary = D.BLOCKS[id]
	var title: String = b.name+" · "+D.KINDS[b.kind].name
	if world.opened.has(id):
		if gates.has(id):
			gates[id].queue_free()
			gates.erase(id)
		signs[id].position.y = b.pos.y+b.size.y*D.STEP+.32 if world.left[id] else b.pos.y+.17
		signs[id].text = title if world.left[id] else title+"  ✓"
	else:
		var reason: String = world.reason(b.requires,b.zone)
		signs[id].text = title+"\n"+(reason if reason else "Acceso en el diario")
