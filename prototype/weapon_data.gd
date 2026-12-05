extends RefCounted

# Attack timings use the same 20 Hz ticks as the authoritative simulation.
const STATS := {
	"":{"name":"Miecz","damage":0,"stamina":3,"ticks":9,"price":0},
	"guard_sword":{"name":"Strażniczy miecz","damage":1,"stamina":3,"ticks":10,"price":14},
	"raider_axe":{"name":"Topór łupieżcy","damage":2,"stamina":4,"ticks":12,"price":22},
	"iron_mace":{"name":"Buzdygan kowala","damage":3,"stamina":5,"ticks":15,"price":30}
}
const MODELS := {
	"":"res://art/characters/adventurers/Sword.glb",
	"guard_sword":"res://art/weapons/sword_B.gltf",
	"raider_axe":"res://art/weapons/axe_B.gltf",
	"iron_mace":"res://art/weapons/hammer_B.gltf"
}

static func id_for(item: String) -> String:
	var id := item.get_slice("~",0)
	return id if STATS.has(id) else ""

static func stats(item: String) -> Dictionary:
	return STATS[id_for(item)]

static func model(item: String) -> Node3D:
	var scene: PackedScene = load(MODELS[id_for(item)])
	return scene.instantiate()
