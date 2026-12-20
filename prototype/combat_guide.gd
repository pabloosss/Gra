extends VBoxContainer

const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")
const Classes := preload("res://hero_classes.gd")
const Combat := preload("res://combat_style.gd")
const Skills := preload("res://class_skills.gd")

var hero: Dictionary
var tabs := HBoxContainer.new()
var titles: Array[Label] = []
var tips: Array[Label] = []
var details: Array[Label] = []
var icons: Array[TextureRect] = []
var specialty := Label.new()

func _init(wearer: Dictionary, header: HBoxContainer):
	custom_minimum_size.x = 656
	add_theme_constant_override("separation",7)
	specialty.size_flags_horizontal = SIZE_EXPAND_FILL
	specialty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(specialty)
	hero = wearer
	var current := Classes.id(wearer)
	var group := ButtonGroup.new()
	add_child(tabs)
	for id: String in Classes.IDS:
		var tab := Button.new()
		tab.name = id
		tab.text = Classes.title({"class_id":id})
		tab.toggle_mode = true
		tab.button_group = group
		tab.button_pressed = current == id
		tab.custom_minimum_size.y = 34
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size",13)
		var accent := Combat.accent(id)
		var active := Style.surface(Style.INK.lerp(accent,0.16),accent,10)
		active.border_width_bottom = 3
		tab.add_theme_stylebox_override("pressed",active)
		tab.add_theme_stylebox_override("hover_pressed",active)
		tab.add_theme_color_override("font_pressed_color",accent)
		Style.set_action_icon(tab,"skill_"+id,19)
		tab.pressed.connect(select_class.bind(id))
		tabs.add_child(tab)

	var basics := Label.new()
	basics.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	basics.add_theme_font_size_override("font_size",14)
	basics.text = ("Click LMB or hold until the arc fills and release. The bar under enemy health counts down to a strike or shot. Press RMB just before impact to counter."
		if L.english() else "Kliknij LPM lub przytrzymaj go do wypełnienia łuku i puść. Pasek pod życiem wroga odlicza do ciosu lub strzału. Użyj PPM tuż przed trafieniem, by skontrować.")
	add_child(basics)
	add_row("LMB" if L.english() else "LPM")
	add_row("RMB" if L.english() else "PPM")
	add_row(L.Bindings.keycap("skill"))
	select_class(current)

func add_row(key: String):
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",Style.surface(Color("#17151ae8"),Style.BORDER,10))
	add_child(panel)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",12)
	panel.add_child(line)
	var emblem := TextureRect.new()
	emblem.custom_minimum_size = Vector2(36,36)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	line.add_child(emblem)
	icons.append(emblem)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation",1)
	line.add_child(text)
	var heading := HBoxContainer.new()
	text.add_child(heading)
	var title := Label.new()
	title.add_theme_color_override("font_color",Style.GOLD)
	title.add_theme_font_override("font",Style.heading_font())
	title.add_theme_font_size_override("font_size",17)
	heading.add_child(title)
	titles.append(title)
	var detail := Label.new()
	detail.size_flags_horizontal = SIZE_EXPAND_FILL
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	detail.add_theme_color_override("font_color",Style.MUTED)
	detail.add_theme_font_size_override("font_size",13)
	heading.add_child(detail)
	details.append(detail)
	var tip := Label.new()
	# Keep the class tabs stationary for one- and two-line descriptions.
	if tips.size() < 2: tip.custom_minimum_size.y = 40
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_constant_override("line_spacing",0)
	tip.add_theme_font_size_override("font_size",14)
	text.add_child(tip)
	tips.append(tip)
	var keycap := Label.new()
	keycap.text = key
	keycap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keycap.custom_minimum_size.x = 55
	keycap.add_theme_stylebox_override("normal",Style.surface(Color("#30282a"),Style.BORDER,9))
	keycap.add_theme_font_size_override("font_size",14)
	line.add_child(keycap)

func select_class(id: String):
	var entry := hero if not hero.is_empty() and Classes.id(hero) == id else {"class_id":id}
	var accent := Combat.accent(id)
	specialty.text = Classes.specialty(entry)
	specialty.add_theme_color_override("font_color",accent)
	icons[0].texture = Style.Emblems.icon(Classes.stat(entry))
	icons[1].texture = Style.Emblems.icon("stamina" if id in ["rogue","ranger"] else "defense")
	titles[0].text = Combat.power_name(id)
	tips[0].text = Combat.power_tip(id)
	details[0].text = ("Hold %s s  ·  Costs %d extra stamina" if L.english() else "Ładuj %s s  ·  %d pkt kondycji więcej") % [
		Skills.decimal(Combat.charge_ticks(id)/20.0),Combat.POWER_COST]
	titles[1].text = Combat.defense_name(id)
	tips[1].text = Combat.defense_tip(id)
	details[1].text = ("Counter window  ·  %s s" if L.english() else "Czas na kontrę  ·  %s s") % Skills.decimal(Combat.COUNTER/20.0)
	titles[2].text = L.t("Zdolność klasowa")
	titles[2].add_theme_color_override("font_color",accent)
	icons[2].texture = Style.Emblems.icon("skill_"+id)
	var skill: Dictionary = Skills.SKILLS[id]
	details[2].text = ("%d %s  ·  %s s cooldown" if L.english() else "%d pkt %s  ·  Odnowienie %s s") % [
		skill.cost,L.t("many" if skill.resource == "mana" else "kondycji"),Skills.decimal(Skills.cooldown(entry)/20.0)]
	tips[2].text = Classes.description(entry).trim_prefix("[%s] " % L.Bindings.keycap("skill"))
