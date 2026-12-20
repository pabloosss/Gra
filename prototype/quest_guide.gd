extends RefCounted

const L := preload("res://language.gd")

const Quests := preload("res://quests.gd")
const Journey := preload("res://journey.gd")
const Expedition := preload("res://expedition.gd")

# The index is the first unfinished step. A completed entry points past the list.
static func entry(id: String, states: Dictionary, chapel: int, contract: Dictionary, total: int, story_accepted := false) -> Dictionary:
	if id == Quests.STORY: return story_entry(chapel,story_accepted)
	if id == Expedition.TRACK: return mine_entry(contract,total,chapel)
	var job := Quests.job_for(id)
	if job.is_empty(): return {}
	var stage := Quests.progress(states,id)
	var goal := Quests.goal(id)
	var steps: Array[String] = [L.t(job.meet)]
	if id == "Kupiec":
		steps.append(L.t("Pokonaj dwa szczury przy młynie (%d/2).") % clampi(stage,0,goal))
	else:
		for step in job.steps: steps.append(L.t(step))
	steps.append(L.t(job["return"]))
	var index := 0
	var status := "offered"
	var hint := "W rozmowie wybierz „Przyjmij zadanie”, żeby zacząć."
	if id == Quests.RAID and not Quests.orders_unlocked(states):
		status = "locked"
		hint = "Najpierw oddaj Warcie księgę w zadaniu „Ostatni meldunek”."
	elif stage > goal:
		index = steps.size()
		status = "done"
		hint = job.thanks
	elif stage == goal:
		index = steps.size()-1
		status = "ready"
		hint = "Na miejscu naciśnij [E] i wybierz „Oddaj zadanie i odbierz nagrodę”."
	elif stage >= 0:
		index = 1 if id == "Kupiec" else stage + 1
		status = "active"
		hint = job.hints[stage]
	var data := {"title":L.t(job.title),"giver":job.name,"location":L.t(job.location),"status":status,
		"steps":steps,"index":index,"reward":Quests.reward_text(id),"hint":L.t(hint)}
	if id == Quests.RAID:
		data.reward += L.t(" · jeden pierścień do wyboru") if status != "done" else L.t(" · pierścień lub jego równowartość")
		if status == "ready": data.hint = L.t("Orkowie ruszą na młyn o świcie. Ostrzeż Wartę przy bramie [E] i wybierz nagrodę.")
		if status != "done": data.choices = Quests.RINGS
	return data

static func story_entry(chapel: int, accepted: bool) -> Dictionary:
	var steps: Array[String] = [L.t("Pokonaj Dzwonnika przed Kaplicą Popiołu."),L.t("Pociągnij za linę dzwonu [E]."),L.t("Wróć do Warty przy bramie osady.")]
	var status := "active"
	var index := chapel
	if chapel == 2:
		status = "ready" if accepted else "done"
		if not accepted: index = steps.size()
	elif not accepted: status = "offered"
	var hints := [
		"Wyjdź przez bramę, miń Spalony Młyn i wybierz drogę przez cmentarz lub wypaloną wieś. Obie schodzą się przed kaplicą. Gdy Dzwonnik zacznie zamach, wyjdź poza ognisty krąg.",
		"Masz już serce dzwonu. Podejdź do liny przed kaplicą i naciśnij [E].",
		"Zostaw wolne miejsce w plecaku. Warta czeka na ciebie przy bramie osady.",
		"Dzwon znów słychać w osadzie. Przy bramie Warta organizuje wyprawy do Wyrobiska Głuchych Żył."
	]
	return {"title":L.t(Quests.STORY_TITLE),"giver":"Warta","location":L.t("Brama osady"),
		"status":status,"steps":steps,"index":index,"hint":L.t(hints[index]),"reward":L.t(Journey.REWARD_TEXT),"reward_item":"bellheart"}

static func mine_entry(saved: Dictionary, total: int, chapel: int) -> Dictionary:
	var contract := Expedition.restore({}) if saved.is_empty() else saved
	var depth := Expedition.depth(contract)
	var locked := depth > 0 and chapel < 2
	var title := L.t(Expedition.TITLE) if depth == 0 else L.t("Próba głębi %d") % depth
	var steps: Array[String] = []
	if locked: steps.append(L.t("Ukończ „Milczący dzwon”."))
	steps.append(L.t("Przyjmij wyprawę u Warty."))
	steps.append(L.t("Wejdź do wyrobiska za młynem [E]."))
	var clear_step := L.t("Pokonaj wszystkich w obu odnogach.")
	if total > 0: clear_step = L.t("Oczyść obie odnogi wyrobiska (%d/%d).") % [contract.slain.size(),total]
	steps.append(clear_step)
	steps.append(L.t("Wróć do Warty po zapłatę."))
	var status := "offered"
	var index := 0
	var hint := L.t("Przy bramie naciśnij [E], wybierz „%s”, a potem „Przyjmij wyprawę”.") % title
	if locked:
		status = "locked"
		hint = L.t(Journey.QUEST[chapel]) + L.t(" Po uruchomieniu dzwonu wróć do Warty.")
	elif contract.state == "ready":
		status = "ready"
		index = 3
		hint = L.t("Wyjdź przez wejście z torami [E]. U Warty wybierz „%s”, a potem „Odbierz zapłatę”.") % title
		if not contract.get("ore_taken",false): hint += L.t(" Przed powrotem możesz zebrać rudę przy żyle w ostatniej komorze [E]. Dobromir płaci za próbkę 4 złota.")
		if depth > 0: hint += L.t(" Zostaw w plecaku miejsce na przedmiot.")
	elif contract.state == "active":
		status = "active"
		index = 1
		hint = L.t("Z osady idź do młyna. Na rozstajach szukaj skalnego wejścia z latarnią. Podejdź do niego i naciśnij [E].")
		if not contract.run.is_empty():
			index = 2
			hint = L.t("Wejście jest za młynem, przy latarni. Pod ziemią sprawdź obie odnogi za torami. Pod M zobaczysz żywych wrogów i wyjście.")
			if depth >= 3: hint += L.t(" Przy błękitnej żyle wybiegnij z kręgu, zanim Nadzorca uderzy.")
	var reward := Expedition.terms(contract)
	var prize: String = contract.get("prize","")
	if not prize.is_empty(): reward += " · " + Expedition.Gear.title(prize)
	return {"title":title,"giver":"Warta","location":L.t("Brama osady"),"status":status,"steps":steps,
		"index":index,"reward":reward,"hint":hint,"reward_item":prize}

static func journal(states: Dictionary, chapel: int, contract: Dictionary, total: int, story_accepted: bool) -> Dictionary:
	var entries := {}
	for id in [Quests.STORY,"Kupiec","Zielarka","Strazniczka",Quests.RAID,Expedition.TRACK]:
		var data := entry(id,states,chapel,contract,total,story_accepted)
		if data.status in ["active","ready"]: entries[id] = data
	return entries

static func target_path(id: String, states: Dictionary, chapel: int, contract: Dictionary) -> NodePath:
	if id.is_empty(): return NodePath()
	if id == Expedition.TRACK:
		if contract.get("state","idle") == "active": return NodePath("Jaskinia/Wejscie")
		if contract.get("state","idle") == "ready" or contract.get("clears",0) == 0 or chapel == 2:
			return NodePath("Rynek/Strazniczka")
		# A deeper commission opens after the bell. Point to its current objective.
	elif id != Quests.STORY:
		return Quests.target_path(id,Quests.progress(states,id))
	if chapel == 0: return NodePath("PunktyStartowe/Potwory/DzwonnikPrzyKaplicy")
	if chapel == 1: return NodePath("ZabudowaniaTraktu/Dzwon")
	return NodePath("Rynek/Strazniczka")
