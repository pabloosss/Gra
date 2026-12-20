extends SceneTree

const Menu := preload("res://crypt_menu.gd")
const Journal := preload("res://corruption_journal.gd")
var menu := Menu.new()
var failures: Array[String] = []

func _initialize():
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func sync(step: int, owner := "hero"):
	menu.sync_quests({"trakt_step":step,"count":0,"seals":0},0,owner)

func run():
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.signed_in = true
	menu.in_session = true
	menu.home()
	menu.hide()
	var hud := menu.completion
	sync(13)
	sync(14)
	check(not hud.ribbon.visible,"Reaching the giver is not completion")
	menu.show()
	sync(20)
	check(not hud.pending.is_empty() and not hud.ribbon.visible,"Keep the dialogue readable")
	menu.hide()
	for i in 5: await process_frame
	check(hud.ribbon.is_visible_in_tree() and hud.seal.visible,"The seal appears in the world")
	check(hud.heading.text == Journal.Story.title(14),"Show the finished quest, not the next one")
	var fade := hud.fade
	sync(20)
	sync(21)
	check(hud.fade == fade,"Repeated snapshots and normal steps cannot replay completion")
	menu.show()
	menu.open_journal()
	var book := menu.page.get_child(0) as Menu.Chronicle
	check(book.selected == Journal.TRACK and book.tabs.Z02.stamp.animation != null,"The finished tab animates while the new goal stays selected")
	check(book.tiles[0].stamp.visible and not book.tiles[1].stamp,"Only completed steps are stamped")
	book.choose("Z02")
	for i in book.cards.Z02.steps.size():
		check(book.tiles[i].stamp.visible,"Every confirmed step has its seal")
	check(not book.track.visible and not book.route.visible,"Completed goals cannot be followed")
	menu.open_journal()
	book = menu.page.get_child(0) as Menu.Chronicle
	check(book.tabs.Z02.stamp.visible and not book.tabs.Z02.stamp.animation,"The mark persists without replaying on every open")
	menu.home()
	menu.hide()
	sync(74,"second")
	check(not hud.ribbon.visible,"No retroactive effects on character change")
	sync(75,"second")
	check(hud.heading.text == Journal.Story.title(74),"The finale has its own seal before the epilogue")
	menu.free()
	await create_timer(.15).timeout
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · HUD and chapter seals")
	quit(0 if failures.is_empty() else 1)
