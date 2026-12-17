extends RefCounted

const ZONES = {
	"farm":{"name":"La granja","description":"Las primeras ruedas del valle", "scene":"res://farm/farm.tscn",
		"entry":Vector3(0,.03,2.9),"links":["pass"],"requires":{}, "reward":"blueprint","prize":"Plano del poblado"},
	"pass":{"name":"Paso de montaña","description":"Próximamente","scene":"","entry":Vector3.ZERO,
		"links":["farm"],"requires":{"reward":"blueprint"},"reward":"","prize":""}
}
const KINDS = {
	"brie":{"name":"Brie","shape":"wheel","material":"gouda","rind":"fff4d8","pulp":"ffdc88","pitch":1.2,"crunch":0.1,"price":1000,"hard":1.0,"density":1},
	"gouda":{"name":"Gouda","shape":"wheel","material":"gouda","rind":"ce472c","pulp":"ffcf60","pitch":1.1,"crunch":0.42,"price":1050,"hard":1.04,"density":2},
	"cheddar":{"name":"Cheddar","shape":"round_box","material":"cheddar","pitch":1.0,"crunch":0.68,"price":1100,"hard":1.08,"density":2},
	"emmental":{"name":"Emmental","shape":"wedge","material":"emmental","pitch":.95,"crunch":0.32,"price":1150,"hard":1.12,"density":1,"eyes":38,"radii":Vector2(.065,.14),"surface":.6},
	"parmesan":{"name":"Parmesano","shape":"rustic","material":"parmesano","pitch":.8,"crunch":0.94,"price":1250,"hard":1.19,"density":1,"rough":.016}
}
const BLOCKS = {
	"meadow":{"zone":"farm","name":"Prado","kind":"brie","pos":Vector3(0,1.43,-.28),"size":Vector3i(14,4,14),"seed":13,"grams":625,"requires":{},"passive":"grip"},
	"mill":{"zone":"farm","name":"Molino","kind":"gouda","pos":Vector3(-3.54,1,.48),"size":Vector3i(18,9,18),"seed":52,"grams":4446,"requires":{"done":"meadow"},"passive":"pocket"},
	"hay":{"zone":"farm","name":"Henil","kind":"cheddar","pos":Vector3(3,.8,-5),"size":Vector3i(24,16,22),"seed":82,"grams":15576,"requires":{"done":"meadow"},"passive":"deal"},
	"ridge":{"zone":"farm","name":"Ladera","kind":"emmental","pos":Vector3(-2,.65,-7),"size":Vector3i(44,26,42),"seed":371,"grams":25911,"requires":{"count":2},"passive":"pulse"},
	"peak":{"zone":"farm","name":"Cumbre","kind":"parmesan","pos":Vector3(-7,.55,5),"size":Vector3i(62,38,60),"seed":731,"grams":73588,"requires":{"count":3},"passive":"craft"}
}
const GIFTS = {
	"grip":{"name":"Ojo de campo","effect":"+0,6 m al recoger restos","icon":"reach","mods":{"gather_m":.6},"when":{}},
	"pocket":{"name":"Bolsillo extra","effect":"+50 g de capacidad","icon":"bag","mods":{"capacity_g":50},"when":{}},
	"deal":{"name":"Trato justo","effect":"+5 % en ventas","icon":"sale","mods":{"sale_pct":5},"when":{}},
	"pulse":{"name":"Buen ritmo","effect":"+10 % de frecuencia","icon":"speed","mods":{"rate_pct":10},"when":{}},
	"craft":{"name":"Mano artesana","effect":"+15 % al cortar y rallar","icon":"clock","mods":{"cut_pct":15,"grate_pct":15},"when":{}}
}
const HOLD_BLOCK := "hay"
const DISCOVERIES = {"hay":{"fraction":.63,"name":"Veta de queso dorado"}}

static func mass(id: String, legacy: bool) -> int:
	var b: Dictionary = BLOCKS[id]
	return int(b.grams/KINDS[b.kind].density) if legacy else b.grams

const STEP := .04
const DELIVERY_POS := Vector3(-8,.55,.3)
const DELIVERY_COUNT := 96
const DELIVERY_BLOCK := "peak"
const DELIVERY_MASS: int = BLOCKS[DELIVERY_BLOCK].grams
const WORKSHOP := {"progress":.86}

static func profile(b: Dictionary) -> CheeseProfile:
	var k: Dictionary = KINDS[b.kind]
	var shape := CheeseProfile.new()
	shape.shape_seed = b.seed
	shape.shape = b.get("shape",k.shape)
	shape.roughness_m = k.get("rough",.009)
	shape.holes = k.has("eyes")
	if shape.holes:
		shape.hole_count = k.eyes
		shape.hole_radii_m = k.radii
		shape.surface_fraction = k.surface
	return shape

static func power(base: int, kind: String, resistance_factor: float) -> int:
	var resistance: float = KINDS[kind].hard
	return maxi(1,roundi(base/lerpf(1,resistance,resistance_factor))) if base else 0

static var products := {}
static func product(kind: String, stage: CheeseProduct) -> CheeseProduct:
	if kind == str(stage.variety):
		return stage
	var key := kind+"/"+str(stage.processing)
	if not products.has(key):
		var item: CheeseProduct = stage.duplicate()
		item.variety = kind
		item.cents_per_kg = roundi(stage.cents_per_kg*KINDS[kind].price/1000.0)
		products[key] = item
	return products[key]
