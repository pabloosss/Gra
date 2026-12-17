extends SceneTree

const HUD := preload("res://field_hud.gd")
const Journey := preload("res://journey.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func run():
	var hud := HUD.new()
	root.add_child(hud)
	hud.show()
	var hero := {"hp":12,"max_hp":17,"mana":8,"max_mana":14,"stamina":15.5,"xp":212,
		"talents":["dodge","leech","frenzy","interrupt"],"gold":243,"potions":4,"combo":2}
	hud.fps.text = "144 FPS"
	hud.set_weapon(0,false,true,"watch_halberd")
	hud.set_action("E","Otwórz skrzynię treningową")
	hud.reward_notice.text = "Zadanie ukończone"
	hud.refresh(hero,"Cmentarz przy rozstajach",Journey.level_progress(hero.xp),"Milczący dzwon",Journey.QUEST[0],12,false)
	check(hud.vitals.values == [12,8,15] and hud.vitals.limits == [17,14,20],"Wartości życia, many i kondycji.")
	check("22 / 95 PD" in hud.region_status.text and hud.experience.visible and absf(hud.experience.value-100.0*22/95) < 0.1,"Postęp względem progów bieżącego poziomu.")
	check(hud.melee_icon.texture == HUD.Gear.texture("watch_halberd") and hud.quantity.text == "4","Broń i zapas mikstur.")
	for dimensions in [Vector2i(1920,1080),Vector2i(1280,800),Vector2i(1024,768)]:
		root.size = dimensions
		for scale in [0.8,1.0,1.2]:
			root.content_scale_factor = scale
			for i in 5: await process_frame
			var screen := root.get_visible_rect()
			var occupied: Array[Rect2] = []
			for item in [hud.location_card,hud.quest_card,hud.vitals,hud.belt,hud.effects,hud.prompt,hud.reward_notice]:
				var rect: Rect2 = item.get_global_rect()
				var context := "%s, %.0f%% · %s" % [dimensions,scale*100,rect]
				check(screen.encloses(rect),"Element poza oknem · " + context)
				check(not rect.has_point(screen.get_center()),"Zasłonięty celownik · " + context)
				for other in occupied:
					check(not rect.intersects(other),"Nachodzące panele · %s i %s" % [context,other])
				occupied.append(rect)
	hero.hp = 5
	hero.xp = 600
	hud.refresh(hero,"Trakt pielgrzymów",Journey.level_progress(hero.xp),"","",1,false)
	check(not hud.quest_card.visible and hud.experience.value == 100,"Brak śledzonego zadania i maksymalny poziom.")
	check(hud.vitals.is_processing(),"Utrata życia powinna pokazać ślad obrażeń.")
	hud.vitals._process(1.0)
	check(not hud.vitals.is_processing(),"Wygaszony ślad nie powinien aktualizować się co klatkę.")
	hud.refresh(hero,Journey.Cave.TITLE,"Głębia 2   ·   Pozostali wrogowie 2/7","","",1,false)
	check(not hud.experience.visible,"Postęp wyprawy zastępuje pasek poziomu w kopalni.")
	hud.set_recovery(12,0.05)
	check(hud.recovery_labels[0].visible and hud.recovery_labels[1].text == "0.6","Odliczanie po ataku.")
	hud.set_recovery(0,0.05)
	check(not hud.recovery_labels[0].visible,"Odliczanie gaśnie po odzyskaniu gotowości.")
	hud.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · HUD, postęp, pasek broni oraz skalowanie")
	quit(0 if failures.is_empty() else 1)
