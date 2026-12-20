extends RefCounted

const L := preload("res://language.gd")
const Quests := preload("res://quests.gd")
const Expedition := preload("res://expedition.gd")

# Index 0 is the offer, 1–4 the field objectives, 5 the hand-in.
# When the reward has been claimed, the index is past the last tile.
static func entry(id: String, states: Dictionary, chapel: int, contract: Dictionary, total: int, story_accepted := false) -> Dictionary:
	if id == Expedition.TRACK: return mine_entry(contract,total,chapel,story_accepted)
	var job := Quests.job_for(id)
	if job.is_empty(): return {}
	var stage := Quests.bell_stage(states,chapel,story_accepted) if id == Quests.STORY else Quests.progress(states,id)
	var goal := Quests.goal(id)
	var names: Array[String] = []
	var steps: Array[String] = []
	var hints: Array[String] = [L.t(job.intro)]
	for name in job.names: names.append(L.t(name))
	for i in range(-1,goal+1): steps.append(L.t(Quests.objective(id,i)))
	for hint in job.hints: hints.append(L.t(hint))
	hints.append(L.t(job.handoff))
	var index := clampi(stage+1,0,steps.size())
	var status := "offered"
	if stage > goal: status = "done"
	elif stage == goal: status = "ready"
	elif stage >= 0: status = "active"
	elif not Quests.unlocked(id,states):
		status = "locked"
		var previous: String = Quests.CHAIN[Quests.CHAIN.find(id)-1]
		hints[0] = L.t("Najpierw odbierz nagrodę za zadanie „%s”.") % L.t(Quests.job_for(previous).title)
	var data := {"title":L.t(job.title),"giver":job.name,"location":L.t(job.location),"status":status,
		"names":names,"steps":steps,"index":index,"reward":Quests.reward_text(id),"hints":hints,
		"hint":L.t(job.thanks) if status == "done" else hints[index]}
	if id == Quests.RAID:
		data.reward += L.t(" · jeden pierścień do wyboru") if status != "done" else L.t(" · pierścień lub jego równowartość")
		if status != "done": data.choices = Quests.RINGS
	if id == Quests.STORY: data.reward_item = "bellheart"
	return data

static func story_entry(chapel: int, accepted: bool, states := {}) -> Dictionary:
	return entry(Quests.STORY,states,chapel,{},0,accepted)

static func mine_entry(saved: Dictionary, total: int, chapel: int, accepted := false) -> Dictionary:
	var contract := Expedition.restore({}) if saved.is_empty() else saved
	var depth := Expedition.depth(contract)
	var locked: bool = contract.state == "idle" and (chapel < 2 or accepted)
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
		hint = L.t("Odbierz od Warty amulet za „Milczący dzwon”, żeby odblokować wyprawy.")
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

# Tracking is restricted to accepted quests. The campaign view can inspect
# any act through entry() without accepting it or changing the tracked task.
static func journal(states: Dictionary, chapel: int, contract: Dictionary, total: int, story_accepted: bool) -> Dictionary:
	var entries := {}
	for id in Quests.CHAIN:
		var stage := Quests.bell_stage(states,chapel,story_accepted) if id == Quests.STORY else Quests.progress(states,id)
		if stage >= 0 and stage <= Quests.goal(id):
			entries[id] = entry(id,states,chapel,contract,total,story_accepted)
	if contract.get("state","idle") in ["active","ready"]:
		entries[Expedition.TRACK] = mine_entry(contract,total,chapel,story_accepted)
	return entries

static func target_path(id: String, states: Dictionary, chapel: int, contract: Dictionary, accepted := false) -> NodePath:
	if id == "Zepsucie": return ^"Trop"
	if id == Expedition.TRACK:
		match contract.get("state","idle"):
			"active": return ^"Jaskinia/Wejscie"
			"ready": return ^"Rynek/Strazniczka"
		if chapel == 2: return ^"Rynek/Strazniczka"
		# A locked commission can still point to the current ritual objective.
		id = Quests.STORY
	var stage := Quests.bell_stage(states,chapel,accepted) if id == Quests.STORY else Quests.progress(states,id)
	return Quests.target_path(id,stage)
