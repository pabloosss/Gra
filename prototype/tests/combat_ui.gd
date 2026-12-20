extends SceneTree

const HUD := preload("res://field_hud.gd")
const Reticle := preload("res://reticle.gd")
const Combat := preload("res://combat_style.gd")
const Settings := preload("res://game_settings.gd")
const L := preload("res://language.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func layout(hud: HUD):
	var screen := root.get_visible_rect()
	var occupied: Array[Rect2] = []
	for item in [hud.location_card,hud.quest_card,hud.vitals,hud.belt,hud.effects,hud.prompt,
			hud.reward_notice,hud.maneuvers,hud.combat_note]:
		var rect: Rect2 = item.get_global_rect()
		check(screen.encloses(rect),"Poza ekranem %s" % rect)
		check(not rect.has_point(screen.get_center()),"Zasłonięty środek %s" % rect)
		for other in occupied:
			check(not rect.intersects(other),"Kolizja %s z %s" % [rect,other])
		occupied.append(rect)

func run():
	var hud := HUD.new()
	root.add_child(hud)
	hud.show()
	var aim := Reticle.new()
	hud.add_child(aim)
	aim.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	aim.size = Vector2(24,24)
	aim.position = (hud.size-aim.size)*0.5
	var p := {"hp":12,"max_hp":17,"mana":8,"max_mana":14,"stamina":15.5,"xp":212,
		"talents":["dodge","leech","frenzy","interrupt","barrage"],"gold":243,"potions":4,"combo":2,
		"class_id":"ranger","melee_weapon":"hunting_bow","shield_ticks":27,"combat_ticks":50,"defense_ticks":7}
	hud.set_weapon(0,false,true,p.melee_weapon)
	hud.set_action("E","Otwórz skrzynię treningową")
	hud.reward_notice.text = "Zadanie ukończone"
	var bar := hud.maneuvers
	var tint := HUD.Emblems.tint("skill_ranger")
	hud.refresh(p,"Trakt pielgrzymów","Poziom 3","Milczący dzwon",HUD.Journey.QUEST[0],12,false)
	hud.combat(p,0.5,0,tint,"Przełamanie")
	check(bar.visible and bar.wait == "0,4" and hud.combat_note.visible,"Czas odnowienia i komunikat")
	for dimensions in [Vector2i(1920,1080),Vector2i(1024,768),Vector2i(960,540)]:
		root.size = dimensions
		for scale in [0.8,1.0,1.2]:
			root.content_scale_factor = scale
			for i in 4: await process_frame
			layout(hud)
	for locale in ["pl","en"]:
		L.apply(locale)
		hud.set_weapon(0,false,true,p.melee_weapon,10,8)
		for id in HUD.Classes.IDS:
			p.class_id = id
			p.momentum = 2
			hud.combat(p,1.0,0,tint,"")
			check(bar.power == bar.Combat.power_name(id) and bar.defense == bar.Combat.defense_name(id),id)
			check((bar.stacks == 2) == (id in ["barbarian","mage"]),"Ładunki klasy "+id)
			check(not hud.combat_note.visible,"Znikający komunikat")
			var cost := Combat.defense_cost(id)
			p.stamina = cost-0.1
			hud.combat(p,0,0,tint,"")
			check(bar.defense_warning == cost and bar.power_warning > 0,"Brak kondycji "+id)
			p.stamina = cost
			hud.combat(p,0,0,tint,"")
			check(not bar.defense_warning,"Minimalny koszt obrony "+id)
			p.stamina = 10
			hud.combat(p,0,0,tint,"")
			check(not bar.power_warning,"Kondycja przywrócona "+id)
		p.riposte_ticks = 15
		p.defense_ticks = 0
		hud.combat(p,0,1.0,tint,"")
		check(bar.guarding and bar.counter > 0 and bar.wait.is_empty(),"Okno na kontrę")
		p.riposte_ticks = 0
		for id in ["mage","necromancer"]:
			p.class_id = id
			p.mana = 0
			p.stamina = Combat.SPARK_COST
			hud.refresh_skill(p,false)
			for slot in [0,1]:
				hud.set_weapon(slot,false,true,"ash_staff",p.stamina,p.mana)
				hud.combat(p,0,0,tint,"")
				var name := "Spark" if L.english() else "Iskra"
				check(hud.spark and hud.belt_title.text.begins_with(name) and bar.power == name,"Iskra")
				check(hud.slots[slot].modulate == Color.WHITE,"Iskra przy dokładnym koszcie")
				hud.set_weapon(slot,false,true,"ash_staff",p.stamina-1,p.mana)
				check(hud.slots[slot].modulate != Color.WHITE,"Brak kondycji na Iskrę")
				hud.set_weapon(slot,false,true,"ash_staff",p.stamina,10)
				check(not hud.spark,"Powrót do zwykłego czaru po regeneracji")
		p.class_id = "knight"
		hud.refresh_skill(p,false)
		hud.set_weapon(1,false,true,"",p.stamina,0)
		check(not hud.spark,"Rycerz nie zna Iskry")
	L.apply("pl")
	hud.refresh(p,"Osada","","","",1,true)
	hud.combat(p,1.0,0,tint,"Przełamanie")
	check(not bar.visible and not hud.combat_note.visible,"Azyl")
	hud.refresh(p,"Trakt","","","",1,false)
	p.combat_ticks = 0
	hud.combat(p,0,0,tint,"")
	check(not bar.visible,"Koniec walki")
	hud.combat(p,0.2,0,tint,"")
	check(bar.visible,"Ładowanie pierwszego ciosu")
	p.hp = 0
	hud.combat(p,0.2,0,tint,"Przełamanie")
	check(not bar.visible and not hud.combat_note.visible,"Śmierć")
	aim.combat(1.0,0,tint,true)
	check(aim.charge == 1 and not aim.hit,"Ładowanie nie oznacza trafienia")
	aim.mark(true)
	check(aim.hit and aim.is_processing(),"Potwierdzenie trafienia")
	aim._process(0.5)
	check(not aim.is_processing(),"Koniec impulsu celownika")
	aim.mark(false)
	var prefs := Settings.new()
	prefs.set_value("game","crosshair",false)
	prefs.set_value("game","hit_marker",false)
	aim.configure(prefs)
	aim.combat(0,1,tint,true)
	aim.mark(true)
	check(not aim.visible and not aim.is_processing(),"Wyłączony celownik i znacznik")
	hud.free()
	for error in failures: printerr(error)
	if failures.is_empty(): print("OK · HUD walki, sześć klas, celownik, obrona, kontratak oraz PL/EN")
	quit(0 if failures.is_empty() else 1)
