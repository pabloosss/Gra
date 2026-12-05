FREE PIXEL RPG WEAPON & GEAR ICONS
==================================

120 pixel art icons of RPG weapons and gear, each drawn at 16x16 AND at
32x32 (two hand-tuned sizes, not a resize), in 4 versions: plain
(transparent) and inside a common, rare or epic inventory slot. Free for
personal and commercial games. Made by Willosuna.

  >> PLEASE RATE IT: a quick rating on the itch.io page is the best way to
     support this pack and it keeps the free packs coming:
     https://willosuna.itch.io/free-pixel-rpg-weapons-icons

WANT MORE?
  1500+ Pixel RPG Icons - weapons, armor, potions, food, gems, skills:
    https://willosuna.itch.io/pixel-rpg-icons
  Willosuna All-in-One - every Willosuna pack in one download:
    https://willosuna.itch.io/willosuna-all-in-one
  Bonus file on the same page (pay $1.99 or more): all 120 icons with a
  6-frame shine animation, in every size and version.

THE ICONS (8 categories x 15)
  swords (15)
    short_sword, long_sword, broadsword, rapier, curved_blade, greatsword,
    falchion, flame_sword, crystal_sword, bone_sword, golden_sword,
    rune_blade, cutlass, holy_sword, frost_sword
  axes (15)
    hatchet, woodcutter_axe, battle_axe, double_axe, bearded_axe, great_axe,
    throwing_axe, crescent_axe, obsidian_axe, golden_axe, frost_axe,
    bone_axe, spiked_war_axe, crystal_axe, flame_axe
  bows (15)
    short_bow, long_bow, recurve_bow, hunter_bow, elven_bow, bone_bow,
    golden_bow, flame_bow, frost_bow, shadow_bow, composite_bow, vine_bow,
    crossbow, heavy_crossbow, hand_crossbow
  staffs (15)
    apprentice_staff, orb_staff, crystal_staff, moon_staff, fire_staff,
    frost_staff, druid_staff, skull_staff, star_staff, ringed_staff,
    arcane_staff, magic_wand, royal_scepter, storm_staff, shepherd_staff
  shields (15)
    wooden_buckler, round_shield, kite_shield, heater_shield, tower_shield,
    spiked_shield, hex_shield, dragon_scale_shield, holy_shield,
    skull_shield, crystal_shield, sun_aegis, frost_shield, druid_shield,
    flame_shield
  helmets (15)
    leather_cap, iron_helm, great_helm, horned_helm, winged_helm,
    knight_helm, royal_crown, wizard_hat, ranger_hood, crested_helm,
    skull_helm, gold_circlet, frost_helm, golden_helm, dark_helm
  rings (15)
    iron_band, ruby_ring, sapphire_ring, emerald_ring, amethyst_ring,
    diamond_ring, signet_ring, twin_band, obsidian_ring, bone_ring,
    copper_ring, triple_gem_ring, flame_ring, frost_ring, rune_ring
  potions (15)
    strength_potion, defense_potion, speed_potion, mana_elixir,
    vitality_elixir, poison_vial, fire_resist_potion, frost_resist_potion,
    luck_potion, stamina_tonic, invisibility_potion, giant_brew,
    night_vision_potion, berserk_brew, holy_water

RARITY BORDERS
  common  #969eaa   rare  #408cff   epic  #b45cff

FOLDERS
  icons/<16px|32px>/<x1|x2|x4>/<plain|common|rare|epic>/<category>/
                     one PNG per icon (2880 files)
  sheets/<16px|32px>/<x1|x2|x4>/<variant>.png   all icons on one sheet,
                     12 columns x 10 rows, same order as the list above
  sheets/.../<variant>.json   frame rectangles (TexturePacker hash format:
                     Phaser, Defold, GameMaker importers, Unity plugins)
  slots/             the empty common, rare and epic slots
  atlas.json         name, category, index and rectangle of every icon
  godot/weapon_icons.gd     WeaponIcons class: get an icon by name
  godot/atlas_textures/     a ready AtlasTexture (.tres) for every icon,
                            size and version (960 files)
  godot/icon_demo.tscn      a scene that shows them all
  preview.png        every icon at 2x

HOW TO USE
  Godot 4:  copy the folder "free_pixel_rpg_weapons_icons" to the root of
            your project (res://free_pixel_rpg_weapons_icons/).
            In code: WeaponIcons.get_icon("long_sword", 32, "rare")
            returns an AtlasTexture for a TextureRect, Button or Sprite2D.
            Or drag a .tres from godot/atlas_textures/ into any texture
            slot. Set Texture Filter to Nearest.
  Unity:    import a sheet, Sprite Mode Multiple, Filter Point, Compression
            None, Slice Grid By Cell Size 16x16 or 32x32 (x1), or use the
            single PNGs.
  GameMaker / RPG Maker / others: use the single PNGs or the sheets.
  Keep integer scales (x2, x3, x4) for crisp pixels.

LICENSE
  Personal and commercial use, royalty free, no attribution required.
  Do not resell or redistribute the files as an asset pack. See LICENSE.txt.
