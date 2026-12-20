extends Control

const L := preload("res://language.gd")
const Bindings := preload("res://bindings.gd")
const BELT_ACTIONS := ["weapon","fireball","skill","potion","skull"]
const CryptTheme := preload("res://crypt_theme.gd")
const Gear := preload("res://gear.gd")
const Economy := preload("res://economy.gd")
const WeaponData := preload("res://weapon_data.gd")
const Vitals := preload("res://vitals.gd")
const Combat := preload("res://combat_style.gd")
const CombatBar := preload("res://combat_bar.gd")
const Classes := preload("res://hero_classes.gd")
const Skills := preload("res://class_skills.gd")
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
		var title := L.t(Talents.NODES[id].title)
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
var protection := Effect.new("ward_allies")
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
var route_key := Label.new()
var show_tracker := true:
	set(value):
		show_tracker = value
		quest_card.visible = value and not quest_title.text.is_empty()
var area := Label.new()
var region_status := Label.new()
var experience := ProgressBar.new()
var trophies := preload("res://trophy_meter.gd").new()
var last_xp := -1
var fps := Label.new()
var online := Label.new()
var reward_notice := Label.new()
var maneuvers := CombatBar.new()
var combat_note := Label.new()
var top_cards: Array[Control] = [location_card,quest_card]
var in_refuge := true
var spark := false
var weapon_cost := 0
var swing_cost := 0
var prompt := PanelContainer.new()
var prompt_key := Label.new()
var prompt_text := Label.new()
var vitals := Vitals.new()
var belt := VBoxContainer.new()
var belt_title := Label.new()
var slots: Array[PanelContainer] = []
var belt_keys: Array[Label] = []
var recovery_labels: Array[Label] = []
var recovery_ticks := 0
var skill_status := HBoxContainer.new()
var skill_caption := Label.new()
var skill_cost := Label.new()
var skill_clock := Label.new()
var skill_icon: TextureRect
var skill_resource: TextureRect
var skill_meter := ColorRect.new()
var skill_class := ""
var quantity := Label.new()
var supplies := Label.new()
var chosen_weapon := -1
var melee_icon: TextureRect
var melee_item := ""
var amber_frame: StyleBoxFlat
var plain_frame: StyleBoxFlat
var skill_frame := CryptTheme.surface(Color.BLACK,AMBER,3)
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
	for badge in [protection,dodge,parry,bone,grave,lich,rage,barrage,flicker,nova,drain,leech,frenzy,interrupt]:
		effects.add_child(badge)
	add_child(maneuvers)
	add_child(combat_note)
	label(combat_note,14,Color.WHITE)
	combat_note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	combat_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combat_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	combat_note.add_theme_constant_override("outline_size",5)
	combat_note.hide()
	add_child(reward_notice)
	label(reward_notice,14,CryptTheme.GOLD)
	reward_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward_notice.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	reward_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reward_notice.add_theme_constant_override("outline_size",5)
	effects.resized.connect(align_prompt)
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
	node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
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
	stack.add_child(trophies)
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
	keycap(route_key,L.t("[K] Szlak"))
	title_row.add_child(route_key)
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

func set_route(active: bool):
	var title := L.t("[K] Szlak")
	if route_key.text != title: route_key.text = title
	route_key.modulate = Color("#ffcf6e") if active else Color("#bcafa3")

func build_prompt():
	card(prompt)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.grow_vertical = Control.GROW_DIRECTION_BOTH
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation",9)
	prompt.add_child(line)
	keycap(prompt_key,Bindings.keycap("interact"))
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
	icon(purse,Emblems.icon("coin"),16)
	label(supplies,13,AMBER)
	supplies.add_theme_constant_override("outline_size",5)
	purse.add_child(supplies)
	skill_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skill_status.add_theme_constant_override("separation",3)
	purse.add_child(skill_status)
	label(skill_caption,13,Color.WHITE)
	skill_caption.add_theme_constant_override("outline_size",5)
	skill_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skill_caption.clip_text = true
	skill_status.add_child(skill_caption)
	skill_resource = icon(skill_status,null,16)
	label(skill_cost,13,Color.WHITE)
	skill_cost.add_theme_constant_override("outline_size",5)
	skill_status.add_child(skill_cost)
	skill_frame.set_border_width_all(2)
	skill_frame.shadow_size = 3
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
	var items := [Emblems.icon("strength"),Emblems.icon("fireball"),null,Emblems.icon("potion"),Emblems.icon("skull")]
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
		keycap(shortcut,"")
		belt_keys.append(shortcut)
		shortcut.custom_minimum_size = Vector2(16,15)
		shortcut.position = Vector2(-4,-2)
		overlay.add_child(shortcut)
		if i < 3:
			var countdown := skill_clock if i == 2 else Label.new()
			label(countdown,16,CryptTheme.PAPER)
			countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			countdown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			countdown.add_theme_stylebox_override("normal",CryptTheme.surface(Color("#100e10ce"),Color.TRANSPARENT,0))
			overlay.add_child(countdown)
			countdown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			countdown.hide()
			if i == 2:
				skill_icon = item
				skill_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
				overlay.add_child(skill_meter)
				skill_meter.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
				skill_meter.offset_top = -4
				skill_meter.offset_bottom = -1
				skill_meter.hide()
				overlay.move_child(shortcut,-1)
			else:
				recovery_labels.append(countdown)
		elif i == 3:
			label(quantity,13,CryptTheme.PAPER)
			quantity.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			quantity.add_theme_constant_override("outline_size",5)
			overlay.add_child(quantity)
			quantity.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			quantity.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			quantity.offset_right = -1
	refresh_keys()
	label(belt_title,13,CryptTheme.PAPER)
	belt_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	belt_title.add_theme_constant_override("outline_size",5)
	belt.add_child(belt_title)

func refresh_keys():
	for i in belt_keys.size():
		var label_key := belt_keys[i]
		var key := Bindings.keycap(BELT_ACTIONS[i])
		if label_key.text == key: continue
		label_key.text = key
		label_key.add_theme_font_size_override("font_size",10 if key.length() > 2 else 12)
		label_key.reset_size()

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
	# Keep space for combat effects and the crosshair at 120% HUD scale.
	var slot_size := Vector2(44,44) if size.x < 880 else Vector2(56,53)
	for slot in slots: slot.custom_minimum_size = slot_size
	belt.size = belt.get_combined_minimum_size()
	belt.position = Vector2(size.x-inset-belt.size.x,size.y-inset-belt.size.y)
	# Wrap above the bottom edge when the HUD scale leaves less room between panels.
	var left := vitals.position.x + vitals.size.x + 8
	var room := maxf(0,belt.position.x-left-8)
	maneuvers.size = Vector2(minf(CombatBar.WIDTH,room),CombatBar.HEIGHT)
	maneuvers.position = Vector2(left+floorf((room-maneuvers.size.x)*0.5),size.y-inset-CombatBar.HEIGHT)
	effects.size = Vector2(room,0)
	effects.position.x = left
	reward_notice.size = Vector2(size.x-inset*2,47)
	reward_notice.position.x = inset
	# Keep space between the map and quest cards for feedback at high UI scales.
	combat_note.size = Vector2(clampf(quest_card.position.x-location_card.get_rect().end.x-8,148,260),24)
	align_effects()

func align_effects():
	var offset := 4 if maneuvers.visible else -CombatBar.HEIGHT
	effects.position.y = maneuvers.position.y-offset-effects.size.y
	align_prompt()

func align_prompt():
	prompt.size = prompt.get_combined_minimum_size()
	var top := minf(size.y-(144 if size.x < 760 else 132),effects.position.y-prompt.size.y-4)
	if (size.x+prompt.size.x)*0.5 > belt.position.x:
		top = minf(top,belt.position.y-prompt.size.y-4)
	prompt.position = Vector2((size.x-prompt.size.x)*0.5,top)
	reward_notice.position.y = minf(size.y-198,top-reward_notice.size.y-4)
	align_note()

func align_note():
	# Aim low, clear of enemy labels. With a reward and a full row of effects
	# use the gap between the top cards and reserve it for the same frames.
	var y := size.y*0.5+30
	var compact := not reward_notice.text.is_empty() and y+combat_note.size.y > reward_notice.position.y
	if compact != (combat_note in top_cards):
		if compact: top_cards.append(combat_note)
		else: top_cards.erase(combat_note)
	var x := size.x*0.5
	if compact:
		y = location_card.position.y
		x = (quest_card.position.x+location_card.get_rect().end.x)*0.5
	combat_note.position = Vector2(x-combat_note.size.x*0.5,y)

func combat(p: Dictionary, charge: float, guard: float, accent: Color, note: String):
	var was_shown := maneuvers.visible
	if chosen_weapon == 4 or in_refuge or p.get("hp",0) <= 0:
		maneuvers.hide()
		combat_note.hide()
	else:
		maneuvers.show_actions(Classes.id(p),p,charge,guard,accent,spark,weapon_cost)
		combat_note.visible = not note.is_empty()
		if combat_note.text != note: combat_note.text = note
		combat_note.self_modulate = accent.lightened(0.35)
	if was_shown != maneuvers.visible: align_effects()
	elif combat_note.visible: align_note()

func refresh(p: Dictionary, region: String, zone: String, title: String, task: String, peers: int, safe: bool):
	in_refuge = safe
	vitals.refresh(p)
	trophies.refresh(p,safe)
	refresh_keys()
	refresh_talents(p)
	refresh_skill(p,safe)
	quest_card.visible = show_tracker and not title.is_empty()
	if area.text != region:
		area.text = region
		experience.visible = region != L.t(Journey.Cave.TITLE)
	if region_status.text != zone: region_status.text = zone
	var xp: int = p.get("xp",0)
	if last_xp != xp:
		last_xp = xp
		var score := Journey.level_xp(xp)
		experience.value = 100.0 if score.y == 0 else 100.0 * score.x / score.y
	var player_count := (L.t("Azyl") + "   ·   " if safe else "") + "Online %d" % peers
	if online.text != player_count: online.text = player_count
	var resources := str(p.gold)
	if supplies.text != resources: supplies.text = resources
	var item_count := str(p.potions)
	if quantity.text != item_count:
		quantity.text = item_count
		slots[3].modulate = Color.WHITE if p.potions > 0 else MUTED.darkened(0.35)
	if quest_title.text != title or objective.text != task:
		quest_title.text = title
		objective.text = task

func refresh_skill(p: Dictionary, safe: bool):
	skill_status.visible = p.hp > 0
	if not skill_status.visible: return
	var id := Classes.id(p)
	var spec: Dictionary = Skills.SKILLS[id]
	var mana: bool = spec.resource == "mana"
	if skill_class != id:
		skill_class = id
		if chosen_weapon >= 0: refresh_hand(safe,p.get("stamina",0),p.get("mana",0))
		var art := "skill_" + id
		var accent := Emblems.tint(art)
		skill_icon.texture = Emblems.icon(art)
		skill_resource.texture = Emblems.icon("max_mana" if mana else "stamina")
		skill_cost.text = str(spec.cost)
		skill_caption.self_modulate = accent
		skill_meter.color = accent
		skill_frame.bg_color = accent.darkened(0.77)
		skill_frame.border_color = accent
		skill_frame.shadow_color = Color(accent,0.44)
	var caption := L.t(spec.name)
	var cooldown: int = p.get("skill_cooldown",p.get("summon_cooldown",0))
	if id == "necromancer":
		var count: int = p.get("summons",[]).size()
		var remaining := ceili(p.get("summon_time",0)/TICKS_PER_SECOND)
		if count > 0 and remaining > 0:
			caption = L.t("Straż %d/%d · %d s") % [count,p.get("summon_limit",Necromancy.COUNT),remaining]
	elif id == "knight" and p.get("shield_ticks",0) > 0:
		caption += " · %d s" % ceili(p.shield_ticks/TICKS_PER_SECOND)
	if skill_caption.text != caption: skill_caption.text = caption
	var wait := maxi(cooldown,recovery_ticks)
	var enough: bool = p.get(spec.resource,0) >= spec.cost
	var ready := not safe and enough and wait <= 0
	var frame := skill_frame if ready else plain_frame
	if slots[2].get_theme_stylebox("panel") != frame: slots[2].add_theme_stylebox_override("panel",frame)
	skill_icon.self_modulate = Color.WHITE if ready else MUTED.darkened(0.35)
	var tint := Color("#98d6ff") if mana else Color("#bcf398")
	skill_cost.self_modulate = tint if enough else Color("#ff8676")
	skill_clock.visible = wait > 0
	if wait > 0:
		var value := "%d s" % ceili(wait/TICKS_PER_SECOND) if wait >= TICKS_PER_SECOND else "%.1f" % (ceilf(wait*10/TICKS_PER_SECOND)/10.0)
		if skill_clock.text != value: skill_clock.text = value
	# A normal weapon swing should not reset the class ability's progress meter.
	skill_meter.visible = cooldown > 0
	if cooldown > 0: skill_meter.anchor_right = clampf(1.0-float(cooldown)/Skills.cooldown(p),0.0,1.0)

func refresh_talents(p: Dictionary):
	var free := Talents.available(p)
	talent_prompt.visible = free > 0 and p.hp > 0
	if talent_prompt.visible: talent_points.text = L.t("Talenty +%d") % free
	var learned: Array = p.get("talents",[]) if p.hp > 0 else []
	protection.visible = p.hp > 0 and p.get("shield_ticks",0) > 0 and Classes.id(p) != "knight"
	if protection.visible: protection.display(L.t("Osłona %d s") % ceili(p.shield_ticks/TICKS_PER_SECOND),Color("#ffe88c"))
	dodge.visible = "dodge" in learned
	leech.visible = "leech" in learned
	frenzy.visible = "frenzy" in learned
	interrupt.visible = "interrupt" in learned
	if dodge.visible:
		var veil := ceili(p.get("veil_ticks",0) / TICKS_PER_SECOND)
		var wait := ceili(p.get("dodge_ticks",0) / TICKS_PER_SECOND)
		dodge.symbol.talent = "veil" if veil > 0 else "dodge"
		if veil > 0: dodge.display(L.t("Zasłona %d s") % veil,Color("#82e9ef"))
		elif wait > 0: dodge.display(L.t("Unik %d s") % wait,MUTED)
		else: dodge.display(L.t("Unik gotowy"),Color("#9ceac4"))
	if leech.visible: leech.cooldown("leech",p.get("leech_ticks",0))
	if frenzy.visible:
		var combo: int = p.get("combo",0)
		frenzy.display(L.t("Seria %d/3") % combo + (" · ×2" if combo == 2 else ""),CryptTheme.GOLD if combo == 2 else CryptTheme.PAPER)
	if interrupt.visible: interrupt.cooldown("interrupt",p.get("interrupt_ticks",0))

	var main: String = p.get("melee_weapon",melee_item)
	var aegis := ceili(p.get("aegis_ticks",0) / TICKS_PER_SECOND) if "aegis" in learned else 0
	# Bastion takes over the parry badge during the short immunity window.
	parry.visible = aegis > 0 or ("block" in learned and not WeaponData.compatible_offhand(main,p.get("offhand","")).is_empty())
	if aegis > 0:
		parry.symbol.talent = "aegis"
		parry.display(L.t("Bastion %d s") % aegis,Color("#82e9ef"))
	elif parry.visible: parry.cooldown("block",p.get("block_ticks",0))
	rage.visible = "rage" in learned and p.hp*2 <= p.max_hp and WeaponData.stats(main).kind == "melee"
	if rage.visible: rage.display(L.t("Szał"),Color("#ff9775"))
	barrage.visible = "barrage" in learned and WeaponData.stats(main).kind == "bow"
	if barrage.visible:
		var count: int = p.get("barrage_count",0)
		barrage.display(L.t("Salwa %d/3") % count + (" · ×2" if count == 2 else ""),CryptTheme.GOLD if count == 2 else CryptTheme.PAPER)
	flicker.visible = "flicker" in learned and p.get("flicker_ticks",0) > 0
	if flicker.visible: flicker.display(L.t("Krok cienia %d s") % ceili(p.flicker_ticks/TICKS_PER_SECOND),Color("#edb7ff"))
	nova.visible = "nova" in learned
	if nova.visible: nova.cooldown("nova",p.get("nova_ticks",0))
	drain.visible = "drain" in learned
	if drain.visible: drain.cooldown("drain",p.get("drain_ticks",0))
	bone.visible = "bone" in learned and p.get("bone_shield",false)
	if bone.visible: bone.display(L.t("Kościany pancerz"),Color("#edb7ff"))
	grave.visible = "grave" in learned and p.get("grave_ticks",0) > 0
	if grave.visible: grave.display(L.t("Całun %d s") % ceili(p.grave_ticks/TICKS_PER_SECOND),Color("#8dedcf"))
	lich.visible = "lich" in learned
	if lich.visible:
		if p.get("lich_ticks",0) == 0 and p.mana < 5-learned.count("lich"): lich.display(L.t("Brak many"),MUTED)
		else: lich.cooldown("lich",p.get("lich_ticks",0))

func set_action(key: String, action: String):
	if prompt_text.text == action and prompt_key.text == key: return
	prompt_key.text = key
	prompt_text.text = action
	prompt.visible = not action.is_empty()
	align_prompt()

func set_weapon(code: int, safe: bool, alive: bool, item_id := "", stamina := INF, mana := INF, wearer := {}):
	swing_cost = Economy.weapon_stats(item_id,wearer).stamina
	if item_id != melee_item:
		melee_item = item_id
		melee_icon.texture = Emblems.icon("strength") if item_id.is_empty() else Gear.texture(item_id)
	if chosen_weapon != code and not slots.is_empty():
		for i in [0,1,4]:
			slots[i].add_theme_stylebox_override("panel",amber_frame if i == code else plain_frame)
		chosen_weapon = code
	belt.visible = alive
	refresh_hand(safe,stamina,mana)

func refresh_hand(safe: bool, stamina: float, mana: float):
	var stats := WeaponData.stats(melee_item)
	var caster := not safe and skill_class in ["mage","necromancer"]
	var exhausted: bool = caster and stats.kind == "magic" and mana < stats.mana
	var empty := caster and mana < Economy.CAST_COST
	spark = exhausted if chosen_weapon == 0 else chosen_weapon == 1 and empty
	weapon_cost = swing_cost if chosen_weapon == 0 else 0
	var ready := stamina >= Combat.SPARK_COST
	var main_ready: bool = ready if exhausted else stamina >= swing_cost and mana >= stats.mana
	var fire_ready := ready if empty else mana >= Economy.CAST_COST
	slots[0].modulate = Color.WHITE if main_ready else MUTED.darkened(0.35)
	slots[1].modulate = Color.WHITE if fire_ready else MUTED.darkened(0.35)
	var text := L.t("Broń schowana" if safe else (str(stats.name) if chosen_weapon == 0 else "Kula ognia"))
	if chosen_weapon == 4: text = L.t("Gadająca czaszka")
	if spark:
		text = ("Spark · %d stamina · +2 mana on hit" if L.english() else "Iskra · %d kondycji · trafienie +2 many") % Combat.SPARK_COST
	belt_title.self_modulate = (Color("#bfeec1") if ready else Color("#ff8676")) if spark else Color.WHITE
	if belt_title.text != text: belt_title.text = text

func make_plate(actor:Node3D, tint:Color):
	var plate := preload("res://health_plate.gd").new()
	plate.z_index = -1
	add_child(plate)
	plate.top_cards = top_cards
	plate.setup(actor,tint)
	actor.set_meta("plate",plate)
