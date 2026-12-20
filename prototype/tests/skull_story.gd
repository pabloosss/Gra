extends SceneTree

const Hints := preload("res://skull_story.gd")
const Story := preload("res://corruption_script.gd")
const L := preload("res://language.gd")
const Mine := preload("res://expedition.gd")
const Mill := preload("res://mill_layout.gd")
const Cave := preload("res://cave.gd")
const Bag := preload("res://backpack.gd")
const TOWN := Vector2(0,12)

class World extends Node:
	var nearby_site := ""

class Chat extends Node:
	var wearer := {"trakt_step":0, "p":TOWN, "expedition":Mine.restore({})}
	var tracked_npc := "Zepsucie"
	var journal_entries := {}

var failures := PackedStringArray()
var game := World.new()
var panel := Chat.new()

func check(ok: bool, why: String):
	if not ok: failures.append(why)

func expect(parts: Array, detail := 0):
	var answer := Hints.help(panel,detail)
	for part in parts:
		check(part in answer,"Expected '%s' in '%s' (step %d)" % [part,answer,panel.wearer.trakt_step])

func all_steps():
	var p := panel.wearer
	var spoken := {}
	for step in Story.STEPS:
		p.trakt_step = step
		p.p = Mill.CENTER if step == 30 else TOWN
		var hint := Hints.help(panel)
		if step < 30:
			check(hint.is_empty(),"Hint before rescue at %d" % step)
			continue
		if Hints.AT_SITE.has(step):
			p.p = Hints.Chapter.Sites.SITES[step]
			var close := Hints.help(panel)
			check(not close.is_empty() and close != hint,"Missing on-site hint at %d" % step)
			p.p = TOWN
		var follow_up := Hints.help(panel,1)
		var brief := Hints.help(panel,2)
		check(hint != follow_up and brief.length() < hint.length() and brief != follow_up,"Missing variant at %d" % step)
		for line in [hint,follow_up,brief]:
			check(not line.is_empty() and line.length() <= 180 and "[" not in line,"Invalid hint at %d: %s" % [step,line])
			check(not spoken.has(line),"Repeated hint: " + line)
			spoken[line] = true
			if step < 53:
				for secret in ["martwy król","dead king","doradc","advis"]:
					check(secret not in line.to_lower(),"Revealed too soon: " + line)

func places_and_progress():
	var p := panel.wearer
	p.trakt_step = 31
	p.p = Mill.CENTER
	expect(["schod"])
	p.p = TOWN
	expect(["Dobromir","kwit","mąki"])
	game.nearby_site = "Kupiec"
	expect(["tuż obok"])
	game.nearby_site = ""
	p.trakt_step = 50
	expect(["młynem","cmentarz","wartownik","kostnicy"])
	expect(["jednego","tarcz"],1)
	p.p = Hints.Chapter.HUNT[50]
	expect(["wartownika","miecz"])
	expect(["zamachu"],2)
	L.apply("en")
	expect(["sentry","sword"])
	p.p = TOWN
	expect(["mill","cemetery","mortuary"])
	L.apply("pl")
	p.trakt_step = 60
	p.potions = 0
	expect(["Dobromira","miksturę"])
	p.trakt_step = 62
	for count in 5:
		p.count = count
		expect([["Dwóch","jeden","Druga fala","dwóch","jeden"][count]])
	p.trakt_step = 71
	p.count = 1
	expect(["Ostatni","strażnik"])
	p.trakt_step = 74
	p.bag = {}
	for i in Bag.SIZE: p.bag[Bag.bag_key(i)] = "ironhelm"
	expect(["Plecak pełny","Warty"])

func expedition_and_training():
	var p := panel.wearer
	p.trakt_step = 80
	expect(["Wartę","wyrobisko"])
	p.expedition.clears = 2
	expect(["głębi 2"])
	p.expedition.state = "active"
	p.expedition.run = "test-run"
	expect(["latarni"])
	p.p = Cave.ORIGIN
	p.cave_run_id = "unrelated"
	expect(["płytsza wyprawa"])
	p.cave_tier = 2
	p.cave_remaining = 4
	expect(["4"])
	p.cave_run_id = "test-run"
	p.cave_remaining = 7
	expect(["7"])
	p.cave_remaining = 1
	expect(["jeden"])
	p.cave_tier = 3
	expect(["Nadzorca"],1)
	p.expedition.state = "ready"
	expect(["torach"])
	expect(["próbkę rudy"],1)
	p.expedition.ore_taken = true
	check("rudy" not in Hints.help(panel,1),"Already took ore")
	p.p = TOWN
	expect(["zapłatę","Warty"])
	p.trakt_step = 31
	panel.tracked_npc = Mine.TRACK
	panel.journal_entries[Mine.TRACK] = {}
	expect(["zapłatę","Warty"])
	p.practice_skull = true
	expect(["polanie"])
	for locale in ["pl","en"]:
		L.apply(locale)
		for station in Hints.Training.STATIONS:
			p.p = station.p
			expect([L.t(station.prompt)])
			var tip := Hints.help(panel,1)
			check(not tip.is_empty() and tip != Hints.help(panel),"Training tip for " + station.prompt)
	L.apply("pl")

func _initialize():
	game.add_child(panel)
	for locale in ["pl","en"]:
		L.apply(locale)
		all_steps()
	L.apply("pl")
	places_and_progress()
	expedition_and_training()
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("Kostek quest hints OK")
	quit(0 if failures.is_empty() else 1)
