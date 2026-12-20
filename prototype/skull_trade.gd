extends RefCounted

## Quotes come from Dobromir's catalogue and the local HUD. No trade commands.
const E := preload("res://economy.gd")
const Gear := E.Gear
const Bag := E.Bag
const L := E.L
const Words := preload("res://skull_words.gd")
const Classes := preload("res://hero_classes.gd")
const English := preload("res://en_items.gd").TEXT

# Prefixes for inflections, common typos and families with more than one name.
# The values select titles, not prices, stock or character data.
const FAMILIES := {
	"zwoj scroll":"zwoj", "helm helem chelm":"helm", "mikstur mikstr potk potion":"mikstur",
	"miecz sword greatsword":"miecz", "topor axe":"topor", "mlot hammer":"mlot",
	"luk bow":"luk", "tarcz shield":"tarcz puklerz pawez",
	"puklerz buckler":"puklerz", "pawez pavise":"pawez", "rapier":"rapier",
	"sztylet dagger":"sztylet", "kordzik dirk":"kordzik", "kastet knuckle":"kastet",
	"szpon claw":"szpon", "buzdygan mace":"buzdygan", "bulaw":"bulaw",
	"wloczn spear":"wloczn", "halabard halberd":"halabard",
	"kostur staff":"kostur", "rozdzk wand":"rozdzk", "rekawic glove":"rekawic",
	"zbroj armor armour":"zbroj napiers", "napiers breastplate":"napiers",
	"nogawic leggings":"nogawic", "spodn pants trousers":"spodn",
	"mask":"mask", "amulet":"amulet", "piersc ring":"piersc sygnet",
	"sygnet signet":"sygnet", "wezel wezla knot":"wezel"
}
const SHOP := "sklep sklp skleip sklpe skelp kram stragan asortyment towary towaru towarow towarem ofer shop store stock goods wares"
const PRICE := "kosztuj koszuj kosztow cena cene ceny cenie cennik drogo price cost"
const SELL := "sprzed odkup skupuj sell resale"
const ADVICE := "polec doradz radz oplac warto recommend suggest afford"
const BAG := "plecak pleck backpack"
const VAULT := "schowek schowk skrytc skrytk depozyt vault stash"
const EQUIPMENT := "ekwip ekwp eq zalozon nosze ubrany wyposaz wearing gear inventory"

static func _t(pl: String, en: String) -> String:
	return en if L.english() else pl

static func _hero(game: Node) -> Dictionary:
	if not is_instance_valid(game) or game.get("panel") == null: return {}
	# Tooltips can mention gear displaced by a purchase. Suppress stale or
	# unrecognised slot IDs, which Gear.title would otherwise echo verbatim.
	var p: Dictionary = game.panel.wearer.duplicate()
	for slot in Bag.NAMES:
		var id: String = p.get(slot,"")
		if id != "" and Gear.slot(id) != slot: p[slot] = ""
	return p

static func _text(raw: String) -> String:
	return " " + Words.normalize(raw) + " "

static func _has(s: String, prefixes: String) -> bool:
	for root in prefixes.split(" ",false):
		if " " + root in s: return true
	return false

static func _bag(q: String) -> bool:
	return _has(q,BAG) or " bag " in q

static func _title(id: String) -> String:
	return Gear.BASE_NAMES[id] if Gear.BASE_NAMES.has(id) else E.WeaponData.stats(id).name

static func _items(q: String) -> Array:
	var families := []
	for roots in FAMILIES:
		if _has(q,roots): families.append(FAMILIES[roots])
	var candidates := []
	var exact := []
	var masterworks := _has(q,"mistrzowsk masterwork")
	for id in E.STORE_ITEMS + Gear.MASTERWORKS.keys() + ["iron_sample","bellheart",""]:
		var title := _title(id)
		var pl := _text(title)
		if pl in q or _text(English.get(title,title)) in q:
			exact.append(id)
			continue
		if id == "" or id == "bellheart": continue
		if id == "iron_sample":
			if _has(q,"ruda rude rudy rudzie") or " ore " in q: candidates.append(id)
			continue
		if masterworks:
			if not Gear.MASTERWORKS.has(id): continue
			if families.is_empty(): candidates.append(id)
		for family in families:
			if _has(pl,family):
				candidates.append(id)
				break
	if not exact.is_empty(): return exact
	if candidates.size() < 2: return candidates
	# "miecz runiczny", "łuku wojennego" and similar reordered/declined names.
	var specific := []
	for id in candidates:
		var title := _title(id)
		var hits := 0
		for word in _text(title).split(" ",false):
			if word.length() >= 3 and _has(q,word.left(5)): hits += 1
		if hits >= 2: specific.append(id)
	return candidates if specific.is_empty() else specific

static func _money(n: int) -> String:
	return _t("%d złota","%d gold") % n

static func _wallet(p: Dictionary) -> String:
	return _t("Masz %s.","You have %s.") % _money(p.gold) if p.has("gold") else ""

static func _location(p: Dictionary, item: String) -> String:
	if item in p.get("bag",{}).values(): return L.t("W plecaku")
	if item in p.get("vault",[]): return L.t("W schowku")
	if p.get(Gear.slot(item),null) == item: return L.t("Na postaci")
	return L.t("W posiadaniu") if item in p.get("owned",[]) else ""

static func _status(p: Dictionary, id: String) -> String:
	if not p.has_all(["gold","hp","bag","potions","owned"]):
		if p.has("gold") and p.gold < E.PRICES[id]: return "Brak złota"
		return ""
	return E.item_status(p,id,false)

static func _availability(p: Dictionary, id: String) -> String:
	var state := _status(p,id)
	match state:
		"W posiadaniu": return _location(p,id) + "."
		"Brak złota": return _t("Brakuje ci %s.","You're short by %s.") % _money(E.PRICES[id] - p.gold)
		"Pełny plecak":
			if not Gear.slot(id).is_empty() and Bag.equip_new(p,id,true):
				return _t("Pełny plecak. U kupca wybierz „Kup i załóż”.","Bag full. Choose Buy & equip at the stall.")
			return _t("Zwolnij miejsce w plecaku.","Free a bag slot first.")
		"":
			if not p.has("gold"): return ""
			return _t("Stać cię. Zostanie %s.","You can afford it. You'll have %s left.") % _money(p.gold - E.PRICES[id])
	return L.t(state) + "."

static func _stats(p: Dictionary, id: String) -> String:
	var details := PackedStringArray()
	for line in E.item_lines(id,p):
		if line.kind in ["stat","bonus","scaling","note"] or (line.kind == "type" and E.WeaponData.STATS.has(id)):
			details.append(line.text.trim_suffix("."))
	return " · ".join(details).replace("  ·  "," · ") + "." if not details.is_empty() else ""

static func _compare(p: Dictionary, id: String) -> String:
	var changes := PackedStringArray()
	for line in E.item_lines(id,p):
		if line.kind in ["gain","loss"]: changes.append(line.text)
	if changes.is_empty(): return _quote(p,id)
	return _t("%s po założeniu — %s.","%s when equipped — %s.") % [Gear.title(id),", ".join(changes)]

static func _quote(p: Dictionary, id: String) -> String:
	if not E.PRICES.has(id):
		return _t("%s nie jest na sprzedaż. ","%s isn't for sale. ") % Gear.title(id) + _stats(p,id)
	var quote := "%s — %s. " % [Gear.title(id),_money(E.PRICES[id])]
	return (quote + _availability(p,id) + " " + _stats(p,id)).strip_edges()

static func _sell(p: Dictionary, items: Array) -> String:
	var values := PackedStringArray()
	for item in p.get("bag",{}).values():
		var id := Gear.base(item)
		if not items.is_empty() and id not in items: continue
		if E.sell_price(item) > 0:
			values.append("%s — %s" % [Gear.title(item),_money(E.sell_price(item))])
	if not values.is_empty():
		return _t("Dobromir płaci za sztukę. ","Dobromir pays per item. ") + ", ".join(values) + "."
	for item in p.get("owned",[]):
		if Gear.base(item) in items and E.sell_price(item) > 0:
			values.append("%s — %s" % [Gear.title(item),_money(E.sell_price(item))])
	if not values.is_empty():
		return _t("Najpierw włóż sprzęt do plecaka. ","Move it into your bag first. ") + ", ".join(values) + "."
	if items.size() == 1:
		var id: String = items.front()
		if E.sell_price(id) == 0: return _t("Dobromir tego nie odkupi.","Dobromir won't buy that.")
		return _t("%s — skup po %s. Najpierw włóż przedmiot do plecaka.","%s sells for %s. Put it in your bag first.") % [Gear.title(id),_money(E.sell_price(id))]
	return _t("Dobromir skupuje rzeczy z plecaka. Teraz nie widzę tam nic na sprzedaż.","Dobromir buys items from your bag. I see nothing to sell there.")

static func _list(p: Dictionary, items: Array) -> String:
	var names := PackedStringArray()
	for item in items:
		var id := Gear.base(item)
		if not Gear.BASE_NAMES.has(id) and not E.WeaponData.STATS.has(id): continue
		var title := Gear.title(item)
		if item in Bag.STACKS: title += " ×%d" % Bag.quantity(p,item)
		names.append(title)
	return ", ".join(names) if not names.is_empty() else _t("pusto","empty")

static func _inventory(p: Dictionary, q: String) -> String:
	if _has(q,VAULT):
		if not p.has("vault"): return ""
		if " jak " in q or _has(q,"gdzie where otworz open") or " how do " in q:
			return L.Bindings.format(_t("Zamknij rozmowę [Esc] i schowaj mnie [5]. Otwórz schowek osobisty w osadzie [E]. Przyjmuje sprzęt z plecaka, mikstury zostają przy tobie.","Close chat [Esc] and put me away [5]. Open your village stash [E]. It takes gear from your bag. Potions stay with you."))
		return _t("Schowek %d/%d — %s. Mikstury zostają w plecaku.","Stash %d/%d — %s. Potions stay in the bag.") % [p.vault.size(),Bag.SIZE,_list(p,p.vault)]
	if _bag(q):
		if not p.has("bag"): return ""
		if _has(q,"otworz open klawisz hotkey"): return _t("Zamknij rozmowę [Esc]. Plecak otworzysz [I].","Close chat [Esc]. Open the bag with [I].")
		return _t("Plecak %d/%d — %s.","Bag %d/%d — %s.") % [p.bag.size(),Bag.SIZE,_list(p,p.bag.values())]
	var equipment := []
	for slot in Bag.NAMES:
		if p.has(slot) and (slot == "melee_weapon" or p[slot] != ""): equipment.append(p[slot])
	return _t("Na postaci — %s. Plecak otworzysz [I].","Equipped — %s. [I] opens your bag.") % _list(p,equipment)

static func _overview(p: Dictionary, items: Array, weapons_only := false) -> String:
	var lines := PackedStringArray()
	if items.is_empty():
		var cheapest := {}
		for id in E.STORE_ITEMS:
			if weapons_only and Gear.slot(id) != "melee_weapon": continue
			var category := L.t(E.category(id))
			if not cheapest.has(category) or E.PRICES[id] < cheapest[category]: cheapest[category] = E.PRICES[id]
		for category in cheapest:
			lines.append(_t("%s od %d","%s from %d") % [category,cheapest[category]])
		var tip := _t(" Są też wyroby mistrzowskie."," He also sells masterworks.") if not weapons_only else ""
		return _t("U Dobromira za złoto — %s.%s O co pytasz?","Dobromir's prices in gold — %s.%s Which item?") % [", ".join(lines),tip]
	for id in items:
		if not E.PRICES.has(id): continue
		var line := "%s — %s" % [Gear.title(id),_money(E.PRICES[id])]
		if Gear.MASTERWORKS.has(id):
			line += _t(" (głębia %d)"," (depth %d)") % Gear.MASTERWORKS[id].depth
		lines.append(line)
	return _t("U Dobromira — ","At Dobromir's stall — ") + ", ".join(lines) + ". " + _wallet(p)

# Personal taste narrows the catalogue. It never overrides availability.
static func favorite(game: Node, category: String) -> String:
	var p := _hero(game)
	if not p.has_all(["gold","hp","bag","potions","owned"]) or p.hp <= 0 or p.potions == 0: return ""
	var owned: Array = p.owned.map(Gear.base)
	var pick := ""
	for id in _items(_text(category)):
		if id not in E.STORE_ITEMS or id in owned or _status(p,id) != "": continue
		if pick == "" or E.PRICES[id] < E.PRICES[pick]: pick = id
	if pick.is_empty(): return ""
	var price: int = E.PRICES[pick]
	return _t("Znam już twój gust. U Dobromira jest %s za %s. Zostanie ci %s.",
		"I know your taste. Dobromir has a %s for %s. You’ll have %s left.") % [
		Gear.title(pick).to_lower(),_money(price),_money(p.gold-price)]

static func shop_advice(game: Node) -> String:
	return _advice(_hero(game))

static func _advice(p: Dictionary, budget := -1) -> String:
	if p.is_empty(): return ""
	if not p.has_all(["gold","hp","bag","potions","owned"]): return (_wallet(p) + " " + _overview(p,[])).strip_edges()
	if p.hp <= 0: return _t("Najpierw wróć do żywych. Dobromir z nami, umarłymi, nie handluje.","Come back to life first. Dobromir won't trade with us dead folk.")
	var magic := Classes.stat(p) == "spell_power"
	var options := ["mage_gloves","magic","seer_mask","ember_ring"] if magic else ["leather_gloves","power","iron_ring"]
	options.append_array(["helm","leather_armor","pants"])
	if p.potions == 0: options.push_front("potion")
	else: options.append("potion")
	var owned: Array = p.owned.map(Gear.base)
	for id in options:
		if id not in E.STORE_ITEMS or (budget >= 0 and E.PRICES[id] > budget): continue
		var slot := Gear.slot(id)
		if slot != "" and (p.get(slot,"") != "" or id in owned): continue
		var state := _status(p,id)
		if state != "" and not (state == "Pełny plecak" and slot != "" and Bag.equip_new(p,id,true)): continue
		var reason := _t("Na warcie postawiłbym na to. ","Here's what I'd take on watch. ")
		if slot in ["gloves","charm","ring"]:
			reason = _t("Pod twoją specjalność (%s) wybrałbym to. ","For your specialty (%s) I'd choose this. ") % Classes.specialty(p)
		if id == "potion":
			reason = _t("Zapas mikstur — %d. Ja już się nie wyleczę, ty możesz. ","Potions left — %d. Too late for me, but you can still heal. ") % p.potions
		return _wallet(p) + " " + reason + _quote(p,id)
	if budget >= 0 and budget < E.PRICES.potion:
		return _t("W tym budżecie nic. Nawet mikstura kosztuje %s.","Nothing on that budget. Even a potion costs %s.") % _money(E.PRICES.potion)
	if Bag.first_free(p.bag).is_empty(): return _wallet(p) + _t(" Pełny plecak. Odłóż sprzęt do schowka."," Bag full. Stash some gear.")
	return _wallet(p) + " " + _quote(p,"potion")

static func _open_shop() -> String:
	return L.Bindings.format(_t("Zamknij rozmowę [Esc] i schowaj mnie [5]. Przy stojaku z bronią w osadzie zagadaj do Dobromira [E] i wybierz „Pokaż towary”.","Close chat [Esc] and put me away [5]. Talk to Dobromir [E] by the village weapon rack and choose Browse goods."))

# Only implicit follow-ups inherit the last item. A new, unknown noun must
# never be quoted at the price of an earlier purchase.
static func _follow_up(q: String) -> bool:
	var words := q.strip_edges().trim_prefix("a ").trim_prefix("and ").trim_prefix("czy ")
	return words in ["ile kosztuje","ile to kosztuje","za ile","jaka cena","cena","co daje","co to daje",
		"stac mnie","mnie stac","stac mnie na to","mnie na to stac","za ile sprzedam","za ile to sprzedam",
		"how much","how much is it","what does it cost","how much does it cost","what does it do","can i afford it"]

static func answer(game: Node, question: String, previous_question := "") -> String:
	var p := _hero(game)
	if p.is_empty(): return ""
	var q := _text(question)
	var merchant := _has(q,"dobromir kupiec kupca kupcu merchant handlarz")
	var offer := _has(q,"sprzedaje sprzedaja sells") or " co sprzedaj" in q or " what do they sell " in q or (merchant and " sell " in q and " what " in q)
	var shop := _has(q,SHOP) or " towar " in q or offer or (merchant and (" ma " in q or _has(q,"maja got has have")))
	var price := _has(q,PRICE)
	var sell := _has(q,SELL) and not offer
	var buy := _has(q,"kupic kupow kupuj buy purchas") or " kupie " in q
	var afford := " stac " in q or " wystarczy mi " in q or _has(q,"afford")
	var advice := afford or _has(q,ADVICE) or " co kup" in q or " should i buy" in q
	if not (price or buy or sell) and (_has(q,"fabul zadan misj quest story") or " ring the bell " in q): return ""
	var items := _items(q)
	if items.is_empty() and not previous_question.is_empty() and _follow_up(q):
		items = _items(_text(previous_question))
	if sell: return _sell(p,items)
	if " jak zaloz" in q or " jak zdjac " in q or " how to equip " in q or " how do i equip " in q:
		return _t("Otwórz plecak [I], zaznacz sprzęt i wybierz „Załóż” lub „Zdejmij”. Tarcza wymaga broni jednoręcznej.","Open your bag [I], select your gear and choose Equip or Unequip. Shields require one-handed weapons.")
	var wearing := " na sobie " in q or " moja bron " in q or " my weapon " in q or (" bron " in q and " mam " in q) or (" i have " in q and _has(q,"weapon"))
	if wearing or _bag(q) or _has(q,VAULT + " " + EQUIPMENT):
		if not (price or shop or advice or buy): return _inventory(p,q)
	if (shop or buy) and _has(q,"gdzie where otworz otworzyc open"):
		return _open_shop() + (" " + _quote(p,items.front()) if items.size() == 1 else "")
	if not items.is_empty():
		if items.size() == 1:
			var id: String = items.front()
			if _has(q,"porown lepsz zmieni compare better") and not Gear.slot(id).is_empty(): return _compare(p,id)
			if id in Bag.STACKS and _has(q,"mam have many left") and not price:
				return L.t("W plecaku  %d") % Bag.quantity(p,id) + ". " + _stats(p,id)
			return _quote(p,id)
		return _overview(p,items)
	if advice and (shop or buy or afford):
		for prefix in [" za "," do "," for "," under "]:
			if prefix not in q: continue
			var amount := q.get_slice(prefix,1).get_slice(" ",0)
			if amount.is_valid_int(): return _advice(p,maxi(0,amount.to_int() - int(prefix == " under ")))
		return shop_advice(game)
	if _has(q,"zlot gold monet sakiew kieszen pienied pieniad money wallet pocket") and _has(q,"ile mam have much sakiew kieszen wallet"): return _wallet(p)
	if (shop or price or buy or " jaka bron " in q or " what weapons " in q) and _has(q,"bron weapon"):
		if _has(q,"magicz magic"):
			return _overview(p,E.STORE_ITEMS.filter(func(id): return E.category(id) == E.CATEGORIES.magic))
		return _overview(p,[],true)
	if shop or (buy and _has(q,"co what")): return _overview(p,[])
	if price or buy:
		return _t("Nie rozpoznaję towaru. O który przedmiot z kramu Dobromira pytasz?","I can't place that. Which item at Dobromir's stall do you mean?")
	return ""

static func facts(game: Node, question: String) -> String:
	var p := _hero(game)
	if p.is_empty(): return ""
	var q := _text(question)
	var result := answer(game,question)
	if result.is_empty(): return ""
	# Keep the model context factual even for advice. Do not copy the question,
	# character dictionary, private fields or other characters into the prompt.
	if _has(q,ADVICE) or " stac " in q or " co kup" in q or " should i buy" in q:
		var items := _items(q)
		if items.size() == 1: return _wallet(p) + " " + _quote(p,items.front())
		result = _wallet(p) + " " + _overview(p,items)
	if result.length() <= 420: return result
	var cutoff := result.rfind(", ",410)
	return result.left(cutoff if cutoff > 0 else 410) + "…"
