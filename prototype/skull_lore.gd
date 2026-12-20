extends RefCounted

## Each table is a set of first-person lines indexed by the first server
## checkpoint that permits them. A question, a tracked quest or a nearby
## player can never advance the speaker's memory.
const EVENTS := {"confession":53, "crown":74}

static func knows(p: Dictionary, event: String) -> bool:
	return not p.get("practice_skull",false) and EVENTS.has(event) and p.get("trakt_step",0) >= EVENTS[event]

const RECAP := {
	30: ["Woźnica zginął, a na jego kwicie zostało dwanaście kresek. Pod żarnami był czarny pył, pod podłogą ja. Pokaż mi ten kwit.",
		"The carter died clutching a receipt with twelve marks. You found black dust under the millstones and me under the floor. Let me see that receipt."],
	31: ["Widziałem, jak umarli sypali tłuczony kryształ do mąki. Dwanaście worków pojechało pod dzwonnicę. Może jeszcze nie rozpalili pieca.",
		"I saw the dead mix crushed crystal into the flour. Twelve sacks went to the bell tower. Maybe nobody lit the oven."],
	32: ["Pieczęć na kwicie zgadza się z tą w księdze składu. Dobromir otworzył obie kłódki. Jeśli jest tam dwanaście worków, zdążyliśmy.",
		"The seal on the receipt matches the storehouse ledger. Dobromir opened both locks. If all twelve sacks are there, we made it in time."],
	33: ["Cztery pod ścianą, cztery po prawej, trzy pod oknem. Jedenaście worków z dwunastu. Jeszcze nie wiemy, gdzie się podział ostatni.",
		"Four against the wall, four on the right, three under the window. Eleven sacks out of twelve. We still don't know where the last one went."],
	34: ["Pusty worek pod ławą ma ten sam znak. W piecu został zwęglony bochenek. Teraz musimy ustalić, komu podano chleb.",
		"The empty sack under the bench bears the same mark. There was a charred loaf in the oven. We need to find out who ate the bread."],
	40: ["Dobromir zaczął czytać księgę porcji i urwał. Każdy dostał kromkę. Nie wiemy, u kogo choroba ustąpiła.",
		"Dobromir started reading the ration book and stopped. Everyone had a slice. We don't know who recovered."],
	41: ["Dobromir rozciął dłoń. Ani kropli krwi. Listki w jego księdze oznaczają ludzi, którzy dostali napar Ruty.",
		"Dobromir cut his hand. Not a drop of blood. The leaves drawn in his ledger mark the people who took Ruta's brew."],
	42: ["Masz już srebrnik z suszarni. W księdze Dobromira przy każdym, kto dostał napar, jest mały listek.",
		"You have the dried silverleaf. Dobromir marked everyone who took the brew with a little leaf in his ledger."],
	43: ["Ruta wypiła dwie porcje i wciąż boi się świtu. Gorączka wraca, kiedy srebrnik przestaje działać. Teraz inni też znają przepis.",
		"Ruta took two doses and still dreads the dawn. The fever returns when the herb wears off. At least the others know the recipe now."],
	44: ["Warta obudziła się z kluczem w zamku. Ktoś każe jej otwierać bramę. Oddała ci klucz i pokazała, jak opuścić kratę.",
		"Warta woke with the key in the lock. Someone orders her to open the gate. She gave you the key and showed you how to lower the portcullis."],
	45: ["Krata działa. Klucz masz ty, ale kilka osób może unieść rygle od środka. Warta dobrze o tym wie.",
		"The portcullis works. You have the key, but a few people could lift the bolts from inside. Warta knows that."],
	50: ["Przy ogniu zestawiliśmy księgę z zapiskami Ruty. Choroba wróciła u wszystkich ocalałych. Usłyszałem ten sam rozkaz co Warta, chwilę przed nią.",
		"At the fire we compared the ledger with Ruta's notes. Every survivor fell ill again. I heard Warta's order a moment before she did."],
	51: ["Na tarczy wartownika poznałem znak z klapy młyna. Przy kracie kostnicy szukaj szuflady z mosiężną dłonią.",
		"The sentry’s shield bore the mark from the mill hatch. By the mortuary grate, look for a drawer with a brass hand."],
	52: ["W notatce ze szuflady kazano zmarłemu unieść rękę. Żywy chłopiec też ją podniósł. Przyłóż pieczęć do odcisku przy mojej skroni.",
		"The note in the drawer says a dead man was told to raise his hand. A living boy raised his too. Match the seal to the imprint on my temple."],
	53: ["Byłem doradcą króla. Sam prowadziłem próby w lazarecie. Potem kazał mnie ściąć, a pod młynem zmusił do wydania rozkazu zatrucia mąki.",
		"I was the king's adviser. I chose to continue the experiments in the infirmary. He had me beheaded and later forced me to order the poisoning at the mill."],
	60: ["Warta już wie, co usłyszy o zmroku. Dopóki nie dasz jej znaku, mamy czas na przygotowania.",
		"Warta knows what she’ll hear at dusk. We have time to prepare until you give the word."],
	61: ["Podnieśli rygle. Król mówi ich głosami. Krata, przy lewym słupie!",
		"They lifted the bolts. The king speaks through them. The portcullis, by the left post!"],
	62: ["Krata trzyma, ale część umarłych już przeszła. Oszczędź mieszkańców!",
		"The portcullis held, but some of the dead got through. Spare the villagers!"],
	63: ["Słyszę głos króla. Im bliżej sztandaru, tym głośniej. Tam, przy drzewcu!",
		"I hear the king’s voice. The closer the banner gets, the louder he sounds. There, on the pole!"],
	64: ["Kiedy pękło drzewce, Warta chwyciła za korbę. Odłamek w sztandarze wzmacniał głos króla. Teraz mamy ten odłamek.",
		"When the pole snapped, Warta seized the crank. The shard in the banner amplified the king's voice. We have it now."],
	70: ["Brama się utrzymała. Warta pamięta każdą chwilę, kiedy jej ręce słuchały króla. Jego wojsko cofnęło się do Kaplicy Popiołu.",
		"The gate held. Warta remembers every moment her hands obeyed the king. His army fell back to the Chapel of Ash."],
	71: ["Rozpoznał mój głos. Kazał mi powtórzyć rozkaz i… milczałem. Zajdź straż od tyłu!",
		"He recognised my voice. He ordered me to repeat his command and… I stayed silent. Get behind the guards!"],
	72: ["Straż padła. Gdy król uniesie rękę i krzyknie „Powstać”, uderz w kryształ!",
		"The guard has fallen. When he raises his hand and calls “Rise”, strike the crystal!"],
	73: ["Martwy Król zginął. Korona stoczyła się po schodach. Rozbij ją, póki jeszcze słyszysz mój głos.",
		"The Dead King is slain. His crown rolled down the steps. Shatter it while you can still hear me."],
	74: ["Korona pękła i rozkazy ucichły. Słyszę wodę pod kaplicą. Chcę wrócić i usłyszeć, co Warta powie własnym głosem.",
		"The crown broke and the orders fell silent. I can hear the water under the chapel. Let's go back and hear Warta speak for herself."],
	75: ["Warta znów pilnuje spokojnej bramy. Ocalali dochodzą do siebie. Ci, których pochowali, mogą wreszcie spać.",
		"Warta keeps watch over a peaceful gate again. The survivors are recovering. Those they buried can finally rest."],
	76: ["Przy stole Dobromir skaleczył się w palec. Pierwszy raz widziałem, żeby ktoś tak długo patrzył na kroplę krwi. Chleb był już z czystego ziarna.",
		"At supper Dobromir nicked his finger. I've never seen anyone stare so long at a drop of blood. This bread came from clean grain."],
	80: ["Górnik przyniósł odłamek z moją pieczęcią. To ja kazałem zamurować dolny chodnik. Nie wiem, kto dostał się na drugą stronę.",
		"The miner brought a shard bearing my seal. I ordered the lower tunnel walled up. I don't know who got to the other side."]
}

const WELCOME := {
	30: ["O, mój ulubiony but. A teraz pokaż mi ten kwit.", "Ah, my favourite boot. Let me see that receipt."],
	31: ["Dwanaście kresek. Liczę od końca i dalej dwanaście.", "Twelve marks. I've counted backwards. Still twelve."],
	33: ["Sprawdźmy jeszcze raz. Cztery, cztery, trzy…", "Count again with me. Four, four, three…"],
	34: ["Wciąż czuję spaleniznę. Ty też?", "I can still smell the burning. Can you?"],
	40: ["Daj mu chwilę. Słyszałem, jak załamał mu się głos.", "Give him a moment. I heard his voice break."],
	41: ["Mów ciszej. Tu się wszystko niesie.", "Softly. Voices carry here."],
	44: ["Jeśli znowu to usłyszę, powiem ci od razu.", "If I hear it again, I'll tell you at once."],
	50: ["Czujesz, jak drga mi szczęka? Połóż palec tutaj.", "Feel my jaw tremble? Put your finger here."],
	52: ["Jeszcze raz. Przeczytaj mi ostatnie zdanie.", "Once more. Read me the last sentence."],
	53: ["Wciąż mnie niesiesz. Nie byłem tego pewien.", "You're still carrying me. I wasn't sure you would."],
	61: ["Słyszę go. Nie puszczaj mnie.", "I hear him. Don't let go."],
	64: ["Ciszej. Teraz słyszę własne myśli.", "Quieter now. I can hear myself think."],
	70: ["Gdy usłyszę rozkaz, dam ci znak.", "When I hear an order, I'll give you a sign."],
	73: ["Jeszcze korona. Proszę.", "The crown. Please."],
	74: ["Poczekaj… Słyszysz tę wodę?", "Wait… Can you hear the water?"],
	75: ["Jak miło, kiedy dzwon oznacza czyjś powrót.", "How good to hear a bell welcome someone home."],
	76: ["Wreszcie mam własne miejsce przy stole. I najgorszy widok na cebulę.", "A seat of my own at last. With a dreadful view of the onions."],
	80: ["Zabierz mnie w góry. Tym razem sam proszę.", "Take me to the mountains. This time I'm asking."]
}

# Only these short, cumulative facts go into the local model. Keep dialogue,
# unanswered questions and player-supplied names out of this channel.
const KNOWN := {
	30: ["Uwolniłeś mnie spod młyna. Trzy pieczęcie zmuszały mnie do mówienia. W mące jest czarny pył.",
		"You freed me under the mill. Three seals forced me to speak. Black dust in flour."],
	31: ["Umarli dodali kryształ do mąki. Dwanaście worków do osady.", "The dead mixed crystal into flour. Twelve sacks to the village."],
	32: ["Dobromir otworzył skład.", "Dobromir opened the storehouse."],
	33: ["W składzie jedenaście worków.", "Eleven sacks in storage."],
	34: ["Pusty worek przy piecu, spalony bochenek.", "Empty sack by the oven, burnt loaf."],
	40: ["Cała osada jadła chleb.", "All villagers ate the bread."],
	41: ["Dłoń Dobromira nie krwawiła.", "Dobromir's hand didn't bleed."],
	43: ["U Ruty gorączka wróciła mimo naparu.", "Ruta's fever returned despite the brew."],
	44: ["Głos kazał Warcie otworzyć bramę.", "A voice ordered Warta to open the gate."],
	50: ["Wszyscy ocalali byli skażeni.", "Every survivor was afflicted."],
	52: ["Notatka opisuje żywego chłopca słuchającego rozkazu dla zmarłego.", "A note says a living boy obeyed an order meant for a corpse."],
	53: ["Byłem doradcą. Badałem kryształ z własnej woli. Po ścięciu Martwy Król zmusił mnie do rozkazu zatrucia. Koroną władał skażonymi.",
		"I was an adviser. I studied crystal willingly. After my beheading the Dead King forced me to order the poisoning. His crown controlled the afflicted."],
	64: ["Sztandar wzmacniał rozkazy. Drzewce pękło.", "The banner amplified orders. Its pole broke."],
	70: ["Obroniliśmy bramę.", "We held the gate."],
	73: ["Król zginął.", "The king is dead."],
	74: ["Korona rozbita. Rozkazy ucichły. Mówię sam.", "Crown shattered. Orders ceased. I speak freely."],
	75: ["Pokój w osadzie. Ocalali zdrowieją.", "Peace in the village. Survivors are recovering."],
	76: ["Na uczcie palec kupca krwawił.", "At the feast the merchant's finger bled."],
	80: ["Górnik przyniósł moją pieczęć. Kazałem zamurować dolny chodnik. Dalej nie wiem.", "The miner brought my seal. I had the lower tunnel walled up. Beyond that I don't know."]
}

static func _latest(lines: Dictionary, step: int, english: bool) -> String:
	var result := ""
	for threshold in lines:
		if threshold > step: break
		result = lines[threshold][int(english)]
	return result

static func greeting(p: Dictionary, english: bool) -> String:
	if p.get("practice_skull",false):
		return "We're here to practise. Try not to use me as a shield." if english else "Jesteśmy tu na treningu. Tylko nie używaj mnie jako tarczy."
	return _latest(WELCOME, p.get("trakt_step",0), english)

static func recap(p: Dictionary, english: bool) -> String:
	if p.get("practice_skull",false):
		return "This is the training arena. My story starts on the trail." if english else "To arena treningowa. Moją historię poznasz na Trakcie."
	return _latest(RECAP, p.get("trakt_step",0), english)

static func facts(p: Dictionary, english: bool) -> String:
	if p.get("practice_skull",false): return recap(p,english)
	var lines := PackedStringArray()
	var step: int = p.get("trakt_step",0)
	for threshold in KNOWN:
		if threshold > step: break
		lines.append(KNOWN[threshold][int(english)])
	return " ".join(lines)

const TRUST := {
	30: ["Nie musisz mi wierzyć. Sprawdź, co mówię, z kwitem w ręku. Zresztą to ty wybierasz, gdzie idziemy.",
		"You needn't trust me. Check what I say against the receipt. You're the one choosing where we walk."],
	40: ["Gdybym się mylił, ludzie z tej księgi mieliby się lepiej. Bardzo chciałbym się mylić.",
		"If I were wrong, the people in that book would be better off. I'd dearly like to be wrong."],
	53: ["Znasz już moje zapiski. Wiesz, ile warte były moje dobre chęci. Tym razem pójdę z tobą do końca.",
		"You've read my notes. You know what my good intentions were worth. This time I'll see it through with you."],
	74: ["Na schodach w kaplicy można mnie było zostawić. A jednak wciąż mnie niesiesz. Sporo to dla mnie znaczy.",
		"You could have left me on the chapel steps. You're still carrying me. That means a great deal."]
}
const IDENTITY := {
	30: ["Mów mi Kostek. To ja stukałem pod deskami młyna. Pamiętam twój but znacznie lepiej niż własne nazwisko.",
		"Call me Kostek. I was the one knocking under the mill floor. I remember your boot far better than my surname."],
	53: ["Byłem doradcą króla. W lazarecie badałem, jak przemówić do zmarłych. Teraz ty pytasz, a ja odpowiadam.",
		"I was the king's adviser. In the infirmary I studied how to speak to the dead. Now you ask and I answer."],
	74: ["Byłem królewskim doradcą. Dziś jestem twoim towarzyszem. Z tych dwóch tytułów wolę drugi.",
		"I was a royal adviser. Today I'm your travelling companion. Of the two titles, I prefer the second."]
}
const WARTA := {
	30: ["Warta dowodzi strażą przy bramie. Jak się czuje? Nie wiem. Zapytaj ją na osobności.",
		"Warta commands the gate guard. How is she feeling? I don't know. Ask her in private."],
	43: ["Warta co noc odbiera napar. Wczoraj poprosiła też o powróz. Nie wiem jeszcze dlaczego.",
		"Warta collects her brew every night. Yesterday she also asked for rope. I don't know why yet."],
	44: ["Warta jest skażona. Kiedy zasypia, ktoś każe jej otwierać bramę. Dlatego oddała ci klucz.",
		"Warta is afflicted. As she falls asleep, someone orders her to open the gate. That's why she gave you the key."],
	64: ["Warta chwyciła za korbę, ledwie pękło drzewce. Cały czas próbowała się oprzeć.",
		"Warta seized the crank the moment the pole broke. She'd been fighting back all along."],
	70: ["Warta pamięta, jak jej ręce szukały klucza. Chciała cię ostrzec. Znam to uczucie.",
		"Warta remembers her hands searching for the key. She wanted to warn you. I know that feeling."],
	74: ["Głos ucichł. Warta może wreszcie zasnąć bez lęku, że obudzi się przy ryglu.",
		"The voice is gone. Warta can finally sleep without fearing she'll wake at the bolt."],
	76: ["Dziś Warta pytała Rutę o środek na chrapanie sąsiada. Dawno żaden dźwięk tak mnie nie ucieszył.",
		"Today Warta asked Ruta for a cure for her neighbour's snoring. I've never been so pleased to hear a sound."]
}
const RUTA := {
	30: ["Ruta to zielarka. Dała ci hak, choć wiedziała, że pod podłogą może leżeć trup. Dobrze, że kazała najpierw zapytać.",
		"Ruta's the herbalist. She gave you a hook knowing you might find a corpse under the floor. I'm glad she told you to ask first."],
	40: ["Ruta też dostała kromkę. Nie znam jeszcze skutków. Porozmawiaj z nią, kiedy zostanie sama.",
		"Ruta ate a slice too. I don't yet know how it affected her. Talk to her when she's alone."],
	43: ["Rucie wraca gorączka. Srebrnik kupuje jej trochę czasu, a ona poświęciła go na nauczenie innych przepisu.",
		"Ruta's fever keeps coming back. Her brew buys her time, and she spent it teaching others the recipe."],
	76: ["Ruta coraz rzadziej odmierza srebrnik. Żyły bledną. Wreszcie może dać rękom odpocząć.",
		"Ruta measures out her brew less often now. The dark veins are fading. Her hands can finally rest."]
}
const DOBROMIR := {
	30: ["Dobromir handluje bronią. Pytał o żyto, chociaż w składzie stoją worki. Ciekawe, czego się obawia.",
		"Dobromir sells weapons. He asked for rye with sacks still in the storehouse. I wonder what he's afraid of."],
	40: ["To Dobromir rozdawał chleb. Sam spróbował pierwszej kromki. Skąd miał wiedzieć, co było w mące?",
		"Dobromir handed out the bread. He tasted the first slice himself. How could he know what was in the flour?"],
	41: ["Dobromir nic nie czuje w dłoni. Palce są martwe. Zauważyłeś, że przy każdym nazwisku w księdze wpisał cenę zero?",
		"Dobromir can't feel his hand. The fingers are dead. Did you notice he wrote a price of zero beside every name?"],
	76: ["Przy stole Dobromir znowu skaleczył się w palec. Tym razem popłynęła krew. Nawet Ruta dała mu chwilę, żeby popatrzył.",
		"Dobromir nicked his finger again at supper. This time it bled. Even Ruta gave him a moment to look."]
}
const VILLAGE := {
	30: ["Woźnica miał czarne żyły. Nie wiem jeszcze, co to znaczy dla ludzi w osadzie.", "The carter had black veins. I don't yet know what that means for the village."],
	31: ["Wysłano tu zatrutą mąkę. Najpierw sprawdźmy, czy jej użyto.", "Poisoned flour came here. First let's see if anyone used it."],
	34: ["Ktoś upiekł chleb z tej mąki. Nie znamy jeszcze listy porcji.", "Someone baked bread with that flour. We haven't seen the ration list yet."],
	40: ["Każdy mieszkaniec jadł ten chleb. Żeby ocenić stan ocalałych, musimy sprawdzić, komu wróciła gorączka.",
		"Every villager ate the bread. We still need to find out whose fever came back."],
	50: ["Wszyscy ocalali są skażeni. Przy ogniu Ruta dopisała ostatnie brakujące nazwisko. Własne.",
		"Every survivor is afflicted. At the fire Ruta wrote down the last missing name. Her own."],
	64: ["Rozkaz kazał im otworzyć bramę. Gdy tylko osłabł, sami ją zatrzasnęli. Zapamiętaj ich właśnie takich.",
		"The order made them open the gate. As soon as it weakened, they slammed it shut themselves. Remember them that way."],
	74: ["Rozkazy ucichły. Ocalali odzyskali władzę nad sobą, ale na wyzdrowienie potrzebują czasu. Zmarli pozostaną w grobach.",
		"The orders fell silent. The survivors have control again, though healing takes time. The dead will stay in their graves."]
}

# Match beginnings of words and phrases. A trailing space requests an exact
# last word, e.g. Warta is a person, a wartownik is a different encounter.
static func _has(q: String, stems: Array) -> bool:
	for stem in stems:
		if (" " + stem) in q: return true
	return false

static func _unknown(en: bool) -> String:
	return "I have scraps of memory. Give me something I can hold on to." if en else "Pamiętam urywki. Daj mi coś, czego mogę się złapać."

static func _past(step: int, q: String, en: bool) -> String:
	if _has(q,["prawdziwe imie","nazwisk","twoj rodz","twoja rodzin","rodzic","twoja zona ","twojej zony ","real name","true name","surname","your family","parents","your wife"]):
		return "Kostek will do for now. I won't make up the rest just to fill the silence." if en else "Na razie wystarczy Kostek. Nie będę zmyślał reszty, żeby zapełnić ciszę."
	if _has(q,["ufac","ufam","zauf","wierz","klam","oszuk","trust","believe you","lying","you lie"]):
		return _latest(TRUST,step,en)
	if _has(q,["kim jestes","kim ty","kim byles","kim byla ta czaszka","jak sie nazywasz","jak masz na imie","jakie masz imie","twoje imie","dlaczego kostek","czemu kostek","czemu kostka","why kostek","who is kostek","kim jest kostek","twoja historia","o sobie","who are you","who were you","your name","about yourself"]):
		return _latest(IDENTITY,step,en)
	if _has(q,["twoja pieczec","twojej pieczeci","twoja sygnatura","your seal","your mark"]):
		if step >= 80: return RECAP[80][int(en)]
		if step >= 53:
			return "My seal. The mark on the paper fits the one on the iron band. My handwriting too." if en else "Moja pieczęć. Odcisk z dokumentu pasuje do tego na obręczy. Pismo też jest moje."
		if step == 52: return RECAP[52][int(en)]
		return _unknown(en)
	if _has(q,["gornik","kilof","dolny chodnik","zamurow","zasypa","miner ","pickaxe","lower tunnel","walled","seal the mine","sealed the mine"]):
		return RECAP[80][int(en)] if step >= 80 else _unknown(en)
	if _has(q,["wyrobisk","kopalni","mine ","hollow veins"]) and _has(q,["co wiesz","opowiedz","co pamietasz","twoj rozkaz","what do you know","tell me about","remember","your order"]):
		if step >= 80:
			return "Take me to the mountains. I ordered the lower tunnel walled up. I need to know who was swinging those picks." if en else "Zabierz mnie w góry. Kazałem zamurować dolny chodnik. Muszę się dowiedzieć, kto tam pracował kilofem."
		if step >= 52:
			return "The same hand wrote the notes and the order to seal the mine. I don't know what lies beyond." if en else "Ta sama ręka spisała wyniki prób i rozkaz zasypania wyrobiska. Nie wiem, co zostało w głębi."
		return _unknown(en)
	if _has(q,["uczt","biesiad","cebul","feast ","supper","onion"]):
		if step >= 76:
			return "They even found me a little wooden stand. I could see over the mugs. The onions, unfortunately, were right under my nose." if en else "Znalazła się dla mnie drewniana podstawka. Widziałem wszystkich ponad kubkami. I całą cebulę tuż pod nosem."
		if step == 75: return "Two places by the fire. They counted me in." if en else "Dwa miejsca przy ogniu. Mnie też policzyli."
		return _unknown(en)
	if _has(q,["chorazy ","chorazego ","chorag","sztandar","drzewc","banner","standard bearer"]):
		return RECAP[64][int(en)] if step >= 64 else (RECAP[63][int(en)] if step == 63 else _unknown(en))
	if _has(q,["notatk","notes ","zapiski","chlopiec","chlopca","szuflad","kostnic","mortuary","morgue","drawer","boy ","notebook","notes "]):
		if step >= 53:
			return "I asked a corpse to raise his hand. A living boy obeyed too. That's my handwriting." if en else "Kazałem zmarłemu unieść rękę. Żywy chłopiec też posłuchał. Poznaję własne pismo."
		if step >= 52: return RECAP[52][int(en)]
		if step >= 51:
			return "In the mortuary, look for a drawer with a brass hand for a handle." if en else "W kostnicy poszukaj szuflady z mosiężnym uchwytem w kształcie dłoni."
		if step == 50: return "Warta marked the mortuary at the crossroads." if en else "Warta zaznaczyła kostnicę przy rozstajach."
		return _unknown(en)
	if _has(q,["doradc","lazaret","badan","eksperym","egzekuc","scieto","sciec","scial","sciety","sciecie","dworz","dwor ","zginales","zmarles","umarles","kto cie zabil","skazal","przeszlos","co sie z toba stalo","co sie stalo z toba","what happened to you","wina ","winny","przyznaj","zatrules","zatruc m","wydales rozkaz","wydawales rozkaz","otrules","otruc","kto kazal","advis","infirmary","hospital","research","experiment","execut","behead","court ","you die ","you died","killed you","your past","guilt","fault","confess","you poison","who ordered"]):
		if step < 53: return _unknown(en)
		if _has(q,["badan","eksperym","lazaret","infirmary","hospital","experiment","research"]):
			return "I wanted families to say goodbye. Then a dead man obeyed me. I could have stopped there. I chose to keep going." if en else "Chciałem, żeby rodziny mogły się pożegnać. Potem zmarły wykonał moje polecenie. Mogłem wtedy przerwać próby. Prowadziłem je dalej."
		if _has(q,["wina ","winny","zatrul","fault","guilt","poison"]):
			return "The king gave the order. I spoke it. Under the mill I couldn't refuse. In the infirmary I could." if en else "Król wydał rozkaz. Ja go wypowiedziałem. Pod młynem nie mogłem odmówić. W lazarecie mogłem."
		return RECAP[53][int(en)]
	if _has(q,["krol","koron","krypt","king ","king s","crown","crypt "]):
		if step < 53: return _unknown(en)
		if step >= 74:
			return "The Dead King is gone for good. His crown is broken. That bell is just a bell now." if en else "Martwy Król zginął na dobre. Korona rozbita. Dzwon znowu jest po prostu dzwonem."
		if step >= 73: return RECAP[73][int(en)]
		if step in [71,72]: return RECAP[step][int(en)]
		return "The Dead King speaks from the crypt in the Chapel of Ash. The crystal in his crown forces the afflicted to obey." if en else "Martwy Król przemawia z krypty w Kaplicy Popiołu. Kryształ w koronie zmusza skażonych do posłuszeństwa."
	return ""

static func _personal(step: int, q: String, en: bool) -> String:
	if _has(q,["co o mnie myslisz","co myslisz o mnie","jak mnie oceniasz","what do you think of me"]):
		if step >= 74: return "When I fell silent, you called my name twice. I heard you both times." if en else "Kiedy zamilkłem, dwa razy zawołałeś mnie po imieniu. Słyszałem za pierwszym."
		if step >= 53: return "You read what I did. You still carry me. I don't think I'd have been as kind." if en else "Wiesz, co zrobiłem, a wciąż mnie niesiesz. Nie wiem, czy ja bym tak potrafił."
		return "You heard a voice under a burnt floor and went down to help. I'm still deciding whether that's courage. I'm glad you did." if en else "Spod spalonej podłogi dobiegł głos, a ty zszedłeś tam z pomocą. Jeszcze się waham, czy to odwaga. Cieszę się, że zszedłeś."
	if _has(q,["nie zostawie cie","nie porzuce cie","nie rozbije cie","nie roztrzaskam cie","ochronie cie","zawsze bede z toba","won t leave you","won t abandon you","won t smash you","protect you"]):
		if step >= 74: return "I know. You waited through the silence on the steps." if en else "Wiem. Na schodach czekałeś, aż znów się odezwę."
		if step >= 53: return "Even after what I told you? …Thank you." if en else "Nawet po tym, co ci powiedziałem? …Dziękuję."
		return "Say that again. Sounds different when you know someone is listening." if en else "Powiedz to jeszcze raz. Chcę zapamiętać, jak to brzmi."
	if _has(q,["rozbije cie","rozwale cie","roztrzaskam cie","rozbije ci","wyrzuce cie","porzuce cie","zostawie cie","smash you","break you","throw you away","leave you behind"]):
		if step >= 53: return "I feared you'd say that. Before you do, let me finish." if en else "Bałem się, że to powiesz. Zanim to zrobisz, pozwól mi dokończyć."
		return "Wait. At least hear me out about the mill." if en else "Zaczekaj. Wysłuchaj chociaż, co się stało w młynie."
	if _has(q,["boisz","lekasz","strach","obawiasz","afraid","fear","scared"]):
		if step >= 74: return "I'm afraid I'll get used to this quiet. I'd like that." if en else "Boję się, że przywyknę do tej ciszy. Chciałbym."
		if step >= 53: return "I thought you'd smash me when you found out. Instead you turned the page." if en else "Myślałem, że kiedy się dowiesz, roztrzaskasz mnie o kamień. A ty przewróciłeś stronę."
		if step >= 40: return "That we're too late. Dobromir stopped reading and I haven't stopped counting." if en else "Że przybyliśmy za późno. Dobromir przestał czytać, a ja wciąż liczę."
		return "That you'll put me down and forget where. Please keep talking." if en else "Że mnie gdzieś odłożysz i zapomnisz gdzie. Mów jeszcze, proszę."
	if _has(q,["zyjesz","zywy ","martwy jestes","jak mowisz","czemu mowisz","jak to mozliwe ze","dlaczego mowisz","nadal mowisz","alive","still talk","still speak","how can you talk","how can you speak","are you dead"]):
		if step >= 74: return "There's a sliver of crystal in my temple. It keeps me talking even with the crown in pieces. Try to look pleased." if en else "W skroni mam drobinę kryształu. Dzięki niej mówię, choć korona leży w kawałkach. Mógłbyś się chociaż ucieszyć."
		return "I'm dead. See that splinter in my temple? As for the voice, I'm still getting used to choosing my own words." if en else "Nie żyję. Widzisz tę drobinę przy skroni? Wciąż się przyzwyczajam, że sam wybieram słowa."
	if _has(q,["zostaniesz","po co mi jestes","po co mi czaszka","po co mi gadajaca","czego chcesz","zalezy ci","dokad chcesz","przyjaciel","przyjaciol","moim towarzysz","lubisz mnie","friend","like me","stay with","what do you want","why should i keep"]):
		if step >= 80: return "Take me to the mountains. My seal is on that shard. I want to see what the miners uncovered." if en else "Zabierz mnie w góry. Na odłamku jest moja pieczęć. Muszę zobaczyć, co górnicy odsłonili."
		if step >= 74: return "I can go wherever I please now. I choose to go with you. Mind the low branches." if en else "Mogę już wybrać, dokąd pójdę. Wybieram drogę z tobą. Tylko uważaj na gałęzie."
		if step >= 40: return "I want to hear those names read out again, and hear someone answer each one." if en else "Chcę jeszcze raz usłyszeć tę listę nazwisk. I żeby za każdym razem ktoś odpowiedział."
		return "I know what went into that flour. You've got legs. I think we'll get along." if en else "Ja wiem, co wsypali do mąki. Ty masz nogi. Sądzę, że jakoś się dogadamy."
	if _has(q,["wybacz","przebacz","zalu","forgive","regret"]):
		if step < 53: return _unknown(en)
		return "I can still see the boy's hand. I won't tell you what to think of me." if en else "Wciąż widzę rękę tamtego chłopca. Nie będę ci mówił, co masz o mnie myśleć."
	if _has(q,["co u ciebie","jak sie czujesz","co slyszysz","o czym myslisz","how are you","how do you feel","what do you hear","what are you thinking"]):
		return _latest(WELCOME,step,en)
	if _has(q,["zart","dowcip","kawal ","rozsmiesz","joke","make me laugh"]):
		if step >= 74: return "At court I used to sit at the head of the table. These days a saucer will do." if en else "Na dworze zajmowałem miejsce u szczytu stołu. Teraz wystarczy mi spodek."
		if step >= 40: return "Later. I'm listening for a voice." if en else "Później. Nasłuchuję."
		return "The rats offered to carry me upstairs. In instalments." if en else "Szczury obiecały, że wyniosą mnie po schodach. Na raty."
	return ""

static func _mill(step: int, q: String, en: bool) -> String:
	if _has(q,["woznic","carter ","wagon driver"]):
		if step >= 53: return "The king spared him just long enough to finish the delivery. The carter ate his share before going back for rye." if en else "Król oszczędził go na czas dostawy. Woźnica zjadł swoją porcję i ruszył z powrotem po żyto."
		if step >= 40: return "Dobromir read his name aloud. He ate a slice before setting out for rye." if en else "Dobromir przeczytał jego nazwisko. Zanim woźnica ruszył po żyto, zjadł swoją kromkę."
		return "You found him by the stream. Black veins on his neck and a receipt in his hand." if en else "Leżał nad strumieniem. Na szyi miał czarne żyły, w dłoni kwit."
	if _has(q,["kwit","kresk","worki ","worka ","workow ","worku ","worek ","sklad ","receipt","sack","storehouse","storeroom"]):
		if step >= 40: return "Twelve arrived, one was used for bread. The other eleven were locked away." if en else "Przyjechało dwanaście worków. Jeden poszedł na chleb, pozostałe jedenaście zamknięto w składzie."
		if step >= 34: return RECAP[34][int(en)]
		if step >= 33: return RECAP[33][int(en)]
		if step >= 32: return RECAP[32][int(en)]
		if step >= 31: return RECAP[31][int(en)]
		return RECAP[30][int(en)]
	if _has(q,["maka ","maki ","mace ","pyl","krysztal","zatruc","zatrul","zatruta","zatruty","poison","flour","dust","crystal"]) or (" make " in q and not en):
		if step >= 53: return "The dead ground the crystal into flour on the king's orders. The voice they heard was mine." if en else "Nieumarli starli kryształ i wsypali go do mąki na rozkaz króla. Usłyszeli go moim głosem."
		if step >= 31: return "I saw the dead crush the crystal and mix it into the flour. I can still hear the grinding." if en else "Widziałem, jak umarli kruszyli kryształ i mieszali go z mąką. Do dziś słyszę ten zgrzyt."
		return "Black grains settled in the vial. Hold the carter's receipt where I can see it." if en else "Na dnie fiolki osiadły czarne drobiny. Pokaż mi kwit woźnicy, żebym mógł mu się przyjrzeć."
	if _has(q,["chleb","bochen","kromk","porcj","jadl","piec ","piecu ","bread","loaf","ration","ate ","oven"]):
		if step >= 76: return RECAP[76][int(en)]
		if step >= 40: return "Everyone in the village had a slice. You arrived after the meal." if en else "Każdy w osadzie dostał kromkę. Ty zjawiłeś się już po posiłku."
		return _latest(RECAP,step,en)
	if _has(q,["okow","pieczec","szczek","stuka","pod mlyn","szept","pod podlog","shackle","seal ","seals ","jaw ","knock","under the mill","whisper","under the floor"]):
		return "Three seals moved my jaw. Between orders I could whisper. Then your boot covered my only view of the world." if en else "Trzy pieczęcie poruszały moją szczęką. Między rozkazami mogłem szeptać. A potem twój but zasłonił mi jedyny widok na świat."
	return ""

static func answer(p: Dictionary, q: String, english: bool) -> String:
	var step: int = p.get("trakt_step",0)
	if step < 30 or q.is_empty(): return ""
	q = " " + q + " "
	if not p.get("practice_skull",false): return _story(step,q,english)
	if _has(q,["kim jestes","who are you","your name","jak sie nazywasz"]):
		return "Kostek. Today I’m your sparring coach." if english else "Kostek. Dziś robię za trenera."
	return "" if _story(30,q,english).is_empty() else recap(p,english)

static func _story(step: int, q: String, english: bool) -> String:
	if _has(q,["missing sack","brakujacy worek","brakujacego worka","gdzie byly worki"]): return _mill(step,q,english)
	# Let the map, the shop and the combat reader answer practical questions,
	# even when the player names a story character or a story location.
	if _has(q,["kupic","sprzed","ile koszt","ile wart","ile za ","za ile","stac mnie","cena ","ceny ","sklep","towar ","towary ","towaru ","handel","ofert","uslug","mikstur","ulecz","wylecz","wyposaz","buy ","sell ","price","cost ","shop","trade","afford","potion","heal me"]):
		return ""
	if _has(q,["gdzie ","gdize ","gzie ","gdzei ","znajde","jak doj","jak dot","jak wejsc","jak wyjsc","jak wroc","jak dostac","jak trafic","jak daleko","droga do","ktoredy","zaprowadz","najbliz","where ","how do i get","find ","take me","way to","nearest","closest","how far","how to enter","how do i enter","exit ","leave the ","way out","get out"]):
		return ""
	if _has(q,["jak zabic","jak walczyc","jak przerwac","jak zatrzymac","jak ubic","atakowac","taktyk","ile ma hp","ile hp ma","ile ma zycia","ile zycia ma","how much health","how much hp","beat ","fight ","kill the ","how to stop","how do i stop","how do i defeat","how to interrupt","tactic"]):
		return ""
	if _has(q,["zlecen","kontrakt","nagrod","wypraw","probka rudy","probke rudy","szybka podroz","kamien osad","kamien mlyn","kamien kaplic","kamien rozstaj","skrzyn","skarb","kufer","kufr","relikwiarz","pokonac","klawisz","szlak","zadani","cel ","contract","ore ","expedition","reward","waystone","fast travel","chest","treasure","reliquary","how to defeat","quest ","objective"]):
		return ""
	if _has(q,["warta ","warcie ","warty ","o warte ","zapytac warte ","dowodczyni","strazniczk","powroz","nadgarstk","captain ","rope "]):
		return _latest(WARTA,step,english)
	if _has(q,["ruta ","ruty ","rucie ","rute ","zielark","srebrnik","napar","herbalist","silverleaf","brew "]):
		return _latest(RUTA,step,english)
	if _has(q,["dobromir","kupiec ","kupca ","kupcu ","merchant ","palce","dlon ","fingers "]):
		return _latest(DOBROMIR,step,english)
	if _has(q,["co tu sie","co sie tu","co juz wiem","co wiemy","przypomnij historie","fabule","fabula","opowiedz historie","stresc","podsumuj","what happened here","our story","recap","the story","what do we know"]):
		return _latest(RECAP,step,english)
	var line := _past(step,q,english)
	if not line.is_empty(): return line
	line = _personal(step,q,english)
	if not line.is_empty(): return line
	line = _mill(step,q,english)
	if not line.is_empty(): return line
	if _has(q,["zepsuc","zepsu","mieszkanc","osad","ocalal","skazen","skazon","chorob","chorzy","zarazeni","zaraza ","zarazil","wszyscy ","goraczk","survivor","villag","afflict","corrupt","infect","sick","fever","everyone"]):
		return _latest(VILLAGE,step,english)
	if _has(q,["kto wydawal","kto wydaje","kto wydal","czyj glos","who gave the order","who gives the order","whose voice"]):
		return RECAP[53][int(english)] if step >= 53 else _unknown(english)
	if _has(q,["rozkaz","glos ","glosu ","glosy ","bram","oblezeni","order ","orders ","voice","gate ","siege"]):
		if step >= 74: return _latest(VILLAGE,step,english)
		if step >= 53: return _latest(RECAP,step,english)
		if step >= 50: return RECAP[50][int(english)]
		return "I heard orders under the mill. I can't place the voice yet." if english else "Pod młynem słyszałem rozkazy. Nie umiem jeszcze rozpoznać głosu."
	if _has(q,["co sie wydarzy","co sie stalo","what happened"]): return _latest(RECAP,step,english)
	if _has(q,["ukrywasz","pamietasz","prawde","tajemnic","sekret","wspomnien","co zrobiles","secret","remember","memory","the truth","hiding","what did you do"]):
		return RECAP[53][int(english)] if step >= 53 else _unknown(english)
	return ""
