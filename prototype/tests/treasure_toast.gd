extends SceneTree

const HUD := preload("res://field_hud.gd")
const Toast := preload("res://treasure_toast.gd")
const Gear := preload("res://gear.gd")
const L := preload("res://language.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func run():
	root.size = Vector2i(1920,1080)
	var hud := HUD.new()
	root.add_child(hud)
	hud.show()
	hud.area.text = "Cmentarz przy rozstajach"
	hud.quest_title.text = "Milczący dzwon"
	hud.objective.text = "Kaplica Popiołu · pokonaj Dzwonnika na podejściu do kaplicy."
	var card := Toast.new()
	hud.add_child(card)
	check(not card.visible and not card.is_processing(),"Początkowo ukryty")
	check(card.mouse_filter == Control.MOUSE_FILTER_IGNORE and card.socket.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"Łup nie może przejmować sterowania")
	for scale in [0.8,1.0,1.2]:
		root.content_scale_factor = scale
		for i in 4: await process_frame
		for locale in ["pl","en"]:
			L.apply(locale)
			for id in ["iron_ring~edge~herb","mage_gloves","bellheart",""]:
				var chest := "Relikwiarz Popiołu" if locale == "pl" else "Reliquary of Ash"
				card.reveal(chest,id,12,2,id.begins_with("iron"))
				check(card.visible and card.is_processing() and card.modulate.a == 0,"Początek wjazdu")
				card._process(0.9)
				check(card.modulate.a == 1 and card.source == chest.to_upper(),"Nazwa źródła")
				check(hud.get_rect().encloses(card.get_rect()) and card.get_rect().end.y < hud.size.y*0.5-12,
					"Zasłonięty celownik · %s %s" % [scale,id])
				for other in [hud.location_card,hud.quest_card]:
					check(not card.get_rect().intersects(other.get_rect()),"Kolizja z HUD · %s %s" % [scale,id])
				check(card.bottles == "+2" and card.socket.art != null,"Mikstury i ikona")
				if id == "":
					check(card.title == ("+12 złota" if locale == "pl" else "+12 gold") and
						card.coins.is_empty() and card.rarity.is_empty(),"Nie powtarzaj złota ani rzadkości")
				else:
					check(card.title == Gear.title(id) and card.socket.art == Gear.ui_texture(id) and
						card.accent == Gear.COLORS[Gear.tier(id)] and card.coins == "+12","Właściwy przedmiot i rzadkość")
				check(card.duplicate_note.is_empty() != id.begins_with("iron"),"Duplikat")
	hud.objective.text = "Wyrobisko · pokonani 0/7. Pozostałych znajdziesz na mapie [Klawisz]."
	for i in 4: await process_frame
	card.reveal("Skarb Głuchych Żył","iron_ring~edge~herb",12,2,true)
	card._process(0.9)
	check(not card.get_rect().intersects(hud.quest_card.get_rect()),"Długi cel w dzienniku przy 120%")
	card.reveal("Kufer młynarza","",3,0,false)
	card._process(Toast.DURATION-0.2)
	check(card.modulate.a > 0 and card.modulate.a < 1 and card.bottles.is_empty(),"Łagodne wyjście")
	card._process(0.5)
	check(not card.visible and not card.is_processing(),"Wygaśnięcie komunikatu")
	card.reveal("Kufer młynarza","",3,1,false)
	card.clear()
	check(not card.visible and not card.is_processing(),"Zmiana postaci anuluje komunikat")
	hud.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · łup, duplikaty, PL/EN, skala HUD i wygaszanie")
	quit(0 if failures.is_empty() else 1)
