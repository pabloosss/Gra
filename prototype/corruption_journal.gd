extends RefCounted

## Each entry is built from the local hero's confirmed step. Never put the
## contents of a future card in a tooltip, in a hidden node or in AI context.
const L := preload("res://language.gd")
const Story := preload("res://corruption_script.gd")
const Rewards := preload("res://corruption_rewards.gd")
const TRACK := "Zepsucie"
const STARTS := [0,10,20,30,40,50,60,70,75,80]
const NAMES := ["Dobromir","Ruta","Ruta","Kostek","Dobromir · Ruta · Warta","Kostek","Warta","Warta · Kostek","Dobromir"]
# Cells on the three existing sheets of the illustrated journal.
const ICONS := [
	[0,3,19,15,22], [6,1,2,26,11], [30,13,16,26,17],
	[22,0,3,4,14], [7,9,10,12,16,14], [13,14,16,12],
	[12,26,13,18,17], [24,13,27,26,17], [3,0]
]

static func chapter(step: int) -> int:
	return STARTS.bsearch(step,false)-1

static func entry(states: Dictionary, number := -1, include_history := false) -> Dictionary:
	var step: int = states.trakt_step
	var current := chapter(step)
	if number == -1: number = current
	var unavailable := L.t("Zablokowane")
	if number > current or number >= ICONS.size():
		return {"title":unavailable,"status":"locked","tab":str(number+1)}
	var first := Story.STEPS.find(STARTS[number])
	var finish := Story.STEPS.find(STARTS[number+1])
	var done := number < current
	var stage: int = Story.STEPS[finish-1] if done else step
	var index := finish-first if done else Story.STEPS.find(step)-first
	var state := "done" if done else "ready" if step in [4,14,34,64,74] else "active"
	var title := Story.title(stage)
	var tab := str(number+1) if number < 8 else "E"
	var prefix := "Epilogue" if L.english() else "Epilog"
	if number < 8: prefix = ("Quest %d" if L.english() else "Zadanie %d") % (number+1)
	var steps: Array[String] = []
	var hints: Array[String] = []
	var art: Array[int] = []
	var scenes := {}
	for i in range(finish-first):
		var key: int = Story.STEPS[first+i]
		if key > step:
			steps.append(unavailable)
			hints.append("")
			art.append(35)
			continue
		steps.append(Story.objective_with_count(states) if key == step else Story.objective(key))
		hints.append(Story.hint(key,states.get("count",0) if key == step else 0))
		art.append(ICONS[number][i])
		if key < step and include_history:
			var lines := Story.scene(key)
			if not lines.is_empty(): scenes[i] = lines
	var last: int = Story.STEPS[finish-1]
	var reward := ""
	if Rewards.REWARDS.has(last):
		var pay: Array = Rewards.REWARDS[last]
		reward = L.t("%d złota · %d PD") % pay if pay[0] else (("%d XP" if L.english() else "%d PD") % pay[1])
		if done and last == 24: reward += " · Kostek"
		if last == 74 and (done or step == 74): reward += " · " + L.t("Głos Popiołu")
	var giver: String = NAMES[number]
	var place := L.t("Osada pod Dzwonnicą")
	if giver == "Kostek": place = "travelling with you" if L.english() else "towarzyszy ci w drodze"
	elif giver == "Warta": place = L.t("Brama osady")
	return {"title":title,"caption":prefix + "   ·   " + title,"tab":tab,"index":index,"status":state,
		"steps":steps,"hints":hints,"hint":"" if done else hints[index],"reward":reward,"giver":giver,
		"location":place,
		"art":art,"scenes":scenes,"checkpoint":stage}

static func pages(states: Dictionary) -> Dictionary:
	var current := chapter(states.trakt_step)
	var result := {}
	for i in (9 if current >= 8 else 8):
		var key := TRACK if i == current else "Z%02d" % (i+1)
		result[key] = entry(states,i,true)
	return result

# Visitors keep their services throughout the investigation. Their idle
# lines use only facts already shared with this character.
static func greeting(npc: String, step: int) -> String:
	match npc:
		"Kupiec":
			if step >= 76: return "The bread smells good again." if L.english() else "Chleb znowu pachnie, jak trzeba."
			if step >= 41: return "The lads are sharing out the peas. I can still fit a sword to your hand." if L.english() else "Chłopcy rozdzielają groch. Ja ci jeszcze dobiorę miecz do ręki."
			return "Watch the edge. Here, hold it through this cloth." if L.english() else "Uważaj na ostrze. Masz, chwyć przez tę szmatę."
		"Zielarka":
			if step >= 75: return "They slept through the night. My first quiet morning in days." if L.english() else "Przespali całą noc. Pierwszy raz od paru dni mam spokojny poranek."
			if step >= 43: return "I've got help with the brew now. Come here, let me see that wound." if L.english() else "Mam już pomoc przy naparze. Chodź bliżej, pokaż tę ranę."
			return "Wash the dust off your hands. Then I'll see to your wounds." if L.english() else "Zmyj pył z rąk. Zaraz obejrzę rany."
		_:
			if step >= 75: return "The patrol came back at dawn. They only saw deer." if L.english() else "Patrol wrócił o świcie. Widzieli tylko sarny."
			if step >= 64: return "We held. I can still feel the crank against my palm." if L.english() else "Utrzymaliśmy bramę. Jeszcze czuję korbę w dłoni."
			return "Stay on the trail past the gate. The ground gives way by the ditch." if L.english() else "Za bramą trzymaj się traktu. Przy rowie osuwa się ziemia."
