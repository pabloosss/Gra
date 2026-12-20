extends RefCounted

const L := preload("res://language.gd")

const Gear := preload("res://gear.gd")
const Classes := preload("res://hero_classes.gd")
const Bag := preload("res://backpack.gd")
const Economy := preload("res://economy.gd")
const Journey := preload("res://journey.gd")
const TRACK := "Wyrobisko"
const TITLE := "Wyrobisko Głuchych Żył"
const MAX_DEPTH := 5

static func restore(saved: Dictionary) -> Dictionary:
	return {
		"state":saved.get("state","idle"), "clears":maxi(0,saved.get("clears",0)),
		"slain":saved.get("slain",[]).duplicate(), "run":saved.get("run",""), "prize":saved.get("prize",""),
		"ore_taken":saved.get("ore_taken",false)
	}

static func depth(contract: Dictionary) -> int:
	return mini(contract.clears,MAX_DEPTH)

static func gold(contract: Dictionary) -> int:
	return 12 + 3 * mini(depth(contract),4)

static func xp(contract: Dictionary) -> int:
	return 10 + depth(contract) * 3

static func objective(contract: Dictionary, total: int, chapel: int) -> String:
	match contract.state:
		"active":
			if contract.run.is_empty(): return L.t("Za młynem znajdź wejście z latarnią. Zejdź do wyrobiska [E].")
			if total <= 0: return L.t("Oczyść obie odnogi wyrobiska. Mapa [M] pokazuje żywych wrogów.")
			return L.t("Wyrobisko · pokonani %d/%d. Pozostałych znajdziesz na mapie [M].") % [contract.slain.size(),total]
		"ready": return L.t("Wróć do Warty przy bramie i odbierz zapłatę za wyrobisko.")
	if contract.clears == 0: return L.t("Przy bramie osady zapytaj Wartę o jaskinię pod Traktem.")
	if chapel < 2: return L.t("Ukończ „Milczący dzwon”, aby otworzyć drogę na pierwszą głębię.")
	return L.t("Warta przy bramie wydaje zlecenie na głębię %d.") % depth(contract)

# Keep counting completed contracts after the mine stops scaling at depth 5.
static func legendary_turn(contract: Dictionary) -> bool:
	return contract.clears >= 2 and contract.clears % 2 == 0

static func terms(contract: Dictionary) -> String:
	var reward := L.t("%d złota · %d PD") % [gold(contract),xp(contract)]
	if depth(contract) == 0: return reward
	# QuestGuide shows the saved item's name next to these terms.
	if contract.get("state","") == "ready":
		if Gear.tier(contract.get("prize","")) == Gear.Rarity.LEGENDARY:
			return reward + (" · legendary weapon" if L.english() else " · legendarna broń")
	elif legendary_turn(contract):
		return reward + (" · legendary weapon or an item with two engravings if you own all six" if L.english()
			else " · legendarna broń lub łup z dwoma rytami, jeśli masz już komplet")
	return reward + L.t(" · przedmiot z dwoma rytami")

static func accept(contract: Dictionary, chapel: int) -> bool:
	if contract.state != "idle" or (contract.clears > 0 and chapel < 2): return false
	contract.state = "active"
	contract.ore_taken = false
	return true

static func sample_available(contract: Dictionary, run_id: String) -> bool:
	return contract.state == "ready" and not contract.get("ore_taken",false) and not run_id.is_empty() and contract.run == run_id

static func finish(contract: Dictionary, actor: Dictionary):
	if contract.state != "active": return
	contract.state = "ready"
	if depth(contract) == 0: return
	# Resolve each participant's prize once, before the party leaves the mine.
	if legendary_turn(contract):
		var missing := Gear.SIGNATURES.values()
		for item in actor.owned: missing.erase(Gear.base(item))
		for item in actor.get("vault",[]): missing.erase(Gear.base(item))
		if not missing.is_empty():
			var preferred: String = Gear.SIGNATURES[Classes.id(actor)]
			contract.prize = preferred if preferred in missing else missing.pick_random()
			return
	contract.prize = Gear.roll("warden")

static func claim(p: Dictionary) -> bool:
	var contract: Dictionary = p.expedition
	if contract.state != "ready": return false
	var prize: String = contract.prize
	if not prize.is_empty():
		if prize in p.owned: p.gold += Economy.sell_price(prize)
		else:
			var slot := Bag.first_free(p.bag)
			if slot.is_empty(): return false
			p.bag[slot] = prize
			p.owned.append(prize)
	p.gold += gold(contract)
	Journey.gain_xp(p,xp(contract))
	contract.clears += 1
	contract.state = "idle"
	contract.slain = []
	contract.prize = ""
	contract.run = ""
	return true
