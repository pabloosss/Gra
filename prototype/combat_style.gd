extends RefCounted

const L := preload("res://language.gd")
# Times are server ticks (20 Hz). Only the owning client sees the counters.
const COUNTER := 36
const POWER_COST := 2
const SPARK_COST := 3
const CHARGE := {"barbarian":12,"knight":10,"mage":12,"ranger":11,"rogue":8,"necromancer":11}
const COLORS := {"barbarian":Color("#ff8653"),"knight":Color("#ffd778"),"mage":Color("#75dfff"),
	"ranger":Color("#9cec88"),"rogue":Color("#c794ff"),"necromancer":Color("#69edbd")}
const MOVES := {
	"barbarian":[["Rozłupanie","Cleave"],["Garda","Guard"],
		["Szybkie trafienia dają do 2 ładunków furii. Rozłupanie zużywa je, wzmacnia cios i rani do dwóch wrogów obok celu.",
		"Quick hits build up to 2 Fury. Cleave spends Fury for extra damage and hits up to two enemies near the target."],
		["Blokuj od przodu. Idealna garda daje pełną furię i wzmacnia kolejny atak.",
		"Block from the front. A perfect guard fills Fury and empowers your next attack."]],
	"knight":[["Przełamanie","Bash"],["Parada","Parry"],
		["Przerwij zamach zwykłego wroga i wytrąć go z równowagi. Założona tarcza zwiększa obrażenia i wydłuża zachwianie.",
		"Interrupt and stagger a regular enemy. Equipping a shield increases damage and stagger duration."],
		["Z tarczą utrzymasz pełny blok od przodu kosztem kondycji. Paruj tuż przed trafieniem, by wyprowadzić podwójną kontrę.",
		"With a shield, hold to fully block frontal hits at a stamina cost. Parry just before impact for a double-damage counter."]],
	"mage":[["Wyładowanie","Overload"],["Aegida","Ward"],
		["Dwa szybkie trafienia ładują wybuch. Wydaj ładunki, by razić grupę. Trafienia magią odnawiają manę nawet po jej wyczerpaniu.",
		"Two quick hits charge a blast. Spend charges to hit a group. Magic hits restore mana even when you run dry."],
		["Osłoń się od przodu. Idealny blok odnawia 2 pkt many, wypełnia ładunki i wzmacnia następny atak.",
		"Raise a frontal ward. A perfect block restores 2 mana, fills your charges and empowers your next attack."]],
	"ranger":[["Przeszycie","Pierce"],["Odskok","Backstep"],
		["Ustaw wrogów w jednej linii. Mocny strzał z łuku przebija pierwszy cel i rani też przeciwnika za nim.",
		"Line up your enemies. A charged bow shot pierces the first target and damages a second enemy behind it."],
		["Odskocz w kierunku ruchu lub w tył. Unik w chwili trafienia wzmacnia następny atak i zwraca kondycję.",
		"Evade in your movement direction or jump back. A well-timed dodge empowers your next attack and restores stamina."]],
	"rogue":[["Zasadzka","Ambush"],["Przeskok","Sidestep"],
		["Uderz od tyłu lub po udanym uniku, aby zadać dodatkowe obrażenia. Zabójstwo Zasadzką odnawia Przeskok.",
		"Strike from behind or after a well-timed dodge for extra damage. A kill with Ambush resets Sidestep."],
		["Wykonaj krótki unik w kierunku ruchu lub w bok. Omiń cios tuż przed trafieniem, by odsłonić wroga na kontrę.",
		"Dodge in your movement direction or slip sideways. Evade just before impact to open up a counterattack."]],
	"necromancer":[["Żniwa","Harvest"],["Całun","Shroud"],
		["Wskaż cel szkieletom i przyspiesz ich kolejny cios. Żniwa leczą cię o 1 pkt co 5 s. Trafienia magią odnawiają manę.",
		"Direct your skeletons to a target and hasten their next blow. Harvest heals 1 HP every 5 s. Magic hits restore mana."],
		["Osłoń się od przodu. Idealny blok leczy szkielety o 1 pkt, odnawia 2 pkt many i wzmacnia następny atak.",
		"Raise a frontal shroud. A perfect block heals your skeletons for 1 HP, restores 2 mana and empowers your next attack."]]
}
const NOTES := {
	"parry":["Idealna parada","Perfect parry"],"evade":["Idealny unik","Perfect dodge"],
	"block":["Blok","Blocked"],"stagger":["Zachwianie","Staggered"],"counter":["Kontra","Counter"],
	"stamina":["Brak kondycji","Out of stamina"],"mana":["Brak many","Out of mana"],
	"siphon":["Iskra · +2 many","Spark · +2 mana"],"flank":["Cios w plecy","Backstab"],
	"break":["Garda złamana","Guard broken"],"pierce":["Dwa cele","Double hit"],
	"heal":["Żniwa · +1 życia","Harvest · +1 HP"]
}

static func charge_ticks(id: String) -> int:
	return CHARGE.get(id,10)

static func accent(id: String) -> Color:
	return COLORS.get(id,COLORS.knight)

static func power_name(id: String) -> String:
	return MOVES.get(id,MOVES.knight)[0][int(L.english())]

static func defense_name(id: String) -> String:
	return MOVES.get(id,MOVES.knight)[1][int(L.english())]

static func power_tip(id: String) -> String:
	return MOVES.get(id,MOVES.knight)[2][int(L.english())]

static func defense_tip(id: String) -> String:
	return MOVES.get(id,MOVES.knight)[3][int(L.english())]

static func note(id: String, key: String) -> String:
	if key == "power": return power_name(id)
	return NOTES[key][int(L.english())] if NOTES.has(key) else ""

static func defense_cost(id: String) -> int:
	return 3 if id in ["rogue","ranger"] else 2
