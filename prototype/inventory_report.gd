extends ScrollContainer

const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")
const Stats := preload("res://character_stats.gd")
const Emblems := preload("res://stat_emblems.gd")
const Economy := preload("res://economy.gd")
const Gear := preload("res://gear.gd")
const Inspector := preload("res://item_inspector.gd")
const Journey := preload("res://journey.gd")
const Skills := preload("res://class_skills.gd")
const Classes := preload("res://hero_classes.gd")
const Combat := preload("res://combat_style.gd")
const Talents := preload("res://talents.gd")
var rows := VBoxContainer.new()

func _init():
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	size_flags_vertical = SIZE_EXPAND_FILL
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",Style.surface(Style.INK,Style.BORDER,8))
	add_child(panel)
	rows.add_theme_constant_override("separation",2)
	panel.add_child(rows)

func line(title: String, value: String, tint := Style.PAPER, tip := "", icon := ""):
	var heading := not icon.is_empty()
	if heading and rows.get_child_count() > 0: rows.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	rows.add_child(row)
	if heading: row.add_child(Stats.symbol(icon,18))
	var caption := Label.new()
	caption.text = title
	caption.size_flags_horizontal = SIZE_EXPAND_FILL
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size",15 if heading else 13)
	caption.add_theme_color_override("font_color",Style.GOLD if heading else Style.MUTED)
	if heading: caption.add_theme_font_override("font",Style.heading_font())
	row.add_child(caption)
	if not value.is_empty():
		var amount := Label.new()
		amount.text = value
		amount.add_theme_color_override("font_color",tint)
		amount.add_theme_font_size_override("font_size",16 if heading else 13)
		row.add_child(amount)
	if not tip.is_empty():
		row.tooltip_text = tip
		row.mouse_filter = MOUSE_FILTER_STOP

func refresh(p: Dictionary):
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	var item: String = p.get("melee_weapon","")
	var weapon := Economy.weapon_stats(item,p)
	var attr := Gear.WeaponData.scaling(item)
	var magic := attr == "spell_power"
	var total := Economy.main_damage(p)
	var power := int(p.get(attr,2))
	var runes := Gear.mark_bonus(p,"cinder" if magic else "edge")
	var oath := int(p.oath == ("ember" if magic else "iron"))
	var gear := total - power - runes - oath - int(weapon.damage)
	line(L.t(weapon.name),str(total),Emblems.tint(attr),Economy.compare_tip(p,item),attr)
	var effect := Gear.legend_effect(item)
	if not effect.is_empty(): rows.add_child(Inspector.LegendEffect.new(effect))
	line(L.t(Economy.NAMES[attr]),str(power),Emblems.tint(attr),L.t(Economy.DETAILS[attr]))
	line(L.t("Premia broni"),"+%d" % weapon.damage)
	line(L.t("Pozostały sprzęt"),"+%d" % gear)
	line(L.t("Ryty i dzieła mistrza"),"+%d" % runes)
	if Journey.OATHS.has(p.oath): line(L.t("Premia przysięgi"),"+%d" % oath)
	line(L.t("Zasięg"),Skills.decimal(weapon.reach)+" m")
	line(L.t("Odstęp"),Skills.decimal(weapon.ticks/20.0)+" s")
	line(L.t("Koszt ataku"),Economy._attack_cost(weapon),Emblems.tint("max_mana" if magic else "max_stamina"))
	var pair := Economy.active_set(p)
	if not pair.is_empty():
		line(L.t("Zestaw 2/2"),Gear.style_label(pair),Gear.style_color(pair))
		line(L.t(Economy.SETS[pair][1]),"")

	var kind := Classes.id(p)
	var skill: Dictionary = Skills.SKILLS[kind]
	line(Classes.title(p),L.t("Poziom %d") % Journey.level(p.xp),Style.PAPER,Journey.level_progress(p.xp),"skill_"+kind)
	for key in ["strength","dexterity","spell_power"]:
		line(L.t(Economy.NAMES[key]),str(p.get(key,2)),Emblems.tint(key),L.t(Economy.DETAILS[key]))
	line(L.t("Premie do obrażeń"),"",Style.GOLD,"","fireball")
	line(L.t("Obrażenia fizyczne"),"+%d" % (Economy.physical_power(p,"strength")-p.strength))
	if pair == "leather_armor": line(L.t("Łuki i sztylety"),"+1",Gear.style_color(pair))
	line(L.t("Obrażenia magiczne"),"+%d" % (Economy.spell_damage(p)-p.spell_power))
	if Journey.OATHS.has(p.oath):
		var pledge: Array = Journey.OATHS[p.oath]
		line(L.t("Przysięga · %s") % L.t(pledge[0]),"",Style.GOLD,L.t(pledge[1]))
		line(L.t(pledge[1]),"")
	line(L.t("Obrona i regeneracja"),str(Economy.defense(p)),Color("#8ecdb6"),"","defense")
	line(L.t("Z pancerza"),str(Economy.armor_defense(p)))
	line(L.t("Z tarczy"),str(Economy.defense(p)-Economy.armor_defense(p)))
	line(L.t("Leczenie miksturą"),"+%d HP" % Economy.potion_heal(p),Emblems.tint("max_hp"))
	var charm_effect := Gear.legend_effect(p.get("charm",""))
	if not charm_effect.is_empty(): rows.add_child(Inspector.LegendEffect.new(charm_effect))
	line(L.t("Mana co 3 s"),"+%d" % Economy.mana_regen(p),Emblems.tint("max_mana"))
	line(L.t("Sprint"),Skills.decimal(Economy.sprint_speed(p))+" m/s")
	line(L.t("Koszt sprintu"),Skills.decimal(Economy.sprint_cost(p)*20)+L.t(" kondycji/s"),Emblems.tint("max_stamina"))

	var hits := str(Skills.damage(p))
	if kind == "ranger": hits = "%d × " % Skills.Paths.value(p,"rain_echo",3) + hits
	var tip := Skills.tooltip(p)
	line(L.t(skill.name),hits,Emblems.tint("skill_"+kind),tip,"skill_"+kind)
	line(L.t("Koszt"),L.t("%d many" if skill.resource == "mana" else "%d kondycji") % skill.cost,Style.PAPER,tip)
	line(L.t("Odnowienie"),Skills.decimal(Skills.cooldown(p)/20.0)+" s",Style.PAPER,tip)
	line(Combat.power_name(kind),Skills.decimal(Combat.charge_ticks(kind)/20.0)+" s",Style.PAPER,Combat.power_tip(kind))
	line(Combat.defense_name(kind),L.t("%d kondycji") % Combat.defense_cost(kind),Style.PAPER,Combat.defense_tip(kind))
	line(L.t("Aktywne talenty"),str(p.get("talents",[]).size()),Style.GOLD,"","spell_power")
	line(L.t("Wolne punkty"),str(Talents.available(p)))
	var seen := {}
	for key in p.get("talents",[]):
		if seen.has(key): continue
		seen[key] = true
		var node := Talents.node(p,key)
		if node.is_empty(): continue
		line(node.title,"%d/%d" % [node.rank,Talents.MAX_RANK],Style.GOLD,Talents.describe(p,key,node.rank))
