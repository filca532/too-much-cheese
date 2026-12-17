extends Node3D

const Profile = preload("res://data/sale_profile.gd")
const D = preload("res://data/world.gd")
var tray := Node3D.new()
var pieces: Array[MeshInstance3D] = []
var sparks: Array[MeshInstance3D] = []
var shapes := {}
var paints := {}
var paths: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var profile: Profile
var strength := 0.0
var count := 0
var gold := 0

func setup(config: Profile) -> void:
	profile = config
	position = profile.receiver
	add_child(tray)
	Geometry.box(tray,Vector3.ZERO,Vector3(.89,.055,.47),Geometry.P.WOOD)
	for side in [-1,1]:
		Geometry.box(tray,Vector3(0,.067,.215*side),Vector3(.9,.115,.04),Geometry.P.OCHRE)
		Geometry.box(tray,Vector3(.43*side,.067,0),Vector3(.04,.115,.4),Geometry.P.OCHRE)
	for stage in ["bruto","cortado","rallado","otro"]:
		shapes[stage] = fragment(stage)
	for kind in D.KINDS:
		var k: Dictionary = D.KINDS[kind]
		var mat: ShaderMaterial = load("res://art/"+k.material+".tres")
		paints[kind] = Geometry.paint(Color(k.pulp) if k.has("pulp") else mat.get_shader_parameter("interior"))
	for i in profile.fragments:
		pieces.append(slot())
	var diamond := PrismMesh.new()
	diamond.size = Vector3(.033,.06,.021)
	for i in 36:
		var spark := slot()
		spark.mesh = diamond
		spark.material_override = Geometry.paint(Geometry.P.CHEESE if i%2 else Geometry.P.CREAM)
		sparks.append(spark)

func slot() -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.hide()
	add_child(part)
	return part

# Faceted wedges, flat slices and bent ribbons share a small mesh per process.
func fragment(stage: String) -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	var dims: Vector3 = {"bruto":Vector3(.075,.054,.061),"cortado":Vector3(.078,.019,.054),
		"rallado":Vector3(.067,.006,.009),"otro":Vector3(.043,.034,.046)}[stage]
	var rings := 4
	var sides := 5 if stage == "bruto" else 4
	var points: Array[Vector3] = []
	for i in rings+1:
		var x := i*.5-1
		for j in sides:
			var a := TAU*(j+.5)/sides
			var r := 1.0
			var bend := 0.0
			match stage:
				"bruto": r = (1.1-.48*absf(x))*rng.randf_range(.72,1.22)
				"cortado": r = 1.2-.22*x
				"rallado": bend = 3*x*x
				_: r = 1-.7*x*x
			points.append(Vector3(x,cos(a)*r+bend,sin(a)*r)*dims)
	for i in rings:
		for j in sides:
			var a := i*sides+j
			var b := i*sides+(j+1)%sides
			for index in [a,a+sides,b,b,a+sides,b+sides]:
				mesh.add_vertex(points[index])
	for j in range(1,sides-1):
		for index in [0,j,j+1,-sides,-sides+j+1,-sides+j]:
			mesh.add_vertex(points[index])
	mesh.generate_normals()
	return mesh.commit()

func begin(items: Array, grams: int, level: int, record: bool, player: Farmer) -> void:
	paths.clear()
	strength = (.18+.18*level)*profile.celebration
	var camera := player.camera
	var start := to_local(camera.to_global(Vector3(-.2,-.18,-.46)))
	var density: float = profile.particles*player.settings.particles
	gold = mini(sparks.size(),roundi((1+level*level+int(record)*10)*density*profile.celebration))
	count = mini(pieces.size(),maxi(items.size(),roundi([3,8,17,31,52][level]*minf(1.0,density))))
	var index := 0
	var limit: int = items[0].grams
	for i in count:
		# Reserve a sample for every product, distribute the rest by weight.
		var sample := grams*(i-items.size()+.5)/maxi(1,count-items.size())
		while sample > limit and index+1 < items.size():
			index += 1
			limit += items[index].grams
		var item: Dictionary = items[i if i < items.size() else index]
		var stage := str(item.stage)
		var ribbon := stage == "rallado"
		var part := pieces[i]
		part.mesh = shapes.get(stage,shapes.otro)
		part.material_override = paints.get(str(item.kind),Geometry.paint(Geometry.P.CHEESE))
		var scatter := rng.randf_range(-.28,.28)
		var origin := start + Vector3(scatter*.35,0,0)
		var end := Vector3(scatter,.065,rng.randf_range(-.1,.1))
		var lift := rng.randf_range(.23,.41) if ribbon else rng.randf_range(.22,.41)
		var arc := Vector3(scatter,lift,0)
		var duration := .27 if ribbon else .35 if stage == "bruto" else .31
		paths.append({"from":origin,"to":end,"arc":arc,"delay":.44*i/maxi(1,count-1),
			"time":duration,"size":profile.size*(1.15 if ribbon else .69)*rng.randf_range(.68,1.23)*(1+.065*level),
			"spin":rng.randf_range(-4,4) if stage != "cortado" else 1.3})

func advance(t: float) -> void:
	var hit := 0.0
	for i in paths.size():
		var p := paths[i]
		var u: float = (t-p.delay)/p.time
		var part := pieces[i]
		part.visible = u >= 0 and u < 1
		if part.visible:
			var f := pow(u,profile.flight_ease)
			part.position = p.from.lerp(p.to,f)+p.arc*(4*f*(1-f))
			part.rotation = Vector3(i+u*p.spin,u*3,i*.7+u*p.spin)
			part.scale = Vector3.ONE*p.size*(.4+.6*smoothstep(0,.24,u))*(1-.83*smoothstep(.86,1,u))
		if u >= 1:
			hit = maxf(hit,1-(u-1)*3)
	tray.rotation.z = .035*hit*strength*sin(t*39)
	tray.position.y = -.023*hit*strength
	for i in gold:
		var spark := sparks[i]
		var u := (t-.29-.45*float(i)/gold)/.26
		spark.visible = u >= 0 and u < 1
		if spark.visible:
			var a := i*2.4
			spark.position = Vector3(cos(a)*(.18+.45*u),.12+u*(1-u)*(1.1+strength),sin(a)*.23*u)
			spark.rotation.z = a+u*4
			spark.scale = Vector3.ONE*sin(PI*u)
