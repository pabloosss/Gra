extends SceneTree

const Story := preload("res://corruption_script.gd")
const L := preload("res://language.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize():
	var originals := {}
	check(Story.STEPS == Story.TASKS.keys(), "Every checkpoint needs one task, in save order.")
	for key in Story.LINES:
		check(key in Story.STEPS, "Orphan scene %d" % key)
	for locale in ["pl", "en"]:
		L.apply(locale)
		check(Story.scene(-1).is_empty() and Story.title(81).is_empty(), "Unknown steps do not reveal content.")
		for step in Story.STEPS:
			var text := [Story.title(step), Story.objective(step), Story.hint(step), Story.action(step)]
			var lines := Story.scene(step)
			var label := "%s %d" % [locale, step]
			for value in text:
				check(not value.is_empty(), "Missing field at " + label)
			if not Story.npc(step).is_empty():
				check(not lines.is_empty(), "Missing NPC conversation at " + label)
			for line in lines:
				check(line.size() == 2 and not line[0].is_empty() and not line[1].is_empty(), "Incomplete line at " + label)
				text.append(line[1])
			if step < 24:
				check("Kostek" not in str(lines) + str(text), "Early name at " + label)
			if step < 52:
				for secret in ["doradc", "adviser", "Martwy Król", "Dead King"]:
					check(secret not in str(lines) + str(text), "Early confession at " + label)
			if step < 76:
				check("Górnik" not in str(lines) and "Miner" not in str(lines), "Early miner at " + label)
			if locale == "pl":
				originals[step] = text
			else:
				check(text.size() == originals[step].size(), "Different content length at " + label)
				for i in text.size():
					check(text[i] != originals[step][i] or text[i] in ["Kostek?", "Kostek."], "Untranslated text at " + label + " " + text[i])
		check(Story.scene(13)[0][0] == "???" and Story.scene(13)[2][0] == "???", "The whisper remains anonymous.")
		check("Kost" not in Story.objective(24) + Story.hint(24), "The pedestal hint must not reveal a name.")
		check(Story.scene(24)[-1][0] == "Kostek", "Kostek introduces himself before recruitment.")
		check(Story.title(30) != Story.title(31), "Read the receipt before revealing the poisoned bread.")
		check(Story.scene(52).any(func(line): return line[1] in ["Tam mogłem.", "There I could."]), "Missing confession.")
		check(Story.scene(60)[0][0] == "Warta" and Story.scene(60)[0][1].ends_with("?"), "Warta asks for a decision before the siege.")
		check(Story.scene(76)[0][0] == "Kostek", "Rest is a choice before the miner arrives.")
		check(Story.scene(76)[-1][0] in ["Górnik", "Miner"], "The miner’s last question stays open.")
		check(Story.scene(80).is_empty(), "The mine is an available expedition, not another cutscene.")
		check(Story.objective_with_count({"trakt_step":41,"count":2}).ends_with("(1/2)"), "The eastern patch is one sprig.")
		check("II" in Story.objective_with_count({"trakt_step":62,"count":2}), "The escort follows the first two attackers.")
	L.apply("pl")
	check(Story.action(24) == "Zabierz Kostka" and Story.action(60) == "Jestem gotów", "Explicit choices at the pedestal and gate.")
	for step in [11, 21, 41, 62, 71]:
		var expected := "(1/%d)" % {11: 5, 21: 2, 41: 2, 62: 5, 71: 2}[step]
		check(Story.objective_with_count({"trakt_step": step, "count": 1}).ends_with(expected), "Wrong kill count at %d" % step)
	for mask in 8:
		var expected := "(%d/3)" % [0, 1, 1, 2, 1, 2, 2, 3][mask]
		check(Story.objective_with_count({"trakt_step": 23, "seals": mask}).ends_with(expected), "Wrong seal count for mask %d" % mask)
	var copy := Story.scene(13)
	copy[0][0] = "Kostek"
	check(Story.scene(13)[0][0] == "???", "A caller must not modify the next hero’s scene.")
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · Zepsucie, cele, rozmowy i granice wiedzy PL/EN")
	quit(0 if failures.is_empty() else 1)
