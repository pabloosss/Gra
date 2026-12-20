extends SceneTree

const Menu := preload("res://crypt_menu.gd")
const Journal := preload("res://corruption_journal.gd")
const Story := Journal.Story
const L := Journal.L
const Cellar := preload("res://mill_layout.gd")
const Path := preload("res://quest_path.gd")
const Expedition := preload("res://expedition.gd")

var menu := Menu.new()
var failures := PackedStringArray()
var requested := 0
var goal := Marker3D.new()

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func button(text: String) -> Button:
	for control in menu.page.find_children("*","Button",true,false):
		if control.text == text: return control
	return null

func sync(step: int, count := 0, seals := 0):
	# A blank owner keeps tracking preferences out of the player's save.
	menu.sync_quests({"trakt_step":step,"count":count,"seals":seals},2 if step == 80 else 0,"",{},7)

func inspect_entry(step: int):
	sync(step)
	var book: Menu.Chronicle = menu.page.get_child(0)
	var key := Journal.TRACK if step < 80 else Expedition.TRACK
	check(book.selected == key,"Incorrect landing tab at %d" % step)
	if step == 80:
		check(menu.journal_entries.is_empty() and book.tabs.size() == 10,"Eight quests, epilogue and expeditions")
		book.choose("Z09")
		check(book.transcript.visible and book.transcript.get_parsed_text().contains("Kostek"),"Miner appears in epilogue")
		return
	check(menu.tracked_npc == key and book.chapter.text.contains(Story.title(step)),"Tracking at %d" % step)
	var data: Dictionary = book.cards[key]
	check(data.steps[data.index] == Story.objective_with_count(menu.quest_states),"Current objective at %d" % step)
	for tab in book.tabs.values():
		if tab.state == "locked":
			check(tab.disabled and tab.tooltip_text == L.t("Zablokowane"),"Unknown tab leaks its title")
	for i in data.steps.size():
		book.inspect(i)
		if i >= data.index: check(not book.transcript.visible,"Unseen dialogue visible at %d" % step)
		if i > data.index:
			check(book.tiles[i].tooltip_text == L.t("Zablokowane") and data.art[i] == 35,"Spoiler on locked tile")
	if step < 30:
		check("Kostek" not in str(book.cards) and "Kostka" not in str(book.cards),"Premature name at %d" % step)
	if step < 53:
		check("Martwy Król" not in str(book.cards) and "Dead King" not in str(book.cards),"Premature king at %d" % step)

func check_help():
	var custom := ConfigFile.new()
	custom.set_value("bindings","skull",KEY_F10)
	custom.set_value("bindings","interact",KEY_F9)
	L.Bindings.apply(custom)
	menu.show_guide()
	var help := ""
	for label in menu.page.find_children("*","Label",true,false): help += label.text + "\n"
	check("[F10]" in help and "[F9]" in help and "[5]" not in help,"Skull controls follow custom bindings")
	check(("third quest" if L.english() else "trzecim zadaniu") in help and "aren" in help,"Campaign and training unlock rules")
	check("Kostek" not in help and "Kostka" not in help,"Help does not name the skull")
	L.Bindings.apply(ConfigFile.new())
	menu.home()

func check_dialogue():
	for npc in ["Zielarka","Kupiec","Strazniczka"]:
		sync(0)
		menu.open_dialogue(npc)
		check((button(Story.title(0)) != null) == (npc == "Kupiec"),"Only Dobromir offers the first quest")
		if npc == "Kupiec": check(button("Pokaż towary") != null,"Trade available")
		if npc == "Zielarka": check(button("Poproś o leczenie") != null,"Healing available")
		if npc == "Strazniczka": check(button(Expedition.TITLE) == null,"Mine hidden")
	for step: int in Story.STEPS:
		var npc := Story.npc(step)
		if npc.is_empty(): continue
		sync(step)
		menu.open_dialogue(npc)
		var primary := button(Story.title(step))
		check(primary != null,"Missing dialogue at %d" % step)
		if primary:
			var before := requested
			primary.pressed.emit()
			check(requested == before+1 and menu.quest_states.trakt_step == step,"Reading does not advance the story")
	sync(80)
	menu.open_dialogue("Strazniczka")
	check(button(Expedition.TITLE) != null,"Mine available")
	menu.sync_quests({"trakt_step":0},2,"",{},7)
	check(button(Expedition.TITLE) != null,"Legacy mine retained")

func check_map():
	sync(23,0,1)
	var start := Cellar.CENTER+Vector2(0,5)
	goal.position = Vector3(Cellar.SEALS[1].x,0,Cellar.SEALS[1].y)
	menu.open_map()
	var chart := menu.chart
	menu.update_map({"p":start,"chapel":0},0)
	chart.mark_surface_enemies([{"p":Cellar.CENTER,"hp":5},{"p":Vector2.ZERO,"hp":5},{"p":Cellar.ALTAR,"hp":0}])
	check(chart.cave_foes.size() == 1 and chart.cellar_seals == 1,"Local cellar map only")
	check(chart.trail == PackedVector2Array([start,Cellar.SEALS[1]]),"Route to remaining side seal")
	var path := Path.new()
	root.add_child(path)
	var p := {"p":start,"hp":5}
	check(path.toggle(menu),"Ground path enabled")
	path.sync(menu,p,[])
	goal.position = Vector3(Cellar.SEALS[2].x,0,Cellar.SEALS[2].y)
	sync(23,0,3)
	path.sync(menu,p,[])
	var expected := PackedVector2Array([start,Cellar.SEALS[2]])
	check(chart.trail == expected and path.chart.trail == expected,"Same marker, new destination")
	goal.position = Vector3.ZERO
	menu.update_map({"p":start,"chapel":0},0)
	check(chart.trail == PackedVector2Array([start,Cellar.EXIT]),"Return through cellar door")
	goal.position = Vector3(Cellar.ALTAR.x,0,Cellar.ALTAR.y)
	menu.update_map({"p":Vector2(0,8),"chapel":0},0)
	check(not chart.trail.is_empty() and chart.trail[-1] == Cellar.HATCH,"Surface route ends at hatch")
	path.queue_free()

func run():
	root.size = Vector2i(1280,720)
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.in_session = true
	menu.story_requested.connect(func(): requested += 1)
	menu.home()
	var world: Node3D = load("res://popielny_trakt.tscn").instantiate()
	root.add_child(world)
	menu.map_world = world
	goal.name = "Trop"
	world.add_child(goal)
	for locale in ["pl","en"]:
		L.apply(locale)
		check_help()
		sync(0)
		menu.open_journal()
		for step: int in Story.STEPS:
			inspect_entry(step)
			await process_frame
		var first := Journal.entry({"trakt_step":41,"count":1})
		var second := Journal.entry({"trakt_step":41,"count":2})
		check(first.hint != second.hint and first.hint == Story.hint(41,1) and second.hint == Story.hint(41,2),"The journal points to the remaining silverleaf")
		check(Journal.entry({"trakt_step":42,"count":0}).hints[1] == Story.hint(41),"The previous objective records both patches")
		sync(11,3)
		check("3/5" in menu.quest_entry(Journal.TRACK).steps[1],"Rat count")
		sync(23,0,3)
		check("2/3" in menu.quest_entry(Journal.TRACK).steps[3],"Seal count")
		sync(53)
		var book: Menu.Chronicle = menu.page.get_child(0)
		book.inspect(2)
		for i in 5: await process_frame
		check(book.transcript.visible and "Kostek" in book.transcript.get_parsed_text(),"Confession transcript")
		check(root.get_visible_rect().encloses(menu.card.get_global_rect()),"Journal fits 720p · "+locale)
		menu.home()
	L.apply("pl")
	check_dialogue()
	check_map()
	menu.queue_free()
	world.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Zepsucie PL/EN · osiem zadań, odkryte rozmowy, usługi i plan piwnicy")
	quit(0 if failures.is_empty() else 1)
