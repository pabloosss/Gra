extends RefCounted

const L := preload("res://language.gd")
const Keys := preload("res://bindings.gd")
const Lore := preload("res://skull_lore.gd")
const Journal := preload("res://corruption_journal.gd")
const Expedition := preload("res://expedition.gd")
const Mill := preload("res://mill_layout.gd")

static func _t(pl: String, en: String) -> String:
	return en if L.english() else pl

static func _current(panel: Node) -> Dictionary:
	var p: Dictionary = panel.wearer
	if p.get("practice_skull",false): return {}
	if p.trakt_step >= 80 or (panel.tracked_npc == Expedition.TRACK and panel.journal_entries.has(Expedition.TRACK)):
		var expedition: Dictionary = panel.quest_entry(Expedition.TRACK)
		if expedition.status != "locked": return expedition
	if p.trakt_step >= 80: return {}
	return Journal.entry(p)

static func help(panel: Node) -> String:
	var p: Dictionary = panel.wearer
	var tile := _current(panel)
	if tile.is_empty(): return Lore.recap(p,L.english())
	if Mill.inside(p.p) and p.trakt_step >= 31:
		return Keys.format(_t("Najpierw wyjdź po schodach. Schowaj mnie [5] i naciśnij [E] przy wyjściu.","Take the stairs first. Put me away [5] and press [E] at the exit."))
	var tip: String = tile.hint
	if p.trakt_step == 74: tip += _t(" Zostaw miejsce na amulet."," Leave room for the amulet.")
	var line := "„%s” · %s %s" % [tile.title,tile.steps[tile.index],tip]
	return Keys.format(line + _t(" Szlak [K]. Schowaj mnie [5], potem [E]."," Trail [K]. Put me away [5], then [E]."))

static func reward(panel: Node) -> String:
	var tile := _current(panel)
	if tile.is_empty() or tile.get("reward","").is_empty():
		return _t("Nikt nam za to nie obiecywał zapłaty.","Nobody promised us payment for that.")
	return tile.title + " · " + tile.reward

static func tales(panel: Node) -> Array[String]:
	var p: Dictionary = panel.wearer
	var lines: Array[String] = [Lore.recap(p,L.english())]
	if not p.get("practice_skull",false):
		for step in Lore.WELCOME:
			if step > p.trakt_step: break
			if step >= 30: lines.append(Lore.WELCOME[step][int(L.english())])
	lines.reverse()
	lines.append(_t("To Popielny Trakt. Tu nawet umarli chodzą do pracy. Odkąd ruszyłem z tobą, zaczynam ich rozumieć.","This is the Ashen Trail. Even the dead go to work here. Travelling with you, I’m beginning to understand them."))
	lines.append(_t("Na rozstajach jedna droga prowadzi na cmentarz, druga do spalonej wsi. Piękny wybór na spacer we dwoje.","At the crossroads one path leads to the cemetery, the other to the burnt village. Delightful choices for a stroll together."))
	lines.append(_t("Dobromir liczy monety, Ruta odmierza zioła, Warta pilnuje bramy. Zauważyłeś, że każde z nich woli pytać, niż odpowiadać?","Dobromir counts coins, Ruta measures herbs and Warta guards the gate. Have you noticed they all prefer asking to answering?"))
	lines.append(_t("Najgorsze w cmentarzu są te wszystkie daty. Kiedyś znałem własną. Dziś wolę obchodzić dzień, w którym mnie podniosłeś.","The worst thing about a cemetery is all those dates. I used to know my own. Now I celebrate the day you picked me up."))
	return lines
