extends VBoxContainer

const L := preload("res://language.gd")
signal requested(command: String)
signal equipment
signal talents
signal close

const Style := preload("res://crypt_theme.gd")
const Emblems := preload("res://stat_emblems.gd")
const Economy := preload("res://economy.gd")
const Journey := preload("res://journey.gd")
const Talents := preload("res://talents.gd")
const People := preload("res://people.gd")
const Gear := preload("res://gear.gd")
const Row := preload("res://merchant_row.gd")
const Skills := preload("res://class_skills.gd")
const Classes := preload("res://hero_classes.gd")
const LESSONS := {
	"strength":"Broń biała poza sztyletami",
	"dexterity":"Łuki, sztylet i kordzik",
	"spell_power":"Kula ognia i broń magiczna",
	"max_hp":"Obecne i maksymalne zdrowie",
	"max_mana":"Obecna i maksymalna mana",
	"max_stamina":"Sprint, ataki i obrona",
}

class Meter extends Control:
	var tint: Color
	var fraction := 0.0
	var amount := Label.new()

	func set_amount(value: float, limit: float):
		var ratio := clampf(value/maxf(1,limit),0,1)
		if ratio != fraction:
			fraction = ratio
			queue_redraw()
		amount.text = "%d / %d" % [floori(value),int(limit)]

	func _draw():
		var bar := Rect2(Vector2.ONE,size-Vector2.ONE*2)
		if not bar.has_area(): return
		draw_rect(bar,Color("#0d0d12"))
		draw_rect(bar.grow(0.5),Color("#635344"),false,1)
		bar.size.x *= fraction
		if bar.has_area():
			draw_rect(bar,tint.darkened(0.40))
			draw_rect(Rect2(bar.position,Vector2(bar.size.x,bar.size.y*0.53)),tint.darkened(0.18))
			draw_line(bar.position,bar.position+Vector2.RIGHT*bar.size.x,tint.lightened(0.25),1.0)
			draw_line(Vector2(bar.end.x,bar.position.y),bar.end,tint.lightened(0.25),1.0)

var offers := {}
var meters := {}
var values := {}
var future := {}
var totals := {}
var identity := Label.new()
var oath := Label.new()
var skill_strip := HBoxContainer.new()
var skill_name := Label.new()
var skill_icon := TextureRect.new()
var level := Label.new()
var xp := Meter.new()
var stage := Style.Portrait.new()
var hero_column := VBoxContainer.new()
var body := HBoxContainer.new()
var report := VBoxContainer.new()
var weapon := Label.new()
var scaling := Label.new()
var attack_icon: TextureRect
var attack_group: VBoxContainer
var preview_model: Callable
var talent_button: Button
var rows: Array[Control] = []
var lesson_details: Array[Label] = []
var last_model := []
var last_state := []

func setup(screen: Vector2, preview: Callable):
	add_child(body)
	body.add_theme_constant_override("separation",16)
	body.add_child(hero_column)
	hero_column.add_theme_constant_override("separation",4)
	stage.named = true
	hero_column.add_child(stage)
	stage.size_flags_vertical = SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	stage.add_child(column)
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	column.offset_top = 6
	column.offset_left = 9
	column.offset_right = -9
	column.add_theme_constant_override("separation",0)
	for label in [identity,oath]:
		column.add_child(label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.add_theme_constant_override("outline_size",3)
	identity.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	identity.add_theme_font_override("font",Style.heading_font())
	identity.add_theme_font_size_override("font_size",22)
	oath.add_theme_color_override("font_color",Style.GOLD)
	oath.add_theme_font_size_override("font_size",14)
	preview_model = preview.call(column,0,0,true,-0.43)
	column.get_child(-1).size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(skill_strip)
	skill_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	skill_strip.mouse_filter = MOUSE_FILTER_STOP
	skill_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	skill_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	skill_icon.custom_minimum_size = Vector2(22,22)
	skill_icon.mouse_filter = MOUSE_FILTER_IGNORE
	skill_strip.add_child(skill_icon)
	skill_name.mouse_filter = MOUSE_FILTER_IGNORE
	skill_strip.add_child(skill_name)
	var progress := HBoxContainer.new()
	hero_column.add_child(progress)
	progress.add_child(level)
	level.size_flags_horizontal = SIZE_EXPAND_FILL
	level.add_theme_color_override("font_color",Style.GOLD)
	progress.add_child(xp.amount)
	xp.amount.add_theme_color_override("font_color",Style.MUTED)
	xp.amount.add_theme_font_size_override("font_size",13)
	xp.tint = Color("#d19947")
	xp.custom_minimum_size.y = 6
	hero_column.add_child(xp)
	for data in [["max_hp","#c63f46"],["max_mana","#346ec9"],["stamina","#339273"]]:
		add_meter(data[0],Color(data[1]))
	body.add_child(report)
	report.size_flags_horizontal = SIZE_EXPAND_FILL
	section(L.t("Trening"),scaling)
	for key in Economy.ATTRIBUTES: add_lesson(key)
	section(L.t("W walce"),weapon)
	var results := HBoxContainer.new()
	results.add_theme_constant_override("separation",0)
	report.add_child(results)
	for data in [["attack","Atak"],["fireball","Kula ognia"],["defense","Obrona"],["potion","Mikstura"]]:
		if results.get_child_count(): results.add_child(VSeparator.new())
		add_total(results,data[0],data[1])
	var footer := HBoxContainer.new()
	add_child(footer)
	for item in [["bag","Ekwipunek  [I]",equipment],["talents","Talenty  [T]",talents],["back","Wróć do gry  [Esc]",close]]:
		var button := Button.new()
		button.text = L.t(item[1])
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		Style.set_action_icon(button,item[0],21)
		button.pressed.connect(item[2].emit)
		footer.add_child(button)
		if item[0] == "talents": talent_button = button
	fit(screen)

func fit(screen: Vector2):
	var compact := screen.y < 512
	add_theme_constant_override("separation",6 if compact else 10)
	report.add_theme_constant_override("separation",2 if compact else 4)
	var width := clampf(screen.x-112,660,834)
	body.custom_minimum_size.x = width
	hero_column.custom_minimum_size.x = roundf(width*0.32)
	skill_name.add_theme_font_size_override("font_size",13 if width < 720 else 14)
	stage.custom_minimum_size.y = clampf(screen.y-304,148,274)
	fit_name()
	# Reserve room for headings, combat totals, the footer and outer margins.
	var row_height := clampf(floorf((screen.y-277)/Economy.ATTRIBUTES.size()),35,56)
	for detail in lesson_details: detail.visible = not compact
	for row in rows: row.custom_minimum_size.y = row_height
	for bar in meters.values(): bar.custom_minimum_size.y = 20 if compact else 23

func fit_name():
	var font := identity.get_theme_font("font")
	var available := hero_column.custom_minimum_size.x - 20
	var pixels := 23
	while pixels > 14 and font.get_string_size(identity.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x > available:
		pixels -= 1
	identity.add_theme_font_size_override("font_size",pixels)

static func symbol(key: String, extent: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2.ONE*extent
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.texture = Emblems.icon(key)
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	return icon

func add_meter(key: String, tint: Color):
	var line := HBoxContainer.new()
	hero_column.add_child(line)
	line.add_child(symbol(key,20))
	var meter := Meter.new()
	meters[key] = meter
	meter.tint = tint
	meter.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(meter)
	var text := HBoxContainer.new()
	meter.add_child(text)
	text.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	text.offset_left = 8
	text.offset_right = -8
	text.mouse_filter = MOUSE_FILTER_IGNORE
	var caption := Label.new()
	caption.text = L.t(Economy.NAMES[key])
	caption.size_flags_horizontal = SIZE_EXPAND_FILL
	for label in [caption,meter.amount]:
		label.add_theme_constant_override("outline_size",3)
		label.add_theme_font_size_override("font_size",13)
		text.add_child(label)
	meter.tooltip_text = L.t(Economy.DETAILS[key])

func section(title: String, extra: Label = null):
	var line := HBoxContainer.new()
	report.add_child(line)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_override("font",Style.heading_font())
	heading.add_theme_font_size_override("font_size",18)
	heading.add_theme_color_override("font_color",Style.GOLD)
	line.add_child(heading)
	var rule := HSeparator.new()
	rule.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(rule)
	if extra:
		extra.add_theme_color_override("font_color",Style.MUTED)
		extra.add_theme_font_size_override("font_size",14)
		line.add_child(extra)

func add_lesson(key: String):
	var row := PanelContainer.new()
	var tint := Emblems.tint(key)
	var box := Style.surface(Color("#19171a").lerp(tint,0.055),Style.BORDER,7)
	box.border_width_left = 2
	box.border_color = tint.darkened(0.52)
	box.set_content_margin(SIDE_TOP,1)
	box.set_content_margin(SIDE_BOTTOM,1)
	row.add_theme_stylebox_override("panel",box)
	row.size_flags_vertical = SIZE_EXPAND_FILL
	rows.append(row)
	report.add_child(row)
	var line := HBoxContainer.new()
	row.add_child(line)
	line.add_child(symbol(key,32))
	var labels := VBoxContainer.new()
	labels.size_flags_horizontal = SIZE_EXPAND_FILL
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	labels.add_theme_constant_override("separation",0)
	line.add_child(labels)
	var title := Label.new()
	title.text = L.t(Economy.NAMES[key])
	title.add_theme_color_override("font_color",tint)
	title.add_theme_font_size_override("font_size",16)
	labels.add_child(title)
	var detail := Label.new()
	detail.text = L.t(LESSONS[key])
	detail.add_theme_color_override("font_color",Style.MUTED)
	detail.add_theme_font_size_override("font_size",13)
	detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	labels.add_child(detail)
	lesson_details.append(detail)
	var current := Label.new()
	values[key] = current
	var arrow := Label.new()
	arrow.text = "→"
	arrow.add_theme_color_override("font_color",Style.MUTED)
	var next := Label.new()
	next.add_theme_color_override("font_color",Color("#a1dfac"))
	future[key] = next
	for label in [current,arrow,next]:
		label.add_theme_font_size_override("font_size",17)
		line.add_child(label)
	var train := Button.new()
	train.disabled = true
	train.icon = Emblems.icon("coin")
	train.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	train.add_theme_constant_override("icon_max_width",18)
	train.add_theme_constant_override("h_separation",4)
	train.add_theme_color_override("font_color",Row.GOLD)
	train.add_theme_color_override("font_disabled_color",Color("#ed9c88"))
	train.custom_minimum_size.x = 113
	train.size_flags_vertical = SIZE_SHRINK_CENTER
	train.pressed.connect(func(): requested.emit("train/%s/%d" % [key,train.get_meta("price")]))
	line.add_child(train)
	offers[key] = train

func add_total(parent: Control, key: String, title: String):
	var pair := VBoxContainer.new()
	pair.size_flags_horizontal = SIZE_EXPAND_FILL
	pair.add_theme_constant_override("separation",0)
	parent.add_child(pair)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation",5)
	pair.add_child(top)
	if key == "attack":
		attack_group = pair
		attack_icon = symbol("strength",23)
		top.add_child(attack_icon)
	else:
		top.add_child(symbol(key,23))
	var value := Label.new()
	value.add_theme_font_size_override("font_size",19)
	top.add_child(value)
	totals[key] = value
	var caption := Label.new()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",14)
	caption.add_theme_color_override("font_color",Style.MUTED)
	caption.text = L.t(title)
	pair.add_child(caption)

func refresh(p: Dictionary):
	var model := People.portrait(p)
	if model != last_model:
		last_model = model
		preview_model.callv(model)
	meters.max_hp.set_amount(p.hp,p.max_hp)
	meters.max_mana.set_amount(p.mana,p.max_mana)
	var stamina_limit := int(p.get("max_stamina",Economy.BASE_STAMINA))
	meters.stamina.set_amount(p.stamina,stamina_limit)
	var hero_class := Classes.title(p)
	var state := [p.name,hero_class,p.oath,p.xp,p.gold,p.hp <= 0,p.strength,p.get("dexterity",2),p.spell_power,p.max_hp,p.max_mana,stamina_limit,
		p.charm,p.head,p.legs,p.ring,model,Talents.available(p),p.get("talents",[]),p.get("melee_weapon",""),p.get("offhand",""),p.get("gloves",""),p.get("armor","")]
	for key in Economy.ATTRIBUTES: state.append(Economy.training_price(p,key))
	if state == last_state: return
	last_state = state
	identity.text = p.name
	fit_name()
	identity.tooltip_text = p.name
	if Journey.OATHS.has(p.oath):
		oath.text = "%s  ·  %s" % [hero_class,L.t(Journey.OATHS[p.oath][0])]
		oath.tooltip_text = L.t("%s  ·  %s\n%s\n\nPrzysięga · %s\n%s") % [
			hero_class,Classes.specialty(p),Classes.description(p),L.t(Journey.OATHS[p.oath][0]),L.t(Journey.OATHS[p.oath][1])]
	else:
		oath.text = hero_class
		oath.tooltip_text = Classes.specialty(p) + "\n" + Classes.description(p)
	var kind := Classes.id(p)
	skill_name.text = L.t("[3] ") + L.t(Skills.SKILLS[kind].name)
	skill_name.add_theme_color_override("font_color",Emblems.tint("skill_"+kind))
	skill_icon.texture = Emblems.icon("skill_"+kind)
	skill_strip.tooltip_text = Skills.tooltip(p)
	identity.mouse_filter = MOUSE_FILTER_STOP
	oath.mouse_filter = MOUSE_FILTER_STOP
	var rank := Journey.level(p.xp)
	level.text = L.t("Poziom %d") % rank
	var score := Journey.level_xp(p.xp)
	if score.y == 0:
		xp.set_amount(1,1)
		xp.amount.text = L.t("Maksymalny")
	else:
		xp.set_amount(score.x,score.y)
		xp.amount.text = L.t("%d / %d PD") % [score.x,score.y]
	xp.tooltip_text = L.t("Łącznie %d PD") % p.xp
	if score.y > 0: xp.tooltip_text += L.t("\nDo kolejnego poziomu brakuje %d PD.") % (score.y-score.x)
	xp.amount.mouse_filter = MOUSE_FILTER_STOP
	xp.amount.tooltip_text = xp.tooltip_text
	var points := Talents.available(p)
	talent_button.text = L.t("Talenty  [T]") + (L.t("   ·   %d pkt") % points if points > 0 else "")
	var main_hand: String = p.get("melee_weapon","")
	weapon.text = L.t(Gear.WeaponData.stats(main_hand).name)
	var key_stat := Gear.WeaponData.scaling(Gear.WeaponData.id_for(main_hand))
	var damage := Economy.main_damage(p)
	var hint := L.t("%s  ·  Obrażenia %d\n%s") % [weapon.text,damage,L.t(Economy.DETAILS[key_stat])]
	scaling.text = L.t("Skalowanie broni  ·  ") + L.t(Economy.NAMES[key_stat])
	scaling.add_theme_color_override("font_color",Emblems.tint(key_stat))
	for region in [scaling,weapon,attack_group]:
		region.mouse_filter = MOUSE_FILTER_STOP
		region.tooltip_text = hint
	attack_icon.texture = Emblems.icon(key_stat)
	totals.attack.text = str(damage)
	totals.fireball.text = str(Economy.spell_damage(p))
	totals.defense.text = str(Economy.defense(p))
	totals.potion.text = "+%d" % Economy.potion_heal(p)
	meters.max_mana.tooltip_text = L.t("Kula ognia kosztuje %d many. Odnowa wynosi %d co 3 s.") % [Economy.CAST_COST,Economy.mana_regen(p)]
	for key in offers:
		var price := Economy.training_price(p,key)
		var train: Button = offers[key]
		var gain := Economy.training_gain(key)
		var current := stamina_limit if key == "max_stamina" else int(p.get(key,2))
		values[key].text = str(current)
		future[key].text = str(current+gain)
		train.set_meta("price",price)
		train.text = L.t("Trenuj  %d") % price
		train.disabled = p.hp <= 0 or p.gold < price
		var why := ""
		if p.hp <= 0: why = L.t("Wróć do życia, aby trenować.")
		elif p.gold < price: why = L.t("Brakuje %d szt. złota.") % (price-p.gold)
		else: why = L.t("Po treningu zostanie %d szt. złota.") % (p.gold-price)
		var effect: String = L.t(Economy.DETAILS[key]) if key != "max_mana" else L.t("Otrzymasz 2 many i zwiększysz jej limit o 2.")
		if key == key_stat: effect += L.t("\n%s  ·  Obrażenia %d → %d") % [weapon.text,damage,damage+gain]
		train.tooltip_text = effect + "\n" + why + L.t("\nCena rośnie po każdym treningu.")
		rows[Economy.ATTRIBUTES.find(key)].tooltip_text = effect
