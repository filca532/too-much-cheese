extends SceneTree

func _initialize() -> void:
	var p := Progression.new(100,4.8,7.8)
	assert(p.errors.is_empty())
	var a: Upgrade = p.find("power").duplicate(true)
	var b: Upgrade = p.find("expert").duplicate(true)
	assert(not Progression.validate([a,a]).is_empty())
	assert(not Progression.validate([b]).is_empty())
	a.dependencies.assign([b.id])
	b.dependencies.assign([a.id])
	assert(not Progression.validate([a,b]).is_empty())
	a.dependencies.clear()
	a.visible = false
	assert(not Progression.validate([a]).is_empty())
	a.visible = true
	a.base_cents = 0
	assert(not Progression.validate([a]).is_empty())
	a.base_cents = 1
	a.modifiers["unknown"] = 1
	assert(not Progression.validate([a]).is_empty())
	var atlas := p.TREE.constellations.duplicate()
	var star: Resource = atlas[0].duplicate()
	atlas[0] = star
	star.center_id = ""
	assert(not Progression.validate_atlas(atlas,p.CATALOG).is_empty())
	star.center_id = "origin_manual"
	star.atlas_position = atlas[1].atlas_position
	assert(not Progression.validate_atlas(atlas,p.CATALOG).is_empty())
	var copy := p.CATALOG.duplicate()
	var edge := p.find("edge").duplicate() as Upgrade
	copy[copy.find(p.find("edge"))] = edge
	edge.scope = "hands"
	assert(not Progression.validate_atlas(p.TREE.constellations,copy).is_empty())
	edge.scope = "knife"
	edge.position = p.find("depth").position
	assert(not Progression.validate_atlas(p.TREE.constellations,copy).is_empty())
	var wallet := Wallet.new()
	wallet.credit(100000)
	assert(not p.buy(a,wallet) and wallet.cents == 100000)
	var root_skill := p.find("sale")
	wallet.changed.connect(func(_balance): assert(not p.buy(root_skill,wallet)))
	assert(p.buy(root_skill,wallet))
	assert(wallet.cents == 100000-root_skill.base_cents)
	assert(p.buy(p.find("discount"),wallet))
	assert(p.price(p.find("knife")) == 6460)
	assert(p.price(p.find("power")) == 60)
	assert(p.stats().tool.power_g == 1)
	assert(p.stats(null,"knife").tool.power_g == 40)
	var path := Progression.new(100,4.8,7.8)
	for id in ["power","press","expert","force"]:
		path.levels[id] = 1
		assert(path.stats().tool.power_g == {"power":2,"press":5,"expert":10,"force":15}[id])
	assert(p.buy(p.find("knife"),wallet))
	assert(p.equip("hands") and p.stats().bonus == 6)
	assert(p.stats(root_skill).bonus == 6)
	wallet.free()
	print("PASS validation, discounts and reentrant purchase")
	quit()
