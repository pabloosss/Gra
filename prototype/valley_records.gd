extends RefCounted
## Optional discoveries are read locally. Their last page comes from this
## character's existing campaign checkpoint. No extra save or RPC is needed.
const Yards := preload("res://valley_yards.gd")
const L := preload("res://language.gd")
const REACH := 2.45
const PEACE := 74

# Title, surviving record, checkpoint for a second reading, interpretation,
# and the new entry posted after the crown is broken. Both locales share ids.
const ENTRIES := {
	"gate":[
		["Księga warty","Watch ledger"],
		["Ręką Warty. „Na nocną zmianę wychodzimy parami. Gdybym przyszła sama, obudźcie drugą wartę. Nawet jeśli będę nalegała, żebyście dali mi spokój.”",
		 "In Warta’s hand. “We take the night watch in pairs. If I come alone, wake the second watch. Even if I tell you to leave me be.”"],
		44,
		["W zaschniętym atramencie przy podpisie tkwi włókno powroza. Przypominają ci się otarcia na obu nadgarstkach Warty.",
		 "A strand of rope is caught in the dried ink of the signature. You remember the rope burns on both of Warta’s wrists."],
		["„Pierwszy raz od tygodnia spałam do zmiany warty. Klucz wisi w strażnicy. Kto zgubi, ten szuka.”",
		 "“For the first time in a week I slept until the watch changed. The key hangs in the guardhouse. Lose it and you can go looking for it.”"]
	],
	"relay":[
		["Kartka spod podkowy","Beneath a horseshoe"],
		["„Dobromirze, zostaw dla niej trochę owsa. Wrócę z żytem przed nocą. Jeśli mnie wyprzedzi, to pewnie znów urwała postronki.”",
		 "“Dobromir, save her a handful of oats. I’ll be back with rye by nightfall. If she beats me home, she’s likely snapped the traces again.”"],
		4,
		["Kartkę podpisał tym samym krzyżykiem, który widnieje na kwicie. W żłobie leży nietknięta garść owsa.",
		 "He signed with the same cross as on the receipt. A handful of oats lies untouched in the manger."],
		["Pod kartką ktoś przybił nową podkowę. Dobromir dopisał ołówkiem. „Wróciła sama. Owsa już jej nie zabraknie.”",
		 "A new shoe hangs under the note. Dobromir has pencilled in a line. “She came back alone. She’ll have all the oats she needs.”"]
	],
	"orchard":[
		["Zielnik Ruty","Ruta’s herb book"],
		["„Srebrnik zbieraj rano, kiedy białe płatki są jeszcze mokre. Zostaw korzeń. Jeśli jutro znów zabraknie kwiatów, przyjdzie ci kopać po ciemku.”",
		 "“Pick silverleaf in the morning while its white petals are still wet. Leave the root. If we run out again tomorrow, you’ll be digging in the dark.”"],
		43,
		["Dwie kreski obok imienia Ruty. Tyle kubków trzeba było odłożyć dla niej samej, zanim nauczyła innych warzyć napar.",
		 "Two strokes beside Ruta’s name. Two cups set aside for the healer before she taught the others to brew it."],
		["Między kartkami schnie pierwszy kwiat nowego zbioru. Na marginesie kilka osób ćwiczy pismo. Wszystkie zapisują ten sam przepis.",
		 "The first flower of the new harvest dries between the pages. Several hands practise writing the same recipe in the margin."]
	],
	"mill":[
		["Tabliczka nocnej zmiany","Night shift tally"],
		["„Po ostatnim obrocie zgaś knot. Zasuń klapę. Zanieś klucz do izby.” Na gwoździu nadal wiszą trzy płaszcze, a pod nimi stoją ciężkie buty.",
		 "“After the last turn, snuff the wick. Bolt the hatch. Take the key to the house.” Three coats still hang on a nail above a row of heavy boots."],
		14,
		["Sadza leży na wierzchu białego pyłu. Kiedy zajęły się belki, żarna skończyły już pracę.",
		 "Soot lies on top of the white dust. The stones had finished grinding by the time the beams caught fire."],
		["„Do odwołania mielimy tylko za dnia. Za każdy worek odpowiadają dwie osoby. Rodzinom nocnej zmiany ziarno wydawać bez opłaty.”",
		 "“Day shifts only until further notice. Two people to sign for every sack. The families of the night shift take their grain free.”"]
	],
	"mine":[
		["Tablica przy wyciągu","Hoist board"],
		["Ktoś wyciął w drewnie liczbę zjazdów. Po drugiej stronie deski jest o jedną kreskę mniej. Lina schodzi w ciemność.",
		 "Someone has cut a notch for each descent. The other side of the board is one stroke short. The rope runs down into the dark."],
		53,
		["Znak na ołowianej plombie pasuje do pieczęci odtworzonej w lazarecie. Ktoś zatrzymał wyciąg w połowie kursu.",
		 "The lead seal bears the mark you restored in the infirmary. Someone stopped the lift halfway through its run."],
		["Na desce pojawił się świeży napis. „Nie odcinajcie liny. Po trzecim uderzeniu młota ktoś z dołu odpowiedział.”",
		 "A fresh message has appeared. “Don’t cut the rope. After the third hammer blow, someone below knocked back.”"]
	],
	"graves":[
		["Rachunek grabarza","Gravedigger’s bill"],
		["„Desek na cztery trumny. Gwoździ na trzy. Czwartą związałem sznurem.” Do rachunku przyszyto kawałek sznura. Na końcu wciąż jest węzeł.",
		 "“Boards for four coffins. Nails for three. I tied the fourth with cord.” A piece of the cord is sewn to the bill. The knot is still intact."],
		51,
		["Na odwrocie widzisz odrys tarczy takiej jak u wartownika. „Ten leżał tu jeszcze przed narodzinami mojego ojca.”",
		 "The reverse carries a rubbing of a shield like the sentry’s. “This man was buried here before my father was born.”"],
		["Na liście skreślono słowo „nieznany”. Pod nim ktoś starannie wpisał imiona zebrane wśród rodzin.",
		 "The word “unknown” has been crossed out. Below it someone has carefully copied the names supplied by the families."]
	],
	"crossing":[
		["Księga czuwania","Book of vigils"],
		["„Pierwsza świeca dla tego, kto odszedł. Druga dla tego, kto czuwa. Trzecia dla tego, kto zabłądził z noszami między wsią a cmentarzem.”",
		 "“One candle for the departed. One for the one who keeps watch. One for the bearer who has lost his way between the village and the graves.”"],
		52,
		["Przy nazwiskach widnieją numery łóżek. Jeden z nich powtarza się na kartce z szuflady w kostnicy.",
		 "Bed numbers stand beside the names. One matches a number on the page you found in the mortuary drawer."],
		["Wczoraj trzecią świecę zanieśli do wsi. Dziś ktoś przyniósł całą wiązkę. Pierwszą zapalili dla woźnicy.",
		 "Yesterday they took the third candle to the village. Today someone brought a whole bundle. They lit the first for the carter."]
	],
	"ward":[
		["Kartka przy bandażach","A note by the bandages"],
		["„Zostaw konika przy mniejszym łóżku. Mały nie pozwala obwiązać ręki, dopóki najpierw nie opatrzę mu drewnianej nogi.”",
		 "“Leave the horse by the smaller bed. The boy won’t let me wrap his arm until I’ve bandaged the wooden leg first.”"],
		53,
		["Rozpoznajesz numer łóżka z zapisków Kostka. Tuż obok ktoś narysował konika. Jedną nogę owinął grubą kreską.",
		 "You recognise the bed number from Kostek’s notes. Beside it someone has drawn a little horse with a thick line wrapped around one leg."],
		["Na dawnej kartce położono czystą chustę. Ktoś doszył do niej kieszeń w sam raz na drewnianego konika.",
		 "A clean cloth covers the old note. Someone has sewn on a pocket just big enough for a little wooden horse."]
	],
	"chapel":[
		["Modlitwa dzwonnika","Bell keeper’s prayer"],
		["„Zanim pociągniesz za linę, wypowiedz imię zmarłego. Pozwól rodzinie usłyszeć je raz jeszcze, póki dzwon milczy.”",
		 "“Before you pull the rope, speak the name of the dead. Let the family hear it once more while the bell is still.”"],
		70,
		["Ostatni wiersz wydrapano w metalu. „Jeśli dzwon odezwie się sam, odprowadź ludzi od wrót.”",
		 "The last line is scratched into the metal. “If the bell sounds of its own accord, lead the people away from the gate.”"],
		["Pod modlitwą zostało jedno zdanie, napisane dzisiaj równą ręką. „Pociągnąłem za linę i słyszałem tylko dzwon.”",
		 "A single line has been added in a steady hand today. “I pulled the rope and heard only the bell.”"]
	]
}

static func nearby(point: Vector2) -> String:
	for yard: Array in Yards.YARDS:
		if yard[3] == "": continue
		var door := Yards.doorstep(yard)
		var delta := point - door
		if delta.length_squared() > REACH * REACH: continue
		var center: Vector2 = yard[0]
		if delta.dot((door-center).normalized()) >= -0.5:
			return yard[3]
	return ""

static func pages(id: String, checkpoint: int) -> Array:
	var entry: Array = ENTRIES[id]
	var lang := int(L.english())
	var result := [[entry[0][lang],entry[1][lang]]]
	if checkpoint >= entry[2]:
		result.append(["A closer look" if lang == 1 else "Po oględzinach",entry[3][lang]])
	if checkpoint >= PEACE:
		result.append(["After the victory" if lang == 1 else "Po zwycięstwie",entry[4][lang]])
	return result
