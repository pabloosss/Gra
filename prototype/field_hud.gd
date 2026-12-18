extends Control

const CryptTheme := preload("res://crypt_theme.gd")
const Gear := preload("res://gear.gd")
const Economy := preload("res://economy.gd")
const WeaponData := preload("res://weapon_data.gd")
const Vitals := preload("res://vitals.gd")
const Classes := preload("res://hero_classes.gd")
const Necromancy := preload("res://necromancy.gd")
const Talents := preload("res://talents.gd")
const TalentIcon := preload("res://talent_icon.gd")
const TICKS_PER_SECOND := float(preload("res://talent_combat.gd").SECOND)
const Emblems := preload("res://stat_emblems.gd")
const Journey := preload("res://journey.gd")
const MUTED := Color("#cebfab")
const PANEL_COLOR := Color("#19171af2")
const EDGE := Color("#896b49")
const BRASS := Color("#dcb878")
const AMBER := Color("#ffda8f")

class Effect extends PanelContainer:
	var symbol: TalentIcon
	var value := Label.new()

	func _init(id: String):
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		custom_minimum_size.x = {"leech":125,"interrupt":142,"block":122,"nova":126,"drain":118,"rage":76}.get(id,109)
		add_theme_stylebox_override("panel",CryptTheme.surface(PANEL_COLOR,EDGE,5))
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation",4)
		add_child(line)
		symbol = TalentIcon.new(id)
		symbol.custom_minimum_size = Vector2(20,20)
		line.add_child(symbol)
		value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value.add_theme_font_size_override("font_size",12)
		line.add_child(value)
		hide()

	func display(words: String, tint: Color):
		if value.text != words: value.text = words
		if value.self_modulate != tint: value.self_modulate = tint

	func cooldown(id: String, ticks: int):
		var title: String = Talents.NODES[id].title
		symbol.talent = id
		if ticks > 0: display("%s %d s" % [title,ceili(ticks / TICKS_PER_SECOND)],MUTED)
		else: display(title,Color("#9ceac4"))

var talent_prompt := HBoxContainer.new()
var talent_points := Label.new()
var effects := HFlowContainer.new()
var dodge := Effect.new("dodge")
var leech := Effect.new("leech")
var frenzy := Effect.new("frenzy")
var interrupt := Effect.new("interrupt")
var parry := Effect.new("block")
var rage := Effect.new("rage")
var barrage := Effect.new("barrage")
var flicker := Effect.new("flicker")
var nova := Effect.new("nova")
var drain := Effect.new("drain")
var bone := Effect.new("bone")
var grave := Effect.new("grave")
var lich := Effect.new("lich")
var location_card := PanelContainer.new()
var quest_card := PanelContainer.new()
var objective := Label.new()
var quest_title := Label.new()
var area := Label.new()
var region_status := Label.new()
var experience := ProgressBar.new()
var last_xp := -1
var fps := Label.new()
var online := Label.new()
var reward_notice := Label.new()
var prompt := PanelContainer.new()
var prompt_key := Label.new()
var prompt_text := Label.new()
var vitals := Vitals.new()
var belt := VBoxContainer.new()
var belt_title := Label.new()
var slots: Array[PanelContainer] = []
var recovery_labels: Array[Label] = []
var recovery_ticks := 0
var summon_status := HBoxContainer.new()
var summon_caption := Label.new()
var summon_cost := Label.new()
var summon_clock := Label.new()
var summon_icon: TextureRect
var quantity := Label.new()
var supplies := Label.new()
var chosen_weapon := -1
var melee_icon: TextureRect
var melee_item := ""
var amber_frame: StyleBoxFlat
var plain_frame: StyleBoxFlat
var summon_frame := CryptTheme.surface(Color("#12332ef5"),Color("#6ce5c5"),3)
var panel_font := CryptTheme.heading_font()

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	build_location()
	build_quest()
	build_prompt()
	build_belt()
	add_child(vitals)
	add_child(effects)
	effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effects.alignment = FlowContainer.ALIGNMENT_CENTER
	effects.add_theme_constant_override("h_separation",4)
	effects.add_theme_constant_override("v_separation",4)
	effects.grow_vertical = Control.GROW_DIRECTION_BEGIN
	effects.minimum_size_changed.connect(func(): effects.size.y = 0)
	for badge in [dodge,parry,bone,grave,lich,rage,barrage,flicker,nova,drain,leech,frenzy,interrupt]:
		effects.add_child(badge)
	add_child(reward_notice)
	label(reward_notice,14,CryptTheme.GOLD)
	reward_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward_notice.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	reward_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward_notice.add_theme_constant_override("outline_size",5)
	resized.connect(place_panels)
	place_panels()
	hide()

func label(node: Label, pixels: int, color: Color):
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size",pixels)
	node.add_theme_color_override("font_color",color)

func card(node: PanelContainer, pad := 11):
	add_child(node)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin := CryptTheme.surface(PANEL_COLOR,EDGE,pad)
	skin.set_corner_radius_all(1)
	skin.shadow_color = Color("#07050968")
	skin.shadow_size = 2
	node.add_theme_stylebox_override("panel",skin)
	node.draw.connect(draw_trim.bind(node))
	node.resized.connect(node.queue_redraw)

func draw_trim(node: Control):
	# A double bevel runs into a brass lozenge on either side of the header.
	var width := node.size.x
	var tint := Color("#dcb87877")
	node.draw_line(Vector2(5,2),Vector2(width-5,2),tint,0.8,true)
	for x in [5.0,width-5.0]:
		var origin := Vector2(x,5)
		node.draw_set_transform(origin,PI/4)
		node.draw_rect(Rect2(-1.5,-1.5,3,3),BRASS)
	node.draw_set_transform(Vector2.ZERO)

func keycap(node: Label, key: String):
	label(node,12,CryptTheme.GOLD)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.custom_minimum_size = Vector2(22,18)
	node.text = key
	var frame := CryptTheme.surface(Color("#302526"),Color("#987648"),0)
	node.add_theme_stylebox_override("normal",frame)

func icon(parent: Control, texture: Texture2D, pixels: int) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.custom_minimum_size = Vector2.ONE*pixels
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect

func build_location():
	card(location_card,12)
	location_card.minimum_size_changed.connect(func(): location_card.size.y = 0)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",3)
	location_card.add_child(stack)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation",6)
	stack.add_child(name_row)
	icon(name_row,Emblems.icon("map"),22)
	label(area,17,CryptTheme.PAPER)
	area.add_theme_font_override("font",panel_font)
	area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	area.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_row.add_child(area)
	var map_key := Label.new()
	keycap(map_key,"M")
	name_row.add_child(map_key)
	label(region_status,12,BRASS)
	region_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(region_status)
	experience.show_percentage = false
	experience.mouse_filter = Control.MOUSE_FILTER_IGNORE
	experience.custom_minimum_size.y = 4
	experience.add_theme_stylebox_override("background",CryptTheme.surface(Color("#09090c"),Color("#534330"),0))
	experience.add_theme_stylebox_override("fill",CryptTheme.surface(Color("#d19249"),Color("#f8c578"),0))
	stack.add_child(experience)
	var telemetry := HBoxContainer.new()
	telemetry.custom_minimum_size.y = 18
	telemetry.add_theme_constant_override("separation",8)
	stack.add_child(telemetry)
	label(online,11,MUTED)
	telemetry.add_child(online)
	label(fps,11,MUTED)
	telemetry.add_child(fps)
	telemetry.add_child(talent_prompt)
	talent_prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	talent_prompt.alignment = BoxContainer.ALIGNMENT_END
	talent_prompt.add_theme_constant_override("separation",5)
	var talent_key := Label.new()
	keycap(talent_key,"T")
	talent_prompt.add_child(talent_key)
	label(talent_points,12,AMBER)
	talent_prompt.add_child(talent_points)
	talent_prompt.hide()

func build_quest():
	card(quest_card,12)
	quest_card.minimum_size_changed.connect(func(): quest_card.size.y = 0)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",4)
	quest_card.add_child(stack)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation",6)
	stack.add_child(title_row)
	icon(title_row,Emblems.icon("journal"),22)
	label(quest_title,17,AMBER)
	quest_title.add_theme_font_override("font",panel_font)
	quest_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quest_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_row.add_child(quest_title)
	var journal_key := Label.new()
	keycap(journal_key,"J")
	title_row.add_child(journal_key)
	var trim := TextureRect.new()
	trim.texture = preload("res://art/menu/rule.svg")
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	trim.stretch_mode = TextureRect.STRETCH_SCALE
	trim.custom_minimum_size.y = 7
	trim.modulate = Color("#e6cca7d3")
	stack.add_child(trim)
	label(objective,14,CryptTheme.PAPER)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(objective)

func build_prompt():
	card(prompt)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.grow_vertical = Control.GROW_DIRECTION_BOTH
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation",9)
	prompt.add_child(line)
	keycap(prompt_key,"E")
	line.add_child(prompt_key)
	label(prompt_text,15,CryptTheme.PAPER)
	line.add_child(prompt_text)
	prompt.hide()

func build_belt():
	add_child(belt)
	belt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	belt.add_theme_constant_override("separation",3)
	belt.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	belt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var purse := HBoxContainer.new()
	purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	purse.alignment = BoxContainer.ALIGNMENT_END
	purse.add_theme_constant_override("separation",5)
	belt.add_child(purse)
	summon_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summon_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summon_status.add_theme_constant_override("separation",3)
	purse.add_child(summon_status)
	label(summon_caption,12,Color("#91f1d5"))
	summon_caption.add_theme_constant_override("outline_size",5)
	summon_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summon_caption.clip_text = true
	summon_status.add_child(summon_caption)
	icon(summon_status,Emblems.icon("max_mana"),14)
	label(summon_cost,13,Color.WHITE)
	summon_cost.text = str(Necromancy.COST)
	summon_cost.add_theme_constant_override("outline_size",5)
	summon_status.add_child(summon_cost)
	summon_status.hide()
	icon(purse,Emblems.icon("coin"),16)
	label(supplies,13,AMBER)
	supplies.add_theme_constant_override("outline_size",5)
	purse.add_child(supplies)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation",5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	belt.add_child(row)
	plain_frame = CryptTheme.surface(Color("#161317f5"),Color("#a38355"),3)
	amber_frame = CryptTheme.surface(Color("#4b3022f7"),AMBER,3)
	amber_frame.set_border_width_all(2)
	amber_frame.shadow_color = Color("#ffac3a8a")
	amber_frame.shadow_size = 3
	var items := [Emblems.icon("strength"),Emblems.icon("fireball"),Emblems.icon("summon"),Emblems.icon("potion")]
	for i in items.size():
		var slot := PanelContainer.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.custom_minimum_size = Vector2(56,53)
		slot.add_theme_stylebox_override("panel",plain_frame)
		slots.append(slot)
		row.add_child(slot)
		var overlay := Control.new()
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(overlay)
		var item := icon(overlay,items[i],28)
		if i == 0: melee_icon = item
		item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		item.offset_left = 4
		item.offset_top = 4
		item.offset_right = -2
		item.offset_bottom = -3
		var shortcut := Label.new()
		keycap(shortcut,["1","2","3","Q"][i])
		shortcut.custom_minimum_size = Vector2(16,15)
		shortcut.position = Vector2(-4,-2)
		overlay.add_child(shortcut)
		if i < 3:
			var countdown := summon_clock if i == 2 else Label.new()
			label(countdown,16,CryptTheme.PAPER)
			countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			countdown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			countdown.add_theme_stylebox_override("normal",CryptTheme.surface(Color("#100e10ce"),Color.TRANSPARENT,0))
			overlay.add_child(countdown)
			countdown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			countdown.hide()
			if i == 2:
				summon_icon = item
				slot.hide()
				overlay.move_child(shortcut,-1)
			else:
				recovery_labels.append(countdown)
		else:
			label(quantity,13,CryptTheme.PAPER)
			quantity.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			quantity.add_theme_constant_override("outline_size",5)
			overlay.add_child(quantity)
			quantity.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			quantity.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			quantity.offset_right = -1
	label(belt_title,13,CryptTheme.PAPER)
	belt_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	belt_title.add_theme_constant_override("outline_size",5)
	belt.add_child(belt_title)

func set_recovery(ticks: int, step: float):
	if ticks == recovery_ticks: return
	recovery_ticks = ticks
	for countdown in recovery_labels:
		countdown.visible = ticks > 0
		if ticks > 0: countdown.text = "%.1f" % (ceilf(ticks * (step * 10.0)) / 10.0)

func place_panels():
	var compact := size.x < 660
	var inset := 8 if compact else 16
	var quest_width := clampf(size.x*0.32,280,350)
	if compact: quest_width = minf(size.x-inset*2,310.0)
	location_card.position = Vector2(inset,inset)
	location_card.size = Vector2(minf(size.x-inset*2,292.0 if compact else 308.0),0)
	var quest_y := inset+location_card.size.y+6.0 if compact else float(inset)
	quest_card.position = Vector2(inset if compact else size.x-inset-quest_width,quest_y)
	quest_card.size = Vector2(quest_width,0)
	vitals.size = Vector2(clampf(size.x*0.235,200,265),Vitals.HEIGHT)
	vitals.position = Vector2(inset,size.y-inset-vitals.size.y)
	belt.size = belt.get_combined_minimum_size()
	belt.position = Vector2(size.x-inset-belt.size.x,size.y-inset-belt.size.y)
	# Wrap above the bottom edge when the HUD scale leaves less room between panels.
	var left := vitals.position.x + vitals.size.x + 8
	effects.size = Vector2(belt.position.x-left-8,0)
	effects.position = Vector2(left,size.y-inset-effects.size.y)
	align_prompt()
	reward_notice.position = Vector2(inset,size.y-198)
	reward_notice.size = Vector2(size.x-inset*2,47)

func align_prompt():
	prompt.size = prompt.get_combined_minimum_size()
	prompt.position = Vector2((size.x-prompt.size.x)*0.5,size.y-(144 if size.x < 760 else 132))

func refresh(p: Dictionary, region: String, zone: String, title: String, task: String, peers: int, safe: bool):
	vitals.refresh(p)
	refresh_talents(p)
	refresh_summons(p,safe)
	quest_card.visible = not title.is_empty()
	if area.text != region:
		area.text = region
		experience.visible = region != Journey.Cave.TITLE
	if region_status.text != zone: region_status.text = zone
	var xp: int = p.get("xp",0)
	if last_xp != xp:
		last_xp = xp
		var score := Journey.level_xp(xp)
		experience.value = 100.0 if score.y == 0 else 100.0 * score.x / score.y
	var player_count := ("Azyl   ·   " if safe else "") + "Online %d" % peers
	if online.text != player_count: online.text = player_count
	var resources := "%d złota" % p.gold
	if supplies.text != resources: supplies.text = resources
	var item_count := str(p.potions)
	if quantity.text != item_count:
		quantity.text = item_count
		slots[3].modulate = Color.WHITE if p.potions > 0 else MUTED.darkened(0.35)
	if quest_title.text != title or objective.text != task:
		quest_title.text = title
		objective.text = task

func refresh_summons(p: Dictionary, safe: bool):
	var shown: bool = Classes.id(p) == "necromancer" and p.hp > 0
	var slot := slots[2]
	if shown != slot.visible:
		slot.visible = shown
		summon_status.visible = shown
		# Switching heroes changes the width available for talent badges.
		place_panels.call_deferred()
	if not shown: return
	var count: int = p.get("summons",[]).size()
	var remaining := ceili(p.get("summon_time",0)/TICKS_PER_SECOND)
	var caption := "Straż umarłych"
	if count > 0 and remaining > 0:
		caption = "Straż %d/%d · %d s" % [count,Necromancy.COUNT,remaining]
	if summon_caption.text != caption: summon_caption.text = caption
	var wait := maxi(p.get("summon_cooldown",0),recovery_ticks)
	var enough: bool = p.mana >= Necromancy.COST
	var ready := not safe and enough and wait <= 0
	var frame := summon_frame if ready else plain_frame
	if slot.get_theme_stylebox("panel") != frame: slot.add_theme_stylebox_override("panel",frame)
	summon_icon.self_modulate = Color.WHITE if ready else MUTED.darkened(0.35)
	summon_cost.self_modulate = Color("#98d6ff") if enough else Color("#ff988b")
	summon_clock.visible = wait > 0
	if wait > 0:
		var value := "%d s" % ceili(wait/TICKS_PER_SECOND) if wait >= TICKS_PER_SECOND else "%.1f" % (ceilf(wait*10/TICKS_PER_SECOND)/10.0)
		if summon_clock.text != value: summon_clock.text = value

func refresh_talents(p: Dictionary):
	var free := Talents.available(p)
	talent_prompt.visible = free > 0 and p.hp > 0
	if talent_prompt.visible: talent_points.text = "Talenty +%d" % free
	var learned: Array = p.get("talents",[]) if p.hp > 0 else []
	dodge.visible = "dodge" in learned
	leech.visible = "leech" in learned
	frenzy.visible = "frenzy" in learned
	interrupt.visible = "interrupt" in learned
	if dodge.visible:
		var veil := ceili(p.get("veil_ticks",0) / TICKS_PER_SECOND)
		var wait := ceili(p.get("dodge_ticks",0) / TICKS_PER_SECOND)
		dodge.symbol.talent = "veil" if veil > 0 else "dodge"
		if veil > 0: dodge.display("Zasłona %d s" % veil,Color("#82e9ef"))
		elif wait > 0: dodge.display("Unik %d s" % wait,MUTED)
		else: dodge.display("Unik gotowy",Color("#9ceac4"))
	if leech.visible: leech.cooldown("leech",p.get("leech_ticks",0))
	if frenzy.visible:
		var combo: int = p.get("combo",0)
		if combo == 2: frenzy.display("Seria 2/3 · ×2",CryptTheme.GOLD)
		else: frenzy.display("Seria %d/3" % combo,CryptTheme.PAPER)
	if interrupt.visible: interrupt.cooldown("interrupt",p.get("interrupt_ticks",0))

	var main: String = p.get("melee_weapon",melee_item)
	var aegis := ceili(p.get("aegis_ticks",0) / TICKS_PER_SECOND) if "aegis" in learned else 0
	# Bastion takes over the parry badge during the short immunity window.
	parry.visible = aegis > 0 or ("block" in learned and not WeaponData.compatible_offhand(main,p.get("offhand","")).is_empty())
	if aegis > 0:
		parry.symbol.talent = "aegis"
		parry.display("Bastion %d s" % aegis,Color("#82e9ef"))
	elif parry.visible: parry.cooldown("block",p.get("block_ticks",0))
	rage.visible = "rage" in learned and p.hp*2 <= p.max_hp and WeaponData.stats(main).kind == "melee"
	if rage.visible: rage.display("Szał",Color("#ff9775"))
	barrage.visible = "barrage" in learned and WeaponData.stats(main).kind == "bow"
	if barrage.visible:
		var count: int = p.get("barrage_count",0)
		if count == 2: barrage.display("Salwa 2/3 · ×2",CryptTheme.GOLD)
		else: barrage.display("Salwa %d/3" % count,CryptTheme.PAPER)
	flicker.visible = "flicker" in learned and p.get("flicker_ticks",0) > 0
	if flicker.visible: flicker.display("Krok cienia %d s" % ceili(p.flicker_ticks/TICKS_PER_SECOND),Color("#edb7ff"))
	nova.visible = "nova" in learned
	if nova.visible: nova.cooldown("nova",p.get("nova_ticks",0))
	drain.visible = "drain" in learned
	if drain.visible: drain.cooldown("drain",p.get("drain_ticks",0))
	bone.visible = "bone" in learned and p.get("bone_shield",false)
	if bone.visible: bone.display("Kościany pancerz",Color("#edb7ff"))
	grave.visible = "grave" in learned and p.get("grave_ticks",0) > 0
	if grave.visible: grave.display("Całun %d s" % ceili(p.grave_ticks/TICKS_PER_SECOND),Color("#8dedcf"))
	lich.visible = "lich" in learned
	if lich.visible:
		if p.get("lich_ticks",0) == 0 and p.mana < 4: lich.display("Brak many",MUTED)
		else: lich.cooldown("lich",p.get("lich_ticks",0))

func set_action(key: String, action: String):
	if prompt_text.text == action and prompt_key.text == key: return
	prompt_key.text = key
	prompt_text.text = action
	prompt.visible = not action.is_empty()
	align_prompt()

func set_weapon(code: int, safe: bool, alive: bool, item_id := "", stamina := INF, mana := INF):
	if item_id != melee_item:
		melee_item = item_id
		melee_icon.texture = Emblems.icon("strength") if item_id.is_empty() else Gear.texture(item_id)
	if chosen_weapon != code and not slots.is_empty():
		for i in 2:
			slots[i].add_theme_stylebox_override("panel",amber_frame if i == code else plain_frame)
		chosen_weapon = code
	belt.visible = alive
	var stats := WeaponData.stats(melee_item)
	slots[0].modulate = Color.WHITE if stamina >= stats.stamina and mana >= stats.mana else MUTED.darkened(0.35)
	slots[1].modulate = Color.WHITE if mana >= Economy.CAST_COST else MUTED.darkened(0.35)
	var text := "Broń schowana" if safe else (str(stats.name) if code == 0 else "Kula ognia")
	if belt_title.text != text: belt_title.text = text

func make_plate(actor:Node3D, tint:Color):
	var plate := preload("res://health_plate.gd").new()
	plate.z_index = -1
	add_child(plate)
	plate.top_cards.assign([location_card,quest_card])
	plate.setup(actor,tint)
	actor.set_meta("plate",plate)
