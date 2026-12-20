extends RefCounted
## Act I. A step identifies the action still to perform. Its lines belong to
## that encounter only. The client must never enumerate future scenes for AI.
const L := preload("res://language.gd")
const STEPS := [
	0, 1, 2, 3, 4,
	10, 11, 12, 13, 14,
	20, 21, 22, 23, 24,
	30, 31, 32, 33, 34,
	40, 41, 42, 43, 44, 45,
	50, 51, 52, 53,
	60, 61, 62, 63, 64,
	70, 71, 72, 73, 74, 75, 76,
	80
]

const TITLES := [
	["Ostatnie zapasy", "The Last Supplies"],
	["Głosy spod młyna", "Voices Beneath the Mill"],
	["Głowa do interesów", "A Head for Business"],
	["Zatruty chleb", "Poisoned Bread"],
	["Sekrety ocalałych", "The Survivors’ Secrets"],
	["Głos umarłych", "The Voice of the Dead"],
	["Oblężenie", "The Siege"],
	["Martwy Król", "The Dead King"],
	["Głuche Żyły", "The Hollow Veins"]
]
const FEAST := ["Przy wspólnym stole", "A Place at the Table"]

# Each locale has one row per step, in HUD, journal, action order.
const TASKS := {
	0: [
		["Porozmawiaj z Dobromirem.", "Szukaj kupca przy stojaku z bronią w osadzie.", "Przyjmij zadanie"],
		["Speak to Dobromir.", "Find the merchant by the weapon rack in the village.", "Accept quest"]
	],
	1: [
		["Odszukaj ślad koła na trakcie.", "Idź brukiem do pierwszego drogowskazu za bramą. Szukaj kawałka obręczy na rozwidleniu.", "Zbadaj ślad"],
		["Find a wheel track on the trail.", "Follow the paving to the first signpost beyond the gate. Find the broken rim at the fork.", "Inspect track"]
	],
	2: [
		["Obejrzyj rozbity wóz.", "Na zachodniej ścieżce miń stajnię. Za kamieniem woźnicy wypatruj czerwonego daszku.", "Obejrzyj wóz"],
		["Examine the wrecked cart.", "Take the western path past the stable. Look for a red awning beyond the Carter’s Waystone.", "Inspect cart"]
	],
	3: [
		["Odszukaj woźnicę nad strumieniem.", "Przy rozsypanym ziarnie znajdź odcisk buta i bruzdę. Idź ich śladem na północny zachód, aż do wody.", "Zbadaj ciało"],
		["Find the carter by the stream.", "Find a bootprint and a furrow by the spilled grain. Follow them northwest to the water.", "Examine body"]
	],
	4: [
		["Pokaż kwit Dobromirowi.", "Wróć do stoiska z bronią. Kamień woźnicy na wschód od wraku pozwoli ci przenieść się do osady.", "Zachowaj kwit"],
		["Show Dobromir the receipt.", "Return to the weapons stall. The Carter’s Waystone east of the wreck can take you back to the village.", "Keep receipt"]
	],
	10: [
		["Opowiedz Rucie o woźnicy.", "Zielarkę znajdziesz przy szałasie w osadzie.", "Weź fiolkę"],
		["Tell Ruta about the carter.", "Find the herbalist by her hut in the village.", "Take vial"]
	],
	11: [
		["Zabij pięć szczurów przy młynie.", "Idź brukiem przez drewniany most. Za nim po lewej stoi młyn. Szczurów szukaj też za młynem przy ziarnie.", "Pokonaj szczury"],
		["Kill five rats at the mill.", "Follow the paving across the wooden bridge. The mill is on your left. Check the grain sacks behind it too.", "Kill the rats"]
	],
	12: [
		["Pobierz próbkę mąki spod żaren.", "Szukaj żaren pod lewym oknem przy drzwiach młyna.", "Napełnij fiolkę"],
		["Take flour from the millstones.", "Find the millstones beneath the window left of the mill door.", "Fill vial"]
	],
	13: [
		["Sprawdź, co stuka pod podłogą.", "Przed drzwiami młyna poszukaj turkusowego światła pod kratą.", "Zajrzyj pod kratę"],
		["Find the source of the tapping.", "Look for turquoise light under the grate outside the mill door.", "Inspect grate"]
	],
	14: [
		["Zanieś próbkę Rucie.", "Wróć do szałasu Ruty i opowiedz jej o głosie. Kamień podróży stoi na wschód od młyna.", "Weź hak"],
		["Bring the sample to Ruta.", "Tell Ruta about the voice back at her hut. There’s a waystone east of the mill.", "Take hook"]
	],
	20: [
		["Wejdź do piwnicy młyna.", "Przed drzwiami młyna podważ hakiem klapę ze znakiem korony.", "Podważ klapę"],
		["Enter the mill cellar.", "Pry up the hatch marked with a crown outside the mill door.", "Pry hatch open"]
	],
	21: [
		["Pokonaj dwa szkielety przy schodach.", "Oczyść drogę do postumentu w piwnicy młyna.", "Pokonaj szkielety"],
		["Kill two skeletons by the stairs.", "Clear the way to the pedestal in the mill cellar.", "Kill skeletons"]
	],
	22: [
		["Pokonaj Strażnika Młyna.", "Strażnik pilnuje dojścia do postumentu w piwnicy.", "Pokonaj Strażnika"],
		["Defeat the Mill Guardian.", "The Guardian blocks the way to the pedestal in the cellar.", "Defeat Guardian"]
	],
	23: [
		["Zerwij trzy pieczęcie.", "Żarna po lewej, spust wody po prawej. Na końcu postument na wprost.", "Zerwij pieczęć"],
		["Break the three seals.", "Millstones left, sluice right. Finish at the pedestal straight ahead.", "Break seal"]
	],
	24: [
		["Porozmawiaj z uwolnioną czaszką.", "Idź prosto od schodów do postumentu w głębi piwnicy.", "Zabierz Kostka"],
		["Speak to the freed skull.", "Go straight from the stairs to the pedestal at the far end.", "Take Kostek"]
	],
	30: [
		["Rusz do wyjścia z piwnicy.", "Przy schodach pokaż Kostkowi kwit woźnicy.", "Pokaż kwit"],
		["Head for the cellar exit.", "Show Kostek the carter’s receipt by the stairs.", "Show receipt"]
	],
	31: [
		["Pokaż kupcowi próbkę i kwit.", "Dobromir ma klucz do składu. Szukaj go przy stojaku z bronią.", "Idź do składu"],
		["Show the merchant the flour and receipt.", "Dobromir has the storeroom key. Find him by the weapon rack.", "Check the sacks"]
	],
	32: [
		["Policz worki w składzie.", "Sprawdź stosy worków przy murku za Dobromirem.", "Policz worki"],
		["Count the sacks in the storeroom.", "Check the stacks by the low wall behind Dobromir.", "Count sacks"]
	],
	33: [
		["Obejrzyj wygaszony piec.", "Na wschód od ogniska sprawdź palenisko i ławę przy piecu.", "Obejrzyj piec"],
		["Inspect the cold oven.", "Look under the bench and inside the oven east of the village fire.", "Inspect oven"]
	],
	34: [
		["Zapytaj, kto dostał chleb.", "Pokaż Dobromirowi zwęglony bochenek i poproś o księgę porcji.", "Zabezpiecz skład"],
		["Ask who got the bread.", "Show Dobromir the burnt loaf and ask for the ration ledger.", "Lock up the flour"]
	],
	40: [
		["Opatrz dłoń Dobromira.", "Zostań przy stoisku i porozmawiaj z kupcem na osobności.", "Weź księgę"],
		["Tend to Dobromir’s hand.", "Stay at the stall and speak to the merchant in private.", "Take ledger"]
	],
	41: [
		["Zbierz srebrnik w starym sadzie.", "Na pierwszym rozwidleniu skręć na wschód. Zerwij po jednej gałązce z obu kęp o białych kwiatach.", "Zerwij srebrnik"],
		["Gather silverleaf in the old orchard.", "Turn east at the first fork. Pick a sprig from each of the two patches with white flowers.", "Pick silverleaf"]
	],
	42: [
		["Pomóż Rucie rozlać napar.", "Zanieś zielarce srebrnik i księgę z oznaczonymi porcjami.", "Przepisz receptę"],
		["Help Ruta pour the brew.", "Bring the silverleaf and the marked ledger to the herbalist.", "Copy recipe"]
	],
	43: [
		["Porozmawiaj z Wartą na osobności.", "Zapytaj dowódczynię przy bramie, po co jej był powróz.", "Przejmij klucz"],
		["Speak to Warta in private.", "Ask the captain by the gate why she needed rope.", "Take gate key"]
	],
	44: [
		["Wypróbuj wewnętrzną kratę.", "Patrząc od strony osady, znajdź przeciwwagę przy lewym słupie bramy.", "Sprawdź kratę"],
		["Test the inner portcullis.", "From inside the village, look for a counterweight by the left gatepost.", "Test mechanism"]
	],
	45: [
		["Porównaj zapiski przy ogniu.", "Przy ognisku w osadzie zestaw księgę porcji z kartami Ruty.", "Porównaj zapiski"],
		["Compare records by the fire.", "Check Ruta’s notes against the ration ledger at the village fire.", "Compare records"]
	],
	50: [
		["Pokonaj królewskiego wartownika.", "Za młynem skręć na rozstajach na zachód. Wartownicy patrolują drogę na cmentarz i ścieżki między grobami.", "Pokonaj wartownika"],
		["Defeat the royal sentry.", "Turn west at the crossroads past the mill. Sentries patrol the cemetery road and the paths between the graves.", "Defeat sentry"]
	],
	51: [
		["Odczytaj zapiski z lazaretu.", "Przy kracie kostnicy odszukaj szufladę z mosiężną dłonią.", "Czytaj zapiski"],
		["Read the infirmary notes.", "Look for the drawer with a brass hand by the mortuary grate.", "Read notes"]
	],
	52: [
		["Odtwórz pieczęć w lazarecie.", "Idź drogą pogrzebową na wschód do Wypalonej wsi. Między polowymi łóżkami szukaj stołu ze złotym listkiem.", "Odtwórz odcisk"],
		["Restore the seal at the infirmary.", "Take the funeral road east to the Burnt Village. Look between the cots for a table marked with a gold leaf.", "Restore seal"]
	],
	53: [
		["Ostrzeż Wartę przed atakiem.", "Warta czeka przy bramie osady. Na południowy zachód od lazaretu znajdziesz kamień podróży.", "Przygotuj obronę"],
		["Warn Warta of the attack.", "Warta is at the village gate. Find the waystone southwest of the infirmary for a quick return.", "Prepare defenses"]
	],
	60: [
		["Zgłoś Warcie gotowość do obrony.", "Uzupełnij zapasy. Zacznij wartę przy bramie, gdy chcesz walczyć.", "Jestem gotów"],
		["Tell Warta you’re ready.", "Stock up first. Start your watch at the gate when ready to fight.", "I’m ready"]
	],
	61: [
		["Opuść wewnętrzną kratę!", "Użyj przeciwwagi przy lewym słupie bramy, jak podczas próby.", "Opuść kratę"],
		["Drop the inner portcullis!", "Use the counterweight you tested by the left gatepost.", "Drop portcullis"]
	],
	62: [
		["Odeprzyj dwie fale nieumarłych.", "Wyjdź obok kraty. Za pierwszą dwójką nadejdzie chorąży z eskortą. Oszczędź mieszkańców.", "Broń przejścia"],
		["Repel two waves of undead.", "Step past the portcullis. The standard-bearer and his escort follow the first pair. Spare the villagers.", "Hold the passage"]
	],
	63: [
		["Złam drzewce królewskiego sztandaru.", "Stań przed bramą i zabierz odłamek z oprawy chorągwi na wprost.", "Złam drzewce"],
		["Break the royal standard.", "Take the shard from the banner straight ahead outside the gate.", "Snap the pole"]
	],
	64: [
		["Wróć do Warty po obronie.", "Poszukaj dowódczyni przy zamkniętych wrotach osady.", "Rusz do kaplicy"],
		["Return to Warta after the siege.", "Find the captain by the closed village gates.", "Head to the chapel"]
	],
	70: [
		["Otwórz królewską kryptę.", "Idź na północ przez cmentarz lub Wypaloną wieś. Drogi łączą się przed kaplicą. Włóż odłamek w pieczęć wrót.", "Włóż odłamek"],
		["Open the royal crypt.", "Head north past the cemetery or the Burnt Village. Both roads meet at the chapel. Fit the shard into the gate seal.", "Insert shard"]
	],
	71: [
		["Przełam królewską straż.", "Po rozkazie „Osłonić” zajdź strażników króla od tyłu.", "Przełam straż"],
		["Break through the royal guard.", "When you hear “Shield me”, get behind the king’s guards.", "Break the guard"]
	],
	72: [
		["Przerwij wskrzeszenia i zabij króla.", "Na rozkaz „Powstać” uderz w odsłonięty kryształ korony.", "Zabij króla"],
		["Stop the summons and kill the king.", "When he calls “Rise”, strike the exposed crystal in the crown.", "Kill the king"]
	],
	73: [
		["Rozbij koronę Martwego Króla.", "Poszukaj korony pod dzwonem przy Kaplicy Popiołu.", "Rozbij koronę"],
		["Shatter the Dead King’s crown.", "Look for the fallen crown under the bell at the Chapel of Ash.", "Shatter crown"]
	],
	74: [
		["Wróć do Warty po nagrodę.", "Kamień na zachód od dzwonu prowadzi do osady. Zostaw miejsce w plecaku na relikwię od Warty.", "Odbierz nagrodę"],
		["Return to Warta for your reward.", "The waystone west of the bell takes you back to the village. Leave room in your bag for Warta’s relic.", "Claim reward"]
	],
	75: [
		["Dołącz do uczty przy ognisku.", "Przy ogniu w osadzie czekają na was dwa miejsca przy stole.", "Usiądź przy stole"],
		["Join the feast by the fire.", "Two places await you at the table by the village fire.", "Join the table"]
	],
	76: [
		["Odpocznij po uczcie.", "Zostań w osadzie, ile chcesz. Przy ognisku możesz przespać noc.", "Śpij do rana"],
		["Rest after the feast.", "Stay as long as you like. Sleep by the village fire when ready.", "Sleep till dawn"]
	],
	80: [
		["Zapytaj Wartę o wyrobisko.", "Gdy zechcesz wyruszyć, poszukaj Warty przy bramie osady.", "Zapytaj o wyprawę"],
		["Ask Warta about the mine.", "When you’re ready to set out, find Warta at the village gate.", "Ask about the mine"]
	]
}

static func title(step: int) -> String:
	if not TASKS.has(step): return ""
	if step == 30: return "The Mill Receipt" if L.english() else "Kwit z młyna"
	var pair: Array = FEAST if step in [75, 76] else TITLES[step / 10]
	return pair[int(L.english())]

static func objective(step: int) -> String:
	return TASKS[step][int(L.english())][0] if TASKS.has(step) else ""

static func hint(step: int, count := 0) -> String:
	if step == 41 and count == 1:
		return "The last patch is in the northeast corner of the orchard, just off the bend." if L.english() else "Drugiej kępy szukaj na północno-wschodnim skraju sadu, przy zakręcie ścieżki."
	if step == 41 and count == 2:
		return "Look for the last patch on the southwest edge of the orchard, beside the way back to the fork." if L.english() else "Druga kępa rośnie na południowo-zachodnim skraju sadu, przy drodze powrotnej do rozwidlenia."
	return TASKS[step][int(L.english())][1] if TASKS.has(step) else ""

static func action(step: int) -> String:
	return TASKS[step][int(L.english())][2] if TASKS.has(step) else ""

static func npc(step: int) -> String:
	match step:
		0, 4, 31, 34, 40: return "Kupiec"
		10, 14, 42: return "Zielarka"
		43, 53, 60, 64, 74: return "Strazniczka"
		_: return ""

const VANGUARD := 2
const COUNTS := {11: 5, 21: 2, 23: 3, 41: 2, 62: 5, 71: 2}

static func objective_with_count(states: Dictionary) -> String:
	var step := int(states.get("trakt_step", 0))
	var text := objective(step)
	if not COUNTS.has(step): return text
	var count := int(states.get("count", 0))
	if step == 23:
		var seals := int(states.get("seals", 0))
		count = (seals & 1) + ((seals >> 1) & 1) + ((seals >> 2) & 1)
	elif step == 41:
		count = (count & 1) + ((count >> 1) & 1)
	elif step == 62:
		if count < VANGUARD:
			text = "Wave I · Hold the gate" if L.english() else "Fala I · Broń bramy"
		else:
			text = "Wave II · Defeat the standard-bearer and escort" if L.english() else "Fala II · Pokonaj chorążego i eskortę"
	return text.trim_suffix(".") + " (%d/%d)" % [clampi(count, 0, COUNTS[step]), COUNTS[step]]

const JOURNAL := "Dziennik"
const SPEAKERS := {
	JOURNAL: "Journal", "Gracz": "You", "Głos z postumentu": "Voice from the pedestal",
	"Martwy Król": "The Dead King", "Górnik": "Miner", "Ruta i mieszkańcy": "Ruta and the villagers"
}

static func scene(step: int) -> Array:
	var result := []
	for line: Array in LINES.get(step, []):
		var who: String = line[0]
		if L.english(): who = SPEAKERS.get(who, who)
		result.append([who, line[2] if L.english() else line[1]])
	return result

# A single speaker column keeps translations aligned, including the first
# anonymous whisper and the change of name during the pedestal conversation.
const LINES := {
	0: [
		[JOURNAL, "Przy zimnym piecu kobieta trzyma pustą miskę. Przez szparę w drzwiach składu widać worki.",
			"A woman holds an empty bowl by the cold oven. Through a crack in the storeroom door, you can see sacks."],
		["Dobromir", "Woźnica miał zabrać spod młyna ostatnie żyto. Wóz był mój. Kobyła jego. Obiecałem, że ją odkupię, jak wróci z żytem.",
			"The carter went to fetch the last rye from the mill. My cart. His mare. I promised to buy her when he got back."],
		["Gracz", "Ile mam przywieźć?", "How much should I bring back?"],
		["Dobromir", "Najpierw zobacz, czy mam jeszcze od kogo kupić konia.", "First find out if there’s still a man to buy a horse from."]
	],
	1: [
		[JOURNAL, "Z każdym obrotem koła w błocie zostawał ten sam ząb. Pękła obręcz. Ślad skręca na zachód.",
			"Every turn of the wheel left the same notch in the mud. The rim broke. The track turns west."]
	],
	2: [
		[JOURNAL, "Na dnie wozu kilka ziaren żyta i biały pył. Koła ledwie wgniotły ziemię. Do młyna jechał pusty.",
			"A few grains of rye and white dust on the cart bed. The wheels barely dented the soil. The cart was empty on its way to the mill."],
		[JOURNAL, "Ktoś odciął postronki. Ślady jednego buta ciągną się ku wodzie. Druga noga zostawiała bruzdę.",
			"Someone cut the traces. A single bootprint repeats all the way to the water. The other foot dragged a furrow."]
	],
	3: [
		[JOURNAL, "Woźnica nie żyje. Na szyi ma czarne żyły. W zaciśniętej dłoni mokry kwit z pieczęcią młyna.",
			"The carter is dead. Black veins run up his neck. His fist grips a wet receipt bearing the mill’s seal."],
		["Gracz", "Dwanaście kresek. A tu, gdzie miał być odbiorca, woda rozmyła atrament.",
			"Twelve tally marks. Where the recipient’s name should be, the ink has washed away."]
	],
	4: [
		[JOURNAL, "Dobromir sięga po klucz do składu. Po chwili chowa go pod koszulę i oddaje ci kwit.",
			"Dobromir reaches for the storeroom key. He tucks it back under his shirt and hands you the receipt."],
		["Dobromir", "Ruta widziała już takie żyły. Idź do niej. I umyj ręce, zanim czegokolwiek dotkniesz.",
			"Ruta’s seen veins like that before. Go to her. And wash your hands before you touch anything."]
	],
	10: [
		["Ruta", "U nas najpierw czerniały opuszki. Potem żyły na szyi. Zobacz, co tam jedzą szczury.",
			"Here it started at the fingertips. They turned black. Then the veins in the neck. See what those rats are eating."],
		["Ruta", "I przynieś mi odrobinę mąki w tej fiolce. Korek wciśnij do końca.",
			"And bring me a little flour in this vial. Push the cork all the way in."]
	],
	12: [
		[JOURNAL, "W białej mące coś błyszczy. Czarne drobiny osiadają na dnie fiolki. Spod desek dobiegają trzy krótkie stuknięcia.",
			"Something glints in the white flour. Black flecks settle at the bottom of the vial. Three short taps come from under the boards."]
	],
	13: [
		["???", "Psst. Cofnij but.", "Psst. Move your boot."],
		["Gracz", "Gdzie jesteś?", "Where are you?"],
		["???", "Pod tobą. Dziękuję. Przez tę szparę miałem widok na świat.", "Under you. Thank you. That crack was my window on the world."],
		[JOURNAL, "Ktoś ciągnie ciężki łańcuch. Głos milknie. Na klapie wypalono koronę. Po klamce została dziura.",
			"A heavy chain scrapes across the floor. The voice falls silent. A crown is branded on the hatch. The handle is missing."]
	],
	14: [
		[JOURNAL, "Ruta odsypuje pół próbki do moździerza, resztę oddaje. Chowa drżącą dłoń pod fartuchem.",
			"Ruta tips half the sample into her mortar and returns the rest. She hides a trembling hand under her apron."],
		["Ruta", "Tym hakiem podważysz klapę. W młynie miało nikogo nie być. Jeśli pod podłogą ktoś jeszcze oddycha, wyciągnij go.",
			"Use this hook to pry the hatch open. The mill was meant to be empty. If someone down there is still breathing, get them out."],
		["Gracz", "A jeśli nie oddycha?", "What if they’re not breathing?"],
		["Ruta", "Wtedy najpierw spytaj, czego chce.", "Then ask what they want first."]
	],
	20: [
		[JOURNAL, "Na postumencie w obręczy tkwi czaszka. Stuka żuchwą o kamień.",
			"A metal band holds a skull on the pedestal. Its jaw taps against the stone."],
		["???", "O, but. Poznałbym go wszędzie.", "Oh, the boot. I’d know it anywhere."],
		["Gracz", "To ty wołałeś?", "Was that you calling?"],
		["???", "Od trzech dni. Przeważnie odpowiadają szczury. Ty jesteś pierwszy, który zszedł po schodach.",
			"For three days. Mostly it’s the rats who answer. You’re the first to come down the stairs."],
		[JOURNAL, "Jedna z pieczęci czerwienieje. Szczęka zaciska się. Kiedy znów się otwiera, głos jest obcy.",
			"One seal glows red. The jaw clamps shut. When it opens again, the voice has changed."],
		["Głos z postumentu", "Strażniku. Zamknąć zejście. Zabić intruza.", "Guardian. Seal the stairs. Kill the intruder."],
		["???", "Schyl się!", "Duck!"]
	],
	22: [
		["???", "Widzisz te rowki od obręczy? Idź za nimi. Dwie boczne pieczęcie trzymają trzecią.",
			"See the grooves leading from this band? Follow them. The two outer seals hold the third in place."]
	],
	23: [
		[JOURNAL, "Obręcz pęka. W kości nad skronią tkwi czarny okruch. Obok został odcisk pieczęci na kawałku żelaza. Słychać tylko wodę.",
			"The band snaps. A black fleck is lodged in the temple. A piece of iron still bears the seal’s imprint. Only the water makes a sound."]
	],
	24: [
		["Gracz", "Żyjesz?", "Are you alive?"],
		["???", "Nie. Ale od jakiejś chwili mogę sam zdecydować, co powiem. Chciałem sprawdzić, czy mogę też nic nie mówić.",
			"No. But for the last few moments I’ve been free to choose what I say. I wanted to see if I could say nothing at all."],
		["Gracz", "Jak cię wołali?", "What did they call you?"],
		["???", "Miałem imię. I tytuł tak długi, że dworzanie brali oddech w połowie. Na razie mów mi Kostek.",
			"I had a name. And a title so long the courtiers had to stop for breath halfway through. Call me Kostek for now."],
		["Gracz", "Po co mi gadająca czaszka?", "What use is a talking skull to me?"],
		["Kostek", "Ja wiem, co wsypali do mąki. Ty masz nogi. Spróbujmy się dogadać.",
			"I know what they put in the flour. You have legs. Let’s make a deal."]
	],
	30: [
		["Kostek", "Skąd przyszedłeś?", "Where did you come from?"],
		["Gracz", "Z osady pod dzwonnicą.", "Bell Tower Village."],
		["Kostek", "Stań. Pokaż mi ten kwit.", "Stop. Show me that receipt."],
		[JOURNAL, "Kostek liczy kreski. Za dwunastą milknie.", "Kostek counts the marks. At twelve, he goes quiet."],
		["Kostek", "Trzy dni temu wysłali tam dwanaście worków. Widziałem, jak te trupy tłukły kryształ i sypały go do mąki.",
			"Three days ago they sent twelve sacks there. I saw those corpses grind up a crystal and mix it into the flour."],
		["Kostek", "Powiedz mi, że piec był zimny, kiedy przyszedłeś.", "Tell me the oven was cold when you got there."]
	],
	31: [
		["Dobromir", "Taka sama pieczęć jak w księdze składu. Od dwóch nocy liczę te worki. Teraz ty policz.",
			"The same seal as in my store book. I’ve counted those sacks two nights running. Your turn."],
		[JOURNAL, "Dobromir zdejmuje obie kłódki.", "Dobromir undoes both padlocks."]
	],
	32: [
		["Gracz", "Cztery przy ścianie. Cztery po prawej. Trzy pod oknem. Jedenaście.",
			"Four against the wall. Four on the right. Three under the window. Eleven."],
		["Kostek", "Jednego brakuje. Sprawdź, czy pod ławą przy piecu nie został pusty worek.",
			"One missing. Look under the bench by the oven. See if they left an empty sack."]
	],
	33: [
		[JOURNAL, "Pod ławą leży pusty worek z pieczęcią młyna. W głębi pieca został zwęglony bochenek.",
			"An empty sack bearing the mill’s seal lies under the bench. A charred loaf sits at the back of the oven."],
		["Kostek", "Zabierz go do Dobromira. Niech pokaże, komu wydał chleb.",
			"Take it to Dobromir. Ask him who got the bread."]
	],
	34: [
		["Dobromir", "Warta. Ruta. Woźnica. Mały z końca ulicy… Po co ja to czytam? Każdy tu dostał. Sam kroiłem.",
			"Warta. Ruta. The carter. The little lad down the lane… Why am I reading this? Everyone got some. I sliced it myself."],
		["Gracz", "A ty?", "And you?"],
		["Dobromir", "Ktoś musiał sprawdzić, czy się dopiekł.", "Someone had to make sure it was done."],
		[JOURNAL, "Jedenaście worków zostaje pod kluczem. Zamykając skład, Dobromir rozcina dłoń o blachę zamka.",
			"Eleven sacks are locked away. As Dobromir shuts the storeroom, the lock plate cuts his hand."]
	],
	40: [
		[JOURNAL, "Szmatka jest czysta. Zsuwasz rękawicę. Palce są szare i zimne.",
			"The cloth is clean. You slide off the glove. His fingers are grey and cold."],
		["Dobromir", "Od dwóch dni nic w niej nie czuję. Jak ktoś pyta, kto pierwszy ugryzł, mówię, że ja. Żeby wiedzieli, że dałem im to samo, co sobie.",
			"It’s been numb for two days. When they ask who took the first bite, I say I did. So they know I gave them what I ate myself."],
		["Dobromir", "Weź księgę. Listek przy imieniu znaczy, że Ruta dała napar. W suszarni pusto. A tu jeszcze tyle nazwisk.",
			"Take the ledger. A leaf by a name means Ruta gave them her brew. The drying racks are empty. Look how many names are left."],
		["Dobromir", "W starym sadzie kwitną dwie kępy srebrnika. Przynieś Rucie po gałązce z każdej. Korzenie zostaw. Jutro też będą potrzebne.",
			"Two patches of silverleaf are blooming in the old orchard. Bring Ruta a sprig from each. Leave the roots. We’ll need them tomorrow."],
		["Kostek", "W tej księdze było miejsce na cenę. Widziałeś? Przy każdym nazwisku wpisał zero.",
			"There was a column for the price in that ledger. Did you see? He wrote zero beside every name."]
	],
	42: [
		[JOURNAL, "Rozlewasz napar według oznaczeń w księdze. Ruta bierze dwie porcje. Gdy unosi kubek, na szyi widać czarne żyły.",
			"You pour the brew following the marks in the ledger. Ruta takes two helpings. As she lifts the cup, you see black veins on her neck."],
		["Ruta", "Najgorsza jest godzina przed świtem. Czuję, jak coś próbuje oddychać za mnie.",
			"The hour before dawn is the worst. I can feel something trying to breathe for me."],
		["Gracz", "Kto jeszcze umie zrobić ten napar?", "Who else knows how to make this brew?"],
		[JOURNAL, "Ruta patrzy na garnek. Potem otwiera przed tobą notes.", "Ruta looks at the pot. Then she opens her notebook for you."],
		["Ruta", "Od dzisiaj już ktoś.", "As of today, someone does."],
		[JOURNAL, "Warta odbiera kubek co noc o tej samej porze. Wczoraj poprosiła też o powróz.",
			"Warta collects her cup at the same hour every night. Yesterday she also asked for rope."]
	],
	43: [
		[JOURNAL, "Warta odsuwa rękawy. Na obu nadgarstkach ma otarcia od powroza.", "Warta rolls up her sleeves. Rope burns mark both wrists."],
		["Warta", "Pierwszej nocy śniło mi się, że otwieram bramę. Obudziłam się z kluczem w zamku. Drugiej przywiązałam się do łóżka.",
			"The first night I dreamed I was opening the gate. I woke up with the key in the lock. The next night I tied myself to the bed."],
		["Gracz", "Co mówi ten głos?", "What does the voice say?"],
		["Warta", "„Otwórz”. Czasem dodaje „proszę”. Tego boję się najbardziej.",
			"“Open it.” Sometimes it adds “please”. That’s what frightens me most."],
		["Warta", "Weź klucz. Zobacz, tu jest przeciwwaga. Spróbuj opuścić kratę i podnieść ją z powrotem.",
			"Take the key. See the counterweight here? Try lowering the portcullis and raising it again."]
	],
	44: [
		[JOURNAL, "Krata opada, po chwili wraca w górę. Od strony osady widać dwa ciężkie rygle zewnętrznych wrót.",
			"The portcullis drops, then rises again. On the village side of the outer gate are two heavy bolts."],
		["Warta", "Klucz masz ty. Ale gdyby kilka osób naraz uniosło rygle od środka…",
			"You’ve got the key. But if enough people lift those bolts together from inside…"]
	],
	45: [
		[JOURNAL, "Przy każdym nazwisku ocalałego leży kartka potwierdzająca nawrót choroby. Brakuje jednej. Ruta dopisuje własne imię.",
			"Beside every survivor’s name lies a note confirming a relapse. One is missing. Ruta adds her own name."],
		["Gracz", "Wszyscy ocalali są skażeni.", "Every survivor is tainted."],
		["Kostek", "„O zmroku. Oba skrzydła”.", "“At dusk. Both gates.”"],
		["Warta", "Skąd znasz słowa, które słyszę?", "How do you know the words I’m hearing?"],
		["Kostek", "Zanim je usłyszysz, ja już czuję, jak rusza mi się szczęka. Chodźmy do kostnicy. Muszę ci coś pokazać.",
			"Before you hear them, I can already feel my jaw moving. Come to the mortuary. There’s something I need to show you."]
	],
	50: [
		[JOURNAL, "Na tarczy wartownika widnieje ta sama korona co na klapie młyna.", "The sentry’s shield bears the same crown as the mill hatch."],
		["Kostek", "Tu trzymano zapiski z królewskiego lazaretu. Szukaj szuflady z mosiężnym uchwytem w kształcie dłoni.",
			"They kept the royal infirmary records here. Find a drawer with a brass handle shaped like a hand."]
	],
	51: [
		["Gracz", "„Poleciłem zmarłemu unieść prawą rękę. Podniósł ją także chłopiec ze skraju sali. Chłopiec żyje”.",
			"“I told the dead man to raise his right hand. A boy at the far end of the ward raised his as well. The boy is alive.”"],
		["Kostek", "Przewróć stronę. Proszę.", "Turn the page. Please."],
		[JOURNAL, "Ta sama ręka napisała rozkaz zasypania wyrobiska. Z ostatniej karty zwisa nić z trzema pieczęciami. Jedna rozpadła się na pół.",
			"The same hand wrote the order to seal the mine. Three seals hang by a thread from the last page. One has snapped in half."],
		["Kostek", "Znam ten ubytek. Oczyśćmy wosk i odbijmy znak jeszcze raz. Mosiężny tłok był przytwierdzony do stołu w lazarecie.",
			"I know that gap. Let’s clean the wax and stamp it again. The brass die was bolted to the surgeon’s table at the infirmary."],
		["Gracz", "We wsi, która spłonęła?", "In the village that burned down?"],
		["Kostek", "Na wschód stąd. Trumny wozili tędy w drugą stronę. Jeśli stół przetrwał, szukaj złotego listka.", "East of here. The coffins came down this road the other way. If the table survived, look for the gold leaf."]
	],
	52: [
		[JOURNAL, "Ogrzewasz wosk nad lampką i dociskasz go do tłoka. Świeży odcisk pasuje do śladu na obręczy Kostka.",
			"You soften the wax over the lamp and press it against the die. The fresh impression fits the mark on Kostek’s band."],
		[JOURNAL, "Stół znika. Przez chwilę patrzysz na żarna z wysokości postumentu. Słychać głos.",
			"The table vanishes. For a moment you see the millstones from the pedestal. A voice speaks."],
		["Martwy Król", "Zostawić woźnicę przy życiu. Ma dojechać do osady.", "Spare the carter. He must reach the village."],
		["Kostek", "Skruszyć kryształ. Wymieszać z mąką. Dwanaście worków pod dzwonnicę.",
			"Crush the crystal. Mix it with the flour. Twelve sacks to Bell Tower Village."],
		[JOURNAL, "Obraz gaśnie. Jeszcze przez chwilę łopata skrobie o żarna.", "The vision fades. A shovel still scrapes against the millstones."],
		["Gracz", "To był twój głos.", "That was your voice."],
		["Kostek", "Pod młynem nie mogłem odmówić.", "Under the mill, I couldn’t refuse."],
		["Gracz", "A w lazarecie?", "And in the infirmary?"],
		["Kostek", "Tam mogłem.", "There I could."],
		["Kostek", "Byłem doradcą króla. Przy krysztale martwy żołnierz wymówił imię żony. Chciałem, żeby rodziny mogły się pożegnać.",
			"I was the king’s adviser. Near a crystal, a dead soldier spoke his wife’s name. I wanted families to be able to say goodbye."],
		["Kostek", "Potem kazałem zmarłemu podnieść rękę. Posłuchał. Król przysłał kolejnych. To ja prowadziłem próby.",
			"Then I told a dead man to raise his hand. He obeyed. The king sent more. I ran the trials."],
		["Kostek", "Dopiero gdy posłuchał mnie żywy chłopiec, powiedziałem dość. Król kazał mnie ściąć. Obudziłem się w obręczy.",
			"Only when a living boy obeyed me did I say enough. The king had me beheaded. I woke in that iron band."],
		["Kostek", "Poznałem go. Martwy Król rozkazuje z krypty w Kaplicy Popiołu. Kryształ w koronie zmusza skażonych do posłuszeństwa.",
			"I know that voice. The Dead King commands from the crypt in the Chapel of Ash. The crystal in his crown forces the tainted to obey."],
		["Kostek", "Musimy ostrzec Wartę.", "We have to warn Warta."]
	],
	53: [
		["Gracz", "Król każe wam otworzyć oba skrzydła. O zmroku.", "The king will order you to open both gates at dusk."],
		["Warta", "Masz klucz. Pamiętaj o kracie. Uzupełnij zapasy i daj mi znać, kiedy zaczynamy wartę.",
			"You have the key. Remember the portcullis. Stock up and tell me when you’re ready to stand watch."]
	],
	60: [
		["Warta", "Klucz masz przy sobie? Dobrze. Jeśli czegoś ci brakuje, teraz jest czas. Zaczynamy wartę?",
			"Got the key? Good. If there’s anything you need, now’s the time. Shall we start our watch?"],
		[JOURNAL, "Za bramą stoją szeregi umarłych. Żaden nie rusza naprzód. Warta zerka na klucz przy twoim pasie.",
			"Ranks of the dead stand outside the gate. Not one advances. Warta glances at the key on your belt."],
		["Kostek", "Teraz. Zaraz to powie.", "Now. She’s about to say it."],
		["Warta", "Otworzyć bramę.", "Open the gate."],
		["Dobromir", "Otworzyć bramę.", "Open the gate."],
		["Ruta i mieszkańcy", "Otworzyć bramę.", "Open the gate."],
		[JOURNAL, "Warta szuka klucza. Za jej plecami kilkanaście rąk unosi rygle. Wrota ustępują.",
			"Warta reaches for the key. Behind her, a dozen hands lift the bolts. The gates swing open."],
		["Kostek", "Krata! Przy lewym słupie!", "The portcullis! By the left post!"]
	],
	62: [
		["Kostek", "Im bliżej jest ta chorągiew, tym głośniej go słyszę!", "The closer that banner gets, the louder I hear him!"]
	],
	63: [
		[JOURNAL, "Z oprawy wypada odłamek korony. Zabierasz go. Warta chwyta korbę. Razem z mieszkańcami zatrzaskuje wrota.",
			"A shard of the crown falls from the mount. You take it. Warta grabs the crank. Together the villagers slam the gates shut."]
	],
	64: [
		["Warta", "Pamiętam wszystko. Widziałam, jak szukam tego klucza. Próbowałam ci powiedzieć, żebyś uciekał.",
			"I remember everything. I watched myself reach for that key. I was trying to tell you to run."],
		["Kostek", "Wiem.", "I know."],
		[JOURNAL, "Warta klęka, żeby spojrzeć Kostkowi w oczy.", "Warta kneels to look Kostek in the eye."],
		["Warta", "W takim razie dobrze, że jesteś z nami.", "Then I’m glad you’re with us."],
		["Kostek", "Cofają się do Kaplicy Popiołu. Król może wysłać następnego chorążego. Weź odłamek do krypty.",
			"They’re falling back to the Chapel of Ash. The king can send another standard-bearer. Take the shard to the crypt."]
	],
	70: [
		[JOURNAL, "Odłamek wsuwa się w gniazdo. Wrota ustępują. Na tarczach wypisano nazwy wsi i liczby. Obok dzwonnicy zostawiono puste miejsce.",
			"The shard slots into place. The doors open. The shields list villages and numbers. Beside the bell tower, a space is left blank."],
		["Martwy Król", "Poznaję ten głos. Mój doradca. Kiedyś obiecałeś mi, że przemówią umarli.",
			"I know that voice. My adviser. You once promised me the dead would speak."],
		["Kostek", "Myślałem, że będziemy ich słuchać.", "I thought we’d listen to them."],
		["Martwy Król", "Powtórz za mną. Na kolana.", "Repeat after me. On your knees."],
		[JOURNAL, "Kostek milczy.", "Kostek stays silent."],
		["Kostek", "Teraz. Patrz na koronę.", "Now. Watch the crown."],
		["Kostek", "„Osłonić”. Zajdź ich od tyłu!", "“Shield me.” Get behind them!"]
	],
	71: [
		["Kostek", "„Powstać”. Gdy uniesie rękę, uderz w kryształ!", "“Rise.” When he raises his hand, strike the crystal!"]
	],
	72: [
		[JOURNAL, "Martwy Król pada. Korona stacza się po schodach. Kryształ wciąż pulsuje.",
			"The Dead King falls. The crown rolls down the stairs. The crystal still pulses."]
	],
	73: [
		[JOURNAL, "Korona pęka. Wojsko króla rozsypuje się, a na trakcie milknie szczęk zbroi.",
			"The crown shatters. The king’s army crumbles. The clatter of armour dies away along the trail."],
		["Gracz", "Kostek?", "Kostek?"],
		[JOURNAL, "Cisza.", "Silence."],
		["Gracz", "Kostek.", "Kostek."],
		["Kostek", "Poczekaj chwilę.", "Wait a moment."],
		["Gracz", "Co słyszysz?", "What do you hear?"],
		["Kostek", "Wodę. Gdzieś pod nami płynie woda. Przez te wszystkie lata nie miałem pojęcia, jak tu szumi.",
			"Water. There’s water running somewhere below us. All these years, I had no idea it sounded like that."]
	],
	74: [
		[JOURNAL, "Na twój widok ktoś uderza w dzwon. Warta otwiera bramę.", "Someone spots you and rings the bell. Warta opens the gate."],
		["Warta", "Dziś sama zdecydowałam, kiedy otworzyć. Chodźcie do środka. Oboje.",
			"Today I got to choose when to open it. Come inside. Both of you."],
		[JOURNAL, "Dobromir z sąsiadami wynosi skażone worki. Ruta zmienia opatrunki. Warta odwiązuje powróz od łóżka.",
			"Dobromir and his neighbours carry out the tainted sacks. Ruta changes the dressings. Warta unties the rope from her bed."]
	],
	75: [
		[JOURNAL, "Kilka dni później. Ciemne żyły bledną. Od młyna słychać młotki. Dobromir kroi chleb z pierwszej dostawy czystego ziarna.",
			"Days later, the dark veins are fading. Hammers ring at the mill. Dobromir slices bread from the first cartload of clean grain."],
		[JOURNAL, "Nóż ześlizguje się po skórce. Kupiec patrzy na palec. Na desce zostaje czerwona kropla.",
			"The knife slips on the crust. The merchant stares at his finger. A red drop lands on the board."],
		["Ruta", "Pokaż. Zabandażuję.", "Let me see. I’ll bandage it."],
		["Dobromir", "Jeszcze chwilę. Daj mi popatrzeć.", "Just a moment. Let me look."],
		[JOURNAL, "Dobromir podaje bochen dalej i siada. Ktoś przyniósł Kostkowi podstawkę, żeby widział ponad kubkami.",
			"Dobromir passes the loaf and sits down. Someone has brought Kostek a wooden stand so he can see over the mugs."],
		["Kostek", "Pierwszy raz od lat mam miejsce przy stole. Ktoś mógłby mi tylko odsunąć cebulę?",
			"First time in years I’ve had a place at the table. Could someone just move that onion away from me?"]
	],
	76: [
		["Kostek", "Posiedzimy jeszcze chwilę czy śpimy do rana? Tylko połóż mnie tak, żebym widział ogień.",
			"Shall we sit a little longer, or sleep till dawn? Just set me down where I can see the fire."],
		[JOURNAL, "O świcie do bramy dociera ranny górnik z Wyrobiska Głuchych Żył. Ruta pomaga mu usiąść.",
			"At dawn a wounded miner reaches the gate from the Hollow Veins. Ruta helps him sit down."],
		[JOURNAL, "Z torby wyciąga kryształ większy od tego z korony. Na kamieniu jest znak z dokumentów w kostnicy.",
			"He pulls a crystal from his bag, larger than the one in the crown. It bears the mark from the mortuary records."],
		["Górnik", "Poznaje ktoś ten znak?", "Does anyone know this mark?"],
		["Kostek", "To moja pieczęć. Kazałem zamurować dolny chodnik.", "That’s my seal. I ordered the lower tunnel walled up."],
		["Górnik", "To powiedz mi, komu zostawiliście kilofy po drugiej stronie.",
			"Then tell me who you left the picks for on the other side."]
	]
}
