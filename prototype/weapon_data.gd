extends RefCounted

const LegendaryVisual := preload("res://legendary_visual.gd")
const SIGNATURES := {
	"barbarian":"pyre_axe","knight":"oath_blade","mage":"star_staff",
	"ranger":"thorn_bow","rogue":"dusk_dagger","necromancer":"grave_wand"
}
const SILHOUETTES := {
	"pyre_axe":"raider_axe","oath_blade":"rune_sword","star_staff":"ember_staff",
	"thorn_bow":"war_bow","dusk_dagger":"hooked_dagger","grave_wand":"spark_wand"
}

# Ticks at 20 Hz, reach in world metres. Damage adds to the hero's attack stat.
const STATS := {
	# Legendary weapons use a valuation for resale, never a shop offer.
	"pyre_axe": {"name":"Gniew Kuźni", "kind":"melee", "grip":"swing", "two_handed":true,
		"price":100, "damage":6, "stamina":5, "mana":0, "ticks":13, "reach":2.85, "defense":0},
	"oath_blade": {"name":"Przysięga Warty", "kind":"melee", "grip":"swing", "two_handed":false,
		"price":100, "damage":4, "stamina":3, "mana":0, "ticks":10, "reach":2.6, "defense":0},
	"star_staff": {"name":"Gwiazda Popiołu", "kind":"magic", "grip":"cast", "two_handed":true,
		"price":100, "damage":4, "stamina":0, "mana":4, "ticks":13, "reach":22.0, "defense":0},
	"thorn_bow": {"name":"Cierń Kniei", "kind":"bow", "grip":"shoot", "two_handed":true,
		"price":100, "damage":4, "stamina":4, "mana":0, "ticks":14, "reach":24.0, "defense":0},
	"dusk_dagger": {"name":"Ostatni Szept", "kind":"melee", "grip":"thrust", "two_handed":false,
		"price":100, "damage":2, "stamina":2, "mana":0, "ticks":8, "reach":1.8, "defense":0},
	"grave_wand": {"name":"Dłoń Grabarza", "kind":"magic", "grip":"cast", "two_handed":false,
		"price":100, "damage":2, "stamina":0, "mana":3, "ticks":11, "reach":15.0, "defense":0},
	"": {"name":"Miecz traktu", "kind":"melee", "grip":"swing", "two_handed":false,
		"price":0, "damage":0, "stamina":3, "mana":0, "ticks":9, "reach":2.4, "defense":0},
	"guard_sword": {"name":"Strażniczy miecz", "kind":"melee", "grip":"swing", "two_handed":false,
		"price":14, "damage":1, "stamina":3, "mana":0, "ticks":10, "reach":2.4, "defense":0},
	"duelist_rapier": {"name":"Rapier szermierza", "kind":"melee", "grip":"thrust", "two_handed":false,
		"price":21, "damage":1, "stamina":3, "mana":0, "ticks":9, "reach":2.65, "defense":0},
	"rune_sword": {"name":"Runiczny miecz", "kind":"melee", "grip":"swing", "two_handed":false,
		"price":34, "damage":3, "stamina":4, "mana":0, "ticks":10, "reach":2.55, "defense":0},
	"greatsword": {"name":"Dwuręczny miecz", "kind":"melee", "grip":"swing", "two_handed":true,
		"price":45, "damage":6, "stamina":5, "mana":0, "ticks":14, "reach":3.0, "defense":0},
	"wood_axe": {"name":"Topór drwala", "kind":"melee", "grip":"swing", "two_handed":false,
		"price":10, "damage":1, "stamina":3, "mana":0, "ticks":11, "reach":2.05, "defense":0},
	"raider_axe": {"name":"Topór łupieżcy", "kind":"melee", "grip":"swing", "two_handed":true,
		"price":22, "damage":4, "stamina":4, "mana":0, "ticks":13, "reach":2.65, "defense":0},
	"bearded_axe": {"name":"Topór brodaty", "kind":"melee", "grip":"swing", "two_handed":false,
		"price":28, "damage":3, "stamina":4, "mana":0, "ticks":11, "reach":2.25, "defense":0},
	"forge_hammer": {"name":"Młot czeladnika", "kind":"melee", "grip":"swing", "two_handed":false,
		"price":15, "damage":2, "stamina":3, "mana":0, "ticks":12, "reach":2.05, "defense":0},
	"iron_mace": {"name":"Buzdygan kowala", "kind":"melee", "grip":"swing", "two_handed":false,
		"price":30, "damage":4, "stamina":4, "mana":0, "ticks":13, "reach":2.4, "defense":0},
	"war_hammer": {"name":"Młot bojowy", "kind":"melee", "grip":"swing", "two_handed":true,
		"price":42, "damage":7, "stamina":5, "mana":0, "ticks":16, "reach":2.3, "defense":0},
	"scout_dagger": {"name":"Sztylet zwiadowcy", "kind":"melee", "grip":"thrust", "two_handed":false,
		"price":8, "damage":0, "stamina":2, "mana":0, "ticks":7, "reach":1.65, "defense":0},
	"hooked_dagger": {"name":"Kordzik rozbójnika", "kind":"melee", "grip":"thrust", "two_handed":false,
		"price":17, "damage":1, "stamina":2, "mana":0, "ticks":8, "reach":1.75, "defense":0},
	"brass_knuckles": {"name":"Kastet pięściarza", "kind":"melee", "grip":"jab", "two_handed":false,
		"price":6, "damage":0, "stamina":1, "mana":0, "ticks":10, "reach":1.25, "defense":0},
	"claw_knuckles": {"name":"Szpon rysia", "kind":"melee", "grip":"jab", "two_handed":false,
		"price":19, "damage":1, "stamina":2, "mana":0, "ticks":8, "reach":1.45, "defense":0},
	"hunting_bow": {"name":"Łuk myśliwski", "kind":"bow", "grip":"shoot", "two_handed":true,
		"price":18, "damage":0, "stamina":3, "mana":0, "ticks":13, "reach":18.0, "defense":0},
	"war_bow": {"name":"Łuk wojenny", "kind":"bow", "grip":"shoot", "two_handed":true,
		"price":37, "damage":3, "stamina":4, "mana":0, "ticks":15, "reach":24.0, "defense":0},
	"watch_spear": {"name":"Włócznia straży", "kind":"melee", "grip":"thrust", "two_handed":true,
		"price":23, "damage":2, "stamina":3, "mana":0, "ticks":12, "reach":3.25, "defense":0},
	"watch_halberd": {"name":"Halabarda odźwiernego", "kind":"melee", "grip":"swing", "two_handed":true,
		"price":39, "damage":5, "stamina":5, "mana":0, "ticks":14, "reach":3.5, "defense":0},
	"ash_staff": {"name":"Jesionowy kostur", "kind":"magic", "grip":"cast", "two_handed":true,
		"price":20, "damage":0, "stamina":0, "mana":2, "ticks":13, "reach":16.0, "defense":0},
	"ember_staff": {"name":"Kostur żaru", "kind":"magic", "grip":"cast", "two_handed":true,
		"price":41, "damage":3, "stamina":0, "mana":4, "ticks":13, "reach":22.0, "defense":0},
	"spark_wand": {"name":"Różdżka iskier", "kind":"magic", "grip":"cast", "two_handed":false,
		"price":24, "damage":1, "stamina":0, "mana":3, "ticks":11, "reach":14.0, "defense":0},
	"buckler": {"name":"Puklerz nowicjusza", "kind":"shield", "grip":"shield", "two_handed":false,
		"price":12, "damage":0, "stamina":0, "mana":0, "ticks":0, "reach":0.0, "defense":1},
	"guard_shield": {"name":"Tarcza herbowa", "kind":"shield", "grip":"shield", "two_handed":false,
		"price":27, "damage":0, "stamina":0, "mana":0, "ticks":0, "reach":0.0, "defense":2},
	"tower_shield": {"name":"Pawęż traktowa", "kind":"shield", "grip":"shield", "two_handed":false,
		"price":43, "damage":0, "stamina":0, "mana":0, "ticks":0, "reach":0.0, "defense":3},
	"march_sword": {"name":"Miecz pogranicznika", "kind":"melee", "grip":"swing", "two_handed":false,
		"price":20, "damage":2, "stamina":3, "mana":0, "ticks":11, "reach":2.25, "defense":0},
	"march_axe": {"name":"Topór pogranicznika", "kind":"melee", "grip":"swing", "two_handed":false,
		"price":25, "damage":3, "stamina":3, "mana":0, "ticks":13, "reach":2.2, "defense":0},
	"march_mace": {"name":"Buława strażnika", "kind":"melee", "grip":"swing", "two_handed":false,
		"price":27, "damage":3, "stamina":3, "mana":0, "ticks":14, "reach":2.35, "defense":0},
	"round_shield": {"name":"Tarcza okrągła", "kind":"shield", "grip":"shield", "two_handed":false,
		"price":12, "damage":0, "stamina":0, "mana":0, "ticks":0, "reach":0.0, "defense":1},
	"kite_shield": {"name":"Tarcza migdałowa", "kind":"shield", "grip":"shield", "two_handed":false,
		"price":27, "damage":0, "stamina":0, "mana":0, "ticks":0, "reach":0.0, "defense":2},
}

const MODELS := {
	"pyre_axe":"res://art/weapons/axe_B.gltf",
	"oath_blade":"res://art/weapons/sword_D.gltf",
	"star_staff":"res://art/weapons/staff_B.gltf",
	"thorn_bow":"res://art/weapons/bow_B_withString.gltf",
	"dusk_dagger":"res://art/weapons/dagger_B.gltf",
	"grave_wand":"res://art/weapons/wand_A.gltf",
	"":"res://art/weapons/sword_A.gltf",
	"guard_sword":"res://art/weapons/sword_B.gltf",
	"duelist_rapier":"res://art/weapons/sword_C.gltf",
	"rune_sword":"res://art/weapons/sword_D.gltf",
	"greatsword":"res://art/weapons/sword_E.gltf",
	"wood_axe":"res://art/weapons/axe_A.gltf",
	"raider_axe":"res://art/weapons/axe_B.gltf",
	"bearded_axe":"res://art/weapons/axe_C.gltf",
	"forge_hammer":"res://art/weapons/hammer_A.gltf",
	"iron_mace":"res://art/weapons/hammer_B.gltf",
	"war_hammer":"res://art/weapons/hammer_C.gltf",
	"scout_dagger":"res://art/weapons/dagger_A.gltf",
	"hooked_dagger":"res://art/weapons/dagger_B.gltf",
	"brass_knuckles":"res://art/weapons/fistweapon_A.gltf",
	"claw_knuckles":"res://art/weapons/fistweapon_B.gltf",
	"hunting_bow":"res://art/weapons/bow_A_withString.gltf",
	"war_bow":"res://art/weapons/bow_B_withString.gltf",
	"watch_spear":"res://art/weapons/spear_A.gltf",
	"watch_halberd":"res://art/weapons/halberd.gltf",
	"ash_staff":"res://art/weapons/staff_A.gltf",
	"ember_staff":"res://art/weapons/staff_B.gltf",
	"spark_wand":"res://art/weapons/wand_A.gltf",
	"buckler":"res://art/weapons/shield_A.gltf",
	"guard_shield":"res://art/weapons/shield_B.gltf",
	"tower_shield":"res://art/weapons/shield_C.gltf",
	"march_sword":"res://art/weapons/medieval/march_sword.scn",
	"march_axe":"res://art/weapons/medieval/march_axe.scn",
	"march_mace":"res://art/weapons/medieval/march_mace.scn",
	"round_shield":"res://art/weapons/medieval/round_shield.scn",
	"kite_shield":"res://art/weapons/medieval/kite_shield.scn",
}
const ARROWS := {
	"thorn_bow":"res://art/weapons/arrow_B.gltf",
	"hunting_bow":"res://art/weapons/arrow_A.gltf",
	"war_bow":"res://art/weapons/arrow_B.gltf"
}

static func id_for(item: String) -> String:
	var id := item.get_slice("~",0)
	return id if STATS.has(id) else ""

static func silhouette(item: String) -> String:
	var id := id_for(item)
	return SILHOUETTES.get(id,id)

static func stats(item: String) -> Dictionary:
	return STATS[id_for(item)]

# Grip describes animation only. A thrusting rapier or spear still uses strength.
static func scaling(item: String) -> String:
	var id := item.get_slice("~",0)
	if not STATS.has(id): return ""
	match STATS[id].kind:
		"magic": return "spell_power"
		"bow": return "dexterity"
		"melee": return "dexterity" if silhouette(id) in ["scout_dagger","hooked_dagger"] else "strength"
		_: return ""

static func can_use_shield(item: String) -> bool:
	var weapon := stats(item)
	return weapon.kind != "shield" and not weapon.two_handed

static func compatible_offhand(main: String, offhand: String) -> String:
	var id := id_for(offhand)
	return id if not id.is_empty() and stats(id).kind == "shield" and can_use_shield(main) else ""

static func model(item: String) -> Node3D:
	var id := id_for(item)
	var scene: PackedScene = load(MODELS[id])
	var instance := scene.instantiate() as Node3D
	if SILHOUETTES.has(id): LegendaryVisual.apply(instance,id)
	return instance

# The pivot points along local -Z for Node3D.look_at; the original arrow mesh points along +Z.
static func arrow_model(item: String) -> Node3D:
	var pivot := Node3D.new()
	var scene: PackedScene = load(ARROWS[id_for(item)])
	var arrow: Node3D = scene.instantiate()
	if id_for(item) == "thorn_bow": LegendaryVisual.tint(arrow,"thorn_bow")
	arrow.rotation.y = PI
	pivot.add_child(arrow)
	return pivot
