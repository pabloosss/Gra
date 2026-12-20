extends SceneTree

const Inspector := preload("res://item_inspector.gd")
const Report := preload("res://inventory_report.gd")
const Gear := preload("res://gear.gd")
const L := preload("res://language.gd")
var failures := PackedStringArray()

func _initialize(): run.call_deferred()

func check_effect(container: Control, expected: String, context: String):
	var count := 0
	for label: Label in container.find_children("*","Label",true,false):
		if not label is Inspector.LegendEffect: continue
		count += 1
		if label.text != expected or label.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			failures.append("Zły opis lub przechwytywanie kliknięć · " + context)
		if label.size.y < label.get_minimum_size().y or label.get_global_rect().end.x > container.get_global_rect().end.x+1:
			failures.append("Opis poza kartą · " + context)
	if count != int(not expected.is_empty()):
		failures.append("Nieprawidłowa liczba opisów · " + context)

func run():
	var player := {"strength":4,"dexterity":3,"spell_power":5,"xp":25,"oath":"","talents":[],
		"head":"helm","armor":"","charm":"power","ring":"","legs":"","gloves":""}
	var report := Report.new()
	report.size = Vector2(210,315)
	root.add_child(report)
	for language in ["pl","en"]:
		L.apply(language)
		for item in Gear.LEGEND_EFFECTS.keys() + ["guard_sword"]:
			var effect := Gear.legend_effect(item)
			if item != "guard_sword" and (effect.is_empty() or (language == "en" and effect == Gear.LEGEND_EFFECTS[item])):
				failures.append("Brak tłumaczenia · " + item)
			player.melee_weapon = "duelist_rapier"
			player.charm = "power"
			player.offhand = "guard_shield~cinder~herb"
			# Narrowest bag and shop columns, then the world tooltip.
			for width in [198,246,300]:
				var card := Inspector.Details.new(item,player,"",width,width < 300)
				root.add_child(card)
				for frame in 3: await process_frame
				var context := "%s · %s · %d" % [language,item,width]
				check_effect(card,effect,context)
				if card.size.x > width + 1: failures.append("Za szeroka karta · " + context)
				card.free()
			player[Gear.slot(item)] = item
			player.offhand = ""
			report.refresh(player)
			for frame in 3: await process_frame
			check_effect(report,effect,language + " · " + item)
	report.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Legendarne efekty w plecaku, sklepie, na ziemi i w statystykach PL/EN")
	quit(int(not failures.is_empty()))
