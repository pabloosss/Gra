extends SceneTree

const HUD := preload("res://field_hud.gd")
const Journey := preload("res://journey.gd")
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func _initialize(): run.call_deferred()

func check_talents(hud: HUD, hero: Dictionary):
	var p := hero.duplicate(true)
	p.xp = 600
	p.hp = 5
	p.max_hp = 10
	p.merge({"class_id":"barbarian","melee_weapon":"wood_axe","offhand":""},true)
	p.talents = ["bleed","leech","frenzy","rage","dodge","counter"]
	hud.refresh_talents(p)
	check(hud.rage.visible,"Szał przy dokładnie połowie życia.")
	p.hp += 1
	hud.refresh_talents(p)
	check(not hud.rage.visible,"Wyleczenie wygasza Szał.")
	p.class_id = "knight"
	p.talents = ["block","aegis","interrupt","dodge"]
	p.block_ticks = 160
	hud.refresh_talents(p)
	check(not hud.parry.visible,"Parowanie wymaga tarczy.")
	p.offhand = "buckler~edge"
	p.aegis_ticks = 24
	hud.refresh_talents(p)
	check(hud.parry.visible and hud.parry.symbol.talent == "aegis" and "2 s" in hud.parry.value.text,
		"Bastion zastępuje odliczanie parowania.")
	p.aegis_ticks = 0
	p.block_ticks = 120
	hud.refresh_talents(p)
	check(hud.parry.symbol.talent == "block" and "6 s" in hud.parry.value.text,"Powrót odliczania parowania.")
	p.class_id = "ranger"
	p.talents = ["volley","ricochet","barrage","frenzy","bleed","hunt"]
	p.barrage_count = 2
	hud.refresh_talents(p)
	check(not hud.barrage.visible and not hud.parry.visible,"Deszcz strzał pojawia się dopiero po założeniu łuku.")
	p.melee_weapon = "hunting_bow~edge"
	p.offhand = ""
	hud.refresh_talents(p)
	check(hud.barrage.visible and "2/3" in hud.barrage.value.text and hud.frenzy.visible,
		"Licznik salw działa niezależnie od serii trafień.")
	p.class_id = "rogue"
	p.melee_weapon = "hooked_dagger"
	p.talents = ["dodge","breath","veil","flicker"]
	p.flicker_ticks = 1
	hud.refresh_talents(p)
	check(hud.flicker.visible and "1 s" in hud.flicker.value.text,"Ostatni moment na ponowienie ciosu.")
	p.flicker_ticks = 0
	hud.refresh_talents(p)
	check(not hud.flicker.visible,"Wykorzystany Krok cienia znika.")
	p.class_id = "mage"
	p.talents = ["twin","blast","echo","nova"]
	p.nova_ticks = 101
	hud.refresh_talents(p)
	check(hud.nova.visible and "6 s" in hud.nova.value.text,"Czas odnowienia Kręgu mrozu.")
	p.class_id = "necromancer"
	p.talents = ["curse","drain","bone","thorns","grave","lich"]
	p.drain_ticks = 21
	p.bone_shield = true
	hud.refresh_talents(p)
	check(not hud.nova.visible and hud.bone.visible and hud.drain.visible and "2 s" in hud.drain.value.text,
		"Pancerz i Wyssanie Nekromanty.")
	p.bone_shield = false
	p.grave_ticks = 40
	p.lich_ticks = 1199
	p.drain_ticks = 0
	hud.refresh_talents(p)
	check(not hud.bone.visible and hud.drain.value.text == "Wyssanie" and hud.grave.visible and "60 s" in hud.lich.value.text,"Osłona zużyta, Wyssanie ponownie dostępne.")
	p.hp = 0
	hud.refresh_talents(p)
	for badge in hud.effects.get_children():
		check(not badge.visible,"Po śmierci bohatera znika efekt " + badge.symbol.talent)

func check_layout(hud: HUD):
	for dimensions in [Vector2i(1920,1080),Vector2i(1280,800),Vector2i(1024,768),Vector2i(960,540)]:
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

func check_skills(hud: HUD, hero: Dictionary):
	var p := hero.duplicate(true)
	var icons: Array[Texture2D] = []
	p.model = 23
	p.gold = 1234567
	for id in HUD.Classes.IDS:
		var skill: Dictionary = HUD.Skills.SKILLS[id]
		p.class_id = id
		p.skill_cooldown = 0
		p.mana = 0
		p.stamina = 0
		p[skill.resource] = skill.cost
		hud.refresh(p,"Trakt pielgrzymów",Journey.level_progress(p.xp),"Milczący dzwon",Journey.QUEST[0],12,false)
		for i in 3: await process_frame
		check(hud.skill_icon.is_visible_in_tree() and hud.skill_icon.texture and hud.skill_icon.texture not in icons,
			"Własna ikona klasy " + id)
		icons.append(hud.skill_icon.texture)
		var bar := hud.skill_caption
		var text_width := bar.get_theme_font("font").get_string_size(bar.text,HORIZONTAL_ALIGNMENT_LEFT,-1,bar.get_theme_font_size("font_size")).x
		check(bar.text == skill.name and text_width <= bar.size.x,"Pełna nazwa zdolności " + id)
		var resource := "max_mana" if skill.resource == "mana" else "stamina"
		check(hud.skill_resource.texture == HUD.Emblems.icon(resource) and hud.skill_cost.text == str(skill.cost),
			"Właściwy zasób i koszt " + id)
		check(hud.skill_icon.self_modulate == Color.WHITE and not hud.skill_meter.visible and not hud.skill_clock.visible,
			"Zdolność gotowa przy dokładnym koszcie " + id)
		p[skill.resource] -= 1
		hud.refresh_skill(p,false)
		check(hud.skill_icon.self_modulate != Color.WHITE,"Brak zasobów blokuje " + id)
		p[skill.resource] += 1
		hud.refresh_skill(p,true)
		check(hud.skill_icon.self_modulate != Color.WHITE,"Azyl blokuje " + id)
		p.skill_cooldown = skill.cooldown >> 1
		hud.refresh_skill(p,false)
		check(hud.skill_clock.visible and hud.skill_meter.visible and is_equal_approx(hud.skill_meter.anchor_right,0.5),
			"Czytelny postęp odnowienia " + id)
	p.class_id = "knight"
	p.shield_ticks = 21
	p.skill_cooldown = 161
	hud.refresh_skill(p,false)
	check("2 s" in hud.skill_caption.text and hud.skill_clock.text == "9 s","Pozostała osłona i odnowienie liczą się niezależnie.")
	p.shield_ticks = 0
	hud.refresh_skill(p,false)
	check(hud.skill_caption.text == HUD.Skills.SKILLS.knight.name,"Wygasła osłona znika.")

func check_summons(hud: HUD, hero: Dictionary):
	var width := hud.belt.size.x
	var p := hero.duplicate(true)
	p.merge({"class_id":"necromancer","model":22,"mana":3,"talents":["bone","drain","grave","lich"],
		"bone_shield":true,"grave_ticks":40,"summon_time":599,"summon_cooldown":299,"summons":[{},{}]},true)
	hud.refresh(p,"Trakt pielgrzymów",Journey.level_progress(p.xp),"Milczący dzwon",Journey.QUEST[0],12,false)
	await check_layout(hud)
	check(hud.skill_icon.is_visible_in_tree() and hud.skill_icon.texture == HUD.Emblems.icon("summon") and is_equal_approx(hud.belt.size.x,width),
		"Nekromanta zachowuje ikonę przywołania po zmianie wyglądu.")
	check(hud.skill_caption.text == "Straż 2/2 · 30 s" and hud.skill_clock.visible and hud.skill_clock.text == "15 s",
		"Czas życia straży i odnowienie liczą się niezależnie.")
	p.summon_limit = 5
	p.talents.append_array(["army_clock","army_clock","army_clock","lich"])
	p.summon_cooldown = 90
	p.shield_ticks = 40
	hud.refresh_skill(p,false)
	hud.refresh_talents(p)
	check(hud.skill_caption.text == "Straż 2/5 · 30 s" and is_equal_approx(hud.skill_meter.anchor_right,0.5),
		"Limit aktywnego przywołania i krótsze odnowienie Legionu")
	check(hud.protection.visible and hud.lich.value.text != "Brak many","Osłona i niższy koszt Filakterium")
	p.summon_limit = 2
	p.shield_ticks = 0
	p.summon_cooldown = 0
	p.summon_time = 1
	p.summons.pop_back()
	hud.refresh_skill(p,false)
	check(hud.skill_caption.text == "Straż 1/2 · 1 s" and not hud.skill_clock.visible and hud.skill_icon.self_modulate == Color.WHITE,
		"Ostatni szkielet nadal żyje i zaklęcie jest gotowe.")
	p.summons.clear()
	p.mana = 2
	hud.refresh_skill(p,false)
	check(hud.skill_caption.text == "Straż umarłych" and hud.skill_cost.text == "3" and hud.skill_icon.self_modulate != Color.WHITE,
		"Po utracie strażników ikona nadal sygnalizuje brak many.")
	p.mana = 3
	hud.refresh_skill(p,true)
	check(hud.skill_icon.self_modulate != Color.WHITE,"Przywołanie jest niedostępne w azylu.")
	hud.set_recovery(7,0.05)
	hud.refresh_skill(p,false)
	check(hud.skill_clock.visible and hud.skill_clock.text == "0.4","Kończy się wspólne odnowienie broni i zaklęć.")
	hud.set_recovery(0,0.05)
	p.hp = 0
	hud.refresh_skill(p,false)
	check(not hud.skill_status.visible,"Śmierć chowa licznik straży.")
	p.hp = 5
	p.class_id = "mage"
	p.model = 23
	hud.refresh_skill(p,false)
	for i in 4: await process_frame
	check(hud.skill_icon.texture == HUD.Emblems.icon("skill_mage") and is_equal_approx(hud.belt.size.x,width),
		"Mag z wyglądem Nekromanty ma własną ikonę na pasku o stałej szerokości.")

func run():
	var hud := HUD.new()
	root.add_child(hud)
	hud.show()
	var hero := {"hp":12,"max_hp":17,"mana":8,"max_mana":14,"stamina":15.5,"xp":212,
		"talents":["dodge","leech","frenzy","interrupt"],"gold":243,"potions":4,"combo":2,"character_id":"hud","trophies":{"count":10}}
	hud.fps.text = "144 FPS"
	hud.set_weapon(0,false,true,"watch_halberd")
	hud.set_action("E","Otwórz skrzynię treningową")
	hud.reward_notice.text = "Zadanie ukończone"
	hud.refresh(hero,"Cmentarz przy rozstajach",Journey.level_progress(hero.xp),"Milczący dzwon",Journey.QUEST[0],12,false)
	check(hud.vitals.values == [12,8,15] and hud.vitals.limits == [17,14,20],"Wartości życia, many i kondycji.")
	hero.max_stamina = 26
	hud.vitals.refresh(hero)
	check(hud.vitals.amounts[2] == "15 / 26","HUD uwzględnia wytrenowaną kondycję.")
	check("22 / 95 PD" in hud.region_status.text and hud.experience.visible and absf(hud.experience.value-100.0*22/95) < 0.1,"Postęp względem progów bieżącego poziomu.")
	check(hud.melee_icon.texture == HUD.Gear.texture("watch_halberd") and hud.quantity.text == "4","Broń i zapas mikstur.")
	await check_layout(hud)
	var combat_loot := hero.duplicate(true)
	combat_loot.xp += 7
	hud.trophies.refresh(combat_loot,false)
	combat_loot.gold += 5
	hud.trophies.refresh(combat_loot,false)
	hud.trophies.refresh(combat_loot,false)
	check(hud.trophies.totals == Vector2i(7,5),"Łączny zysk z walki i późniejszego podniesienia monet.")
	hud.trophies._process(2.1)
	check(not hud.trophies.is_processing() and hud.trophies.totals == Vector2i.ZERO,"Powrót do progu nagrody.")
	hud.trophies.refresh(hero,true)
	await check_skills(hud,hero)
	await check_summons(hud,hero)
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
	check_talents(hud,hero)
	hud.free()
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · HUD, postęp, broń, zdolności sześciu klas i skalowanie")
	quit(0 if failures.is_empty() else 1)
