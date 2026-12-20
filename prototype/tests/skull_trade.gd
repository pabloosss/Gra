extends SceneTree

const Trade := preload("res://skull_trade.gd")
const E := preload("res://economy.gd")
const L := E.L
class Game extends Node:
	var panel := {"wearer":{}}

var game := Game.new()
var failures := PackedStringArray()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func ask(question: String, includes: Array, previous := "") -> String:
	var result := Trade.answer(game,question,previous)
	for fragment in includes:
		check(fragment in result,"%s → expected '%s' in '%s'" % [question,fragment,result])
	return result

func _initialize():
	L.apply("pl")
	check(Trade.answer(game,"Co kupić?").is_empty(),"No HUD snapshot")
	var p := {"p":E.SHOP,"name":"SECRET_NAME","character_id":"SECRET_ID","gold":9,"hp":5,"max_hp":8,
		"class_id":"knight","owned":["pants","mage_gloves~edge","buckler","iron_sample"],
		"vault":["pants"],"bag":{"bag0":"potion","bag1":"mage_gloves~edge","bag2":"iron_sample"},
		"potions":2,"melee_weapon":"","offhand":"buckler","legs":"","charm":"","ring":"",
		"head":"","gloves":"","armor":"","oath":"spring","strength":2,"spell_power":2,"expedition":{"clears":0}}
	game.panel.wearer = p
	var before := p.duplicate(true)
	for text in ["kim jesteś?","co słychać u Ruty?","opowiedz fabułę zadania kupca","pomoc z zadaniem","gdzie jestem?","jak cię schować?","schowaj czaszkę","kim jest kupiec?","jesteś moim towarzyszem?","o czym jest rozdział?","gdzie są bagna?","How do I ring the bell?"]:
		check(Trade.answer(game,text).is_empty(),"Unexpected trade answer for " + text)
		check(Trade.facts(game,text).is_empty(),"Unrelated facts for " + text)
	for text in ["Gdzie mam stać?","Ile kosztuje kula ognia?", "Ile kosztuje trening siły?", "Mam kumpla Łukasza","Trzeba stać przy bramie?","To mój kolega Łukasz", "Znasz Łukasza?",
			"Pogadamy o tym, co nas czeka?", "Opowiedz o strażniku z tarczą", "Boję się łuczników",
			"Zgubiłem się przy łuku mostu","Zaśpiewasz mi coś?", "Lubię strzelać z łuku", "Walka z mieczem w dłoni",
			"Dobromir ma coś do ukrycia?", "Czemu zamknął sklep?", "Can you bow to me?", "What’s the cost of freedom?"]:
		check(Trade.answer(game,text).is_empty(),"Trade hijacked " + text)
	ask("czy stać mnie na smocze buty?",["Nie rozpoznaję"],"Ile kosztuje hełm?")
	ask("Za ile sprzedam banana?",["Nie rozpoznaję"])
	ask("Czy Dobromir sprzedaje banany?",["Nie rozpoznaję"])
	ask("Ile kosztuje smoczy hełm?",["Nie rozpoznaję"])
	ask("co kupie za 4g",["Mikstura zdrowia","3 złota"])
	ask("Czy coś kupię za 2 złota?",["W tym budżecie nic"])
	ask("co mogę kupić za 2?",["W tym budżecie nic"])
	ask("Czy warto kupić banana?",["Nie rozpoznaję"])
	ask("Ile kosztuje w sklepie banan?",["Nie rozpoznaję"])
	ask("Za ile kupię trzy mikstury?",["9 złota","Zostanie ci 0"])
	ask("Czy stać mnie na 2 zwoje?",["10 złota","Brakuje ci 1"])
	ask("Po ile są potki?",["3 złota"])
	ask("ile koszuje helm?",["Żelazny hełm","10 złota"])
	ask("Ile kosztyje miecz runicnzy?",["Runiczny miecz","34 złota"])
	ask("Czy wystarczy mi na łuk?",["Łuk myśliwski","18 złota","Brakuje ci 9 złota"])
	ask("Czy Dobromir ma hełm?",["Żelazny hełm","10 złota"])
	ask("Ile mi brakuje?",["Brakuje ci 1 złota"],"ile kosztuje hełm")
	ask("czy mam już spodnie?",["Skórzane spodnie","W schowku"])
	ask("Mam już hełm?",["Żelazny hełm","nie masz"])
	ask("Co lepsze, łuk myśliwski czy wojenny?",["Łuk myśliwski","Łuk wojenny bije mocniej, ale wolniej","18","24"])
	ask("Co lepsze, łuk czy miecz?",["Łuk","Zręczność","Siła"])
	ask("co maja w sklpie?",["Dobromir","Łuki","Mikstury","Zbroje","mistrzowskie"])
	ask("Ile kosztuje hełm?",["Żelazny hełm","10 złota","Obrona +1","Brakuje ci 1 złota"])
	ask("A stać mnie?",["Żelazny hełm","Brakuje ci 1 złota"],"ile kosztuje hełm?")
	ask("Czy stać mnie?",["9 złota"])
	ask("Co mam w plecaku?",["3/16","Mikstura zdrowia ×2","Rękawice maga · Ostrze","Ruda z wyrobiska"])
	ask("Jakie przedmioty mam w schowku?",["1/16","Skórzane spodnie"])
	ask("Co mam na sobie?",["Miecz traktu","Puklerz nowicjusza"])
	ask("Ile za spodnie?",["W schowku","7 złota"])
	ask("Ile dostanę za rękawice, jak je sprzedam?",["Rękawice maga · Ostrze","%d złota" % E.sell_price("mage_gloves~edge")])
	ask("Za ile sprzedam rudę?",["4 złota"])
	ask("Co daje mikstura?",["Przywraca 5","3 złota"])
	ask("Ile mam złota?",["9 złota"])
	ask("Ile mam w kieszeni?",["9 złota"])
	ask("Jak założyć hełm?",["[I]","Załóż"])
	ask("Porównaj hełm",["Obrona","→"])
	ask("Jaką broń mają w sklepie?",["Broń biała","Łuki","Broń magiczna"])
	ask("Ile kosztuje broń magiczna?",["Jesionowy kostur","Różdżka iskier","Kostur żaru"])
	ask("Ile kosztuje łuk wojenny?",["37 złota","Obrażenia","Zasięg","Koszt ataku","Zręczność"])
	ask("Ile kosztuje miecz runiczny?",["Runiczny miecz","34 złota"])
	ask("Ile kosztuje Węzeł Głębi?",["190 złota","Wymaga głębi 3"])
	ask("Ile kosztuje banan?",["Nie rozpoznaję"],"Ile kosztuje hełm?")
	ask("Jaką mam broń?",["Miecz traktu"])
	ask("Co kupić za 2 złota?",["W tym budżecie nic"])
	var context := Trade.facts(game,"co mam w plecaku?")
	check("Rękawice maga" in context and "SECRET" not in context,"Inventory context excludes identity")
	check(p == before,"Trade answers cannot mutate the character")
	p.offhand = "SECRET_CART"
	check("SECRET" not in Trade.facts(game,"Ile kosztuje dwuręczny miecz?"),"Unknown equipment IDs do not reach the prompt")
	p.offhand = "buckler"
	p.gold = 200
	ask("czy za 8 złota kupię hełm?",["10 złota","Brakuje","2 złota"])
	ask("co kupię za 3g",["Mikstura zdrowia"])
	ask("stać mnie na łuk do 20 złota?",["Łuk myśliwski","18 złota"])
	ask("jaki miecz kupić za 12 złota?",["14 złota","2 złota"])
	ask("Stać mnie?",["Stać cię","190 złota"],"Ile kosztuje hełm?")
	p.expedition.clears = 4
	ask("Czy stać mnie na Węzeł Głębi?",["Stać cię","10 złota"])
	p.class_id = "mage"
	ask("Co kupić?",["magicznych"])
	ask("Co kupić za 10 złota?",["Żelazny hełm"])
	p.class_id = "ranger"
	ask("Co kupić?",["fizycznych"])
	p.gold = 0
	ask("Co warto kupić?",["0 złota","Brakuje ci 3"])
	p.gold = 50
	for i in range(3,E.Bag.SIZE): p.bag[E.Bag.bag_key(i)] = "iron_sample"
	before = p.duplicate(true)
	ask("Czy stać mnie na hełm?",["Kup i załóż"])
	ask("czy stać mnie na łuk myśliwski?",["Zwolnij miejsce"])
	ask("Czy stać mnie na miksturę?",["Stać cię"])
	check(p == before,"Checking full bags must be a preview only")
	p.hp = 0
	ask("ile za hełm",["Postać poległa"])
	p.hp = 5
	p.bag.clear()
	p.potions = 0
	L.Bindings.active.interact = KEY_R
	ask("gdzie sklep?",["[R]","Pokaż towary"])
	for lang in ["pl","en"]:
		L.apply(lang)
		for id in E.STORE_ITEMS + E.Gear.MASTERWORKS.keys():
			var title := E.Gear.title(id)
			var question := ("How much is " if L.english() else "Ile kosztuje ") + title + "?"
			ask(question,[title,"%d %s" % [E.PRICES[id],"gold" if L.english() else "złota"]])
	ask("What does Dobromir sell?",["Dobromir","Potions","Bows"])
	ask("Can I afford a unicorn?",["I can't place"])
	ask("What can I buy for 2 gold?",["Nothing on that budget"])
	ask("Can I afford a helm?",["Iron Helm","10 gold","Defense +1"])
	ask("What is in my stash?",["Leather Trousers","1/16"])
	ask("how many potions do I have?",["In bag","0"])
	game.free()
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Kostek zna katalog Dobromira, ceny, ekwipunek, schowek i warunki zakupu")
	quit(0 if failures.is_empty() else 1)
