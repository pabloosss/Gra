extends RefCounted
class_name WeaponIcons

const ROOT := "res://free_pixel_rpg_weapons_icons"
const COLUMNS := 12
const NAMES: PackedStringArray = ["short_sword", "long_sword", "broadsword", "rapier", "curved_blade", "greatsword", "falchion", "flame_sword", "crystal_sword", "bone_sword", "golden_sword", "rune_blade", "cutlass", "holy_sword", "frost_sword", "hatchet", "woodcutter_axe", "battle_axe", "double_axe", "bearded_axe", "great_axe", "throwing_axe", "crescent_axe", "obsidian_axe", "golden_axe", "frost_axe", "bone_axe", "spiked_war_axe", "crystal_axe", "flame_axe", "short_bow", "long_bow", "recurve_bow", "hunter_bow", "elven_bow", "bone_bow", "golden_bow", "flame_bow", "frost_bow", "shadow_bow", "composite_bow", "vine_bow", "crossbow", "heavy_crossbow", "hand_crossbow", "apprentice_staff", "orb_staff", "crystal_staff", "moon_staff", "fire_staff", "frost_staff", "druid_staff", "skull_staff", "star_staff", "ringed_staff", "arcane_staff", "magic_wand", "royal_scepter", "storm_staff", "shepherd_staff", "wooden_buckler", "round_shield", "kite_shield", "heater_shield", "tower_shield", "spiked_shield", "hex_shield", "dragon_scale_shield", "holy_shield", "skull_shield", "crystal_shield", "sun_aegis", "frost_shield", "druid_shield", "flame_shield", "leather_cap", "iron_helm", "great_helm", "horned_helm", "winged_helm", "knight_helm", "royal_crown", "wizard_hat", "ranger_hood", "crested_helm", "skull_helm", "gold_circlet", "frost_helm", "golden_helm", "dark_helm", "iron_band", "ruby_ring", "sapphire_ring", "emerald_ring", "amethyst_ring", "diamond_ring", "signet_ring", "twin_band", "obsidian_ring", "bone_ring", "copper_ring", "triple_gem_ring", "flame_ring", "frost_ring", "rune_ring", "strength_potion", "defense_potion", "speed_potion", "mana_elixir", "vitality_elixir", "poison_vial", "fire_resist_potion", "frost_resist_potion", "luck_potion", "stamina_tonic", "invisibility_potion", "giant_brew", "night_vision_potion", "berserk_brew", "holy_water"]
const CATEGORIES: Dictionary = {"short_sword": "swords", "long_sword": "swords", "broadsword": "swords", "rapier": "swords", "curved_blade": "swords", "greatsword": "swords", "falchion": "swords", "flame_sword": "swords", "crystal_sword": "swords", "bone_sword": "swords", "golden_sword": "swords", "rune_blade": "swords", "cutlass": "swords", "holy_sword": "swords", "frost_sword": "swords", "hatchet": "axes", "woodcutter_axe": "axes", "battle_axe": "axes", "double_axe": "axes", "bearded_axe": "axes", "great_axe": "axes", "throwing_axe": "axes", "crescent_axe": "axes", "obsidian_axe": "axes", "golden_axe": "axes", "frost_axe": "axes", "bone_axe": "axes", "spiked_war_axe": "axes", "crystal_axe": "axes", "flame_axe": "axes", "short_bow": "bows", "long_bow": "bows", "recurve_bow": "bows", "hunter_bow": "bows", "elven_bow": "bows", "bone_bow": "bows", "golden_bow": "bows", "flame_bow": "bows", "frost_bow": "bows", "shadow_bow": "bows", "composite_bow": "bows", "vine_bow": "bows", "crossbow": "bows", "heavy_crossbow": "bows", "hand_crossbow": "bows", "apprentice_staff": "staffs", "orb_staff": "staffs", "crystal_staff": "staffs", "moon_staff": "staffs", "fire_staff": "staffs", "frost_staff": "staffs", "druid_staff": "staffs", "skull_staff": "staffs", "star_staff": "staffs", "ringed_staff": "staffs", "arcane_staff": "staffs", "magic_wand": "staffs", "royal_scepter": "staffs", "storm_staff": "staffs", "shepherd_staff": "staffs", "wooden_buckler": "shields", "round_shield": "shields", "kite_shield": "shields", "heater_shield": "shields", "tower_shield": "shields", "spiked_shield": "shields", "hex_shield": "shields", "dragon_scale_shield": "shields", "holy_shield": "shields", "skull_shield": "shields", "crystal_shield": "shields", "sun_aegis": "shields", "frost_shield": "shields", "druid_shield": "shields", "flame_shield": "shields", "leather_cap": "helmets", "iron_helm": "helmets", "great_helm": "helmets", "horned_helm": "helmets", "winged_helm": "helmets", "knight_helm": "helmets", "royal_crown": "helmets", "wizard_hat": "helmets", "ranger_hood": "helmets", "crested_helm": "helmets", "skull_helm": "helmets", "gold_circlet": "helmets", "frost_helm": "helmets", "golden_helm": "helmets", "dark_helm": "helmets", "iron_band": "rings", "ruby_ring": "rings", "sapphire_ring": "rings", "emerald_ring": "rings", "amethyst_ring": "rings", "diamond_ring": "rings", "signet_ring": "rings", "twin_band": "rings", "obsidian_ring": "rings", "bone_ring": "rings", "copper_ring": "rings", "triple_gem_ring": "rings", "flame_ring": "rings", "frost_ring": "rings", "rune_ring": "rings", "strength_potion": "potions", "defense_potion": "potions", "speed_potion": "potions", "mana_elixir": "potions", "vitality_elixir": "potions", "poison_vial": "potions", "fire_resist_potion": "potions", "frost_resist_potion": "potions", "luck_potion": "potions", "stamina_tonic": "potions", "invisibility_potion": "potions", "giant_brew": "potions", "night_vision_potion": "potions", "berserk_brew": "potions", "holy_water": "potions"}

static var _sheets: Dictionary = {}


static func sheet(size: int = 32, variant: String = "plain", scale: int = 1) -> Texture2D:
	var key := "%d_%s_%d" % [size, variant, scale]
	if not _sheets.has(key):
		_sheets[key] = load("%s/sheets/%dpx/x%d/%s.png" % [ROOT, size, scale, variant])
	return _sheets[key]


static func region(icon_name: String, size: int = 32, scale: int = 1) -> Rect2:
	var i := NAMES.find(icon_name)
	if i < 0:
		return Rect2()
	var s := size * scale
	return Rect2((i % COLUMNS) * s, (i / COLUMNS) * s, s, s)


static func get_icon(icon_name: String, size: int = 32, variant: String = "plain", scale: int = 1) -> AtlasTexture:
	if NAMES.find(icon_name) < 0:
		push_warning("WeaponIcons: unknown icon " + icon_name)
		return null
	var t := AtlasTexture.new()
	t.atlas = sheet(size, variant, scale)
	t.region = region(icon_name, size, scale)
	return t


static func in_category(category: String) -> PackedStringArray:
	var out := PackedStringArray()
	for n in NAMES:
		if CATEGORIES.get(n, "") == category:
			out.append(n)
	return out
