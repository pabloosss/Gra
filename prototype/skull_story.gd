extends RefCounted

const L := preload("res://language.gd")
const Lore := preload("res://skull_lore.gd")
const Chapter := preload("res://corruption.gd")
const Journal := preload("res://corruption_journal.gd")
const Expedition := preload("res://expedition.gd")
const Mill := preload("res://mill_layout.gd")
const Cave := preload("res://cave.gd")
const Journey := preload("res://journey.gd")
const Bag := preload("res://backpack.gd")
const Training := preload("res://training_stone.gd")

static func _t(pl: String, en: String) -> String:
	return en if L.english() else pl

static func _current(panel: Node) -> Dictionary:
	var p: Dictionary = panel.wearer
	if p.get("practice_skull",false): return {}
	if p.trakt_step >= 80 or (panel.tracked_npc == Expedition.TRACK and panel.journal_entries.has(Expedition.TRACK)):
		var expedition: Dictionary = panel.quest_entry(Expedition.TRACK)
		if expedition.status != "locked": return expedition
	if p.trakt_step >= 80: return {}
	return Journal.entry(p)

# Lines are spoken by Kostek, not copied from the journal. Each entry has
# a first clue, a follow-up and a short answer. Never sample later steps.
const CLUES := {
	30: [
		["Podejdź do schodów i pokaż mi kwit woźnicy. Chcę zobaczyć, dokąd pojechała ta mąka.",
		 "Odwróć się plecami do postumentu. Przy schodach rozłóż kwit tak, żebym widział pieczęć.",
		 "Przy schodach pokaż mi kwit woźnicy."],
		["Take me to the stairs and show me the carter’s receipt. I need to see where that flour went.",
		 "Turn your back to the pedestal. By the stairs, unfold the receipt so I can see the seal.",
		 "Show me the receipt by the stairs."]
	],
	31: [
		["Pokaż Dobromirowi kwit i próbkę mąki. Szukaj go przy stojaku z bronią. Ja będę patrzył, czy zbladnie.",
		 "W osadzie podejdź do stoiska z bronią. Poproś Dobromira, żeby porównał pieczęć na kwicie z tą w księdze składu.",
		 "Zanieś Dobromirowi kwit i próbkę mąki."],
		["Show Dobromir the receipt and flour sample. He’s by the weapon rack. I’ll watch his face.",
		 "Find the weapons stall in the village. Ask Dobromir to compare the seal on our receipt with the one in his ledger.",
		 "Take Dobromir the receipt and flour sample."]
	],
	32: [
		["Policz worki za stoiskiem Dobromira. Powinno być dwanaście. Oby choć raz kupiec się nie pomylił.",
		 "Zajrzyj do składu za Dobromirem. Przy niskim murku stoją worki z pieczęcią młyna. Policz wszystkie stosy.",
		 "Policz worki przy murku za Dobromirem."],
		["Count the sacks behind Dobromir’s stall. There should be twelve. For once I hope a merchant’s sums are right.",
		 "Look in the store behind Dobromir. Find the sacks with the mill seal by the low wall and count every stack.",
		 "Count the sacks by the wall behind Dobromir."]
	],
	33: [
		["Zajrzyj pod ławę przy piecu. Jeśli znajdziesz tam dwunasty worek, sprawdź, czy coś w nim zostało.",
		 "Od ogniska w osadzie idź na wschód. Przy wygaszonym piecu sprawdź i ławę, i samo palenisko.",
		 "Sprawdź piec i ławę na wschód od ogniska."],
		["Look under the bench by the oven. If the twelfth sack is there, see if there’s any flour left in it.",
		 "Walk east from the village fire to the cold oven. Check both the bench and the hearth inside.",
		 "Check the oven and bench east of the fire."]
	],
	34: [
		["Pokaż Dobromirowi ten spalony bochenek. Musimy wiedzieć, komu pokroił resztę.",
		 "Wróć do stoiska z bronią. Poproś Dobromira o księgę porcji i niech przeczyta nazwiska. Poczekam.",
		 "Zapytaj Dobromira, kto dostał chleb."],
		["Show Dobromir that burnt loaf. We need to know who got a slice of the rest.",
		 "Go back to the weapons stall. Ask Dobromir for the ration ledger and let him read the names. I’ll wait.",
		 "Ask Dobromir who got the bread."]
	],
	40: [
		["Opatrz Dobromirowi dłoń. Blacha przy zamku rozcięła mu skórę. Masz czystą szmatkę?",
		 "Podejdź do Dobromira przy stoisku i poproś, żeby zdjął rękawicę. Porozmawiajcie na osobności.",
		 "Opatrz dłoń Dobromira przy stoisku."],
		["Dress Dobromir’s hand. The lock plate cut him. Have you got a clean cloth?",
		 "Go to Dobromir’s stall. Ask him to take his glove off. Speak to him in private.",
		 "Tend to Dobromir’s hand at the stall."]
	],
	41: [
		["Rucie trzeba dwóch gałązek srebrnika. Skręć za bramą w prawo, w stary sad. Ja popatrzę, ty zrywaj.",
		 "Na pierwszym zakręcie odbij na wschód. Szukaj dwóch kęp przy ścieżce przez sad. Zerwij po gałązce z każdej.",
		 "Zbierz srebrnik w dwóch miejscach w sadzie."],
		["Ruta needs two sprigs of silverleaf. Take the right fork into the old orchard. I’ll look, you pick.",
		 "Turn east at the first bend. Look for two patches along the orchard path. Pick one sprig from each.",
		 "Gather silverleaf from both patches in the orchard."]
	],
	42: [
		["Zanieś Rucie zioła i pomóż jej rozlać napar. Przytrzymaj księgę, ja przeczytam nazwiska.",
		 "Przy szałasie pokaż Rucie księgę Dobromira. Listek przy nazwisku oznacza, że ta osoba dostała napar.",
		 "Pomóż Rucie rozlać napar przy szałasie."],
		["Take Ruta the herbs and help her pour the brew. Hold the ledger up and I’ll read the names.",
		 "Show Ruta the ledger at her shelter. A leaf beside a name means that person got a dose.",
		 "Help Ruta pour the brew at her shelter."]
	],
	43: [
		["Zapytaj Wartę przy bramie, po co jej był powróz. Po cichu, dobrze?",
		 "Dowódczyni stoi przy bramie osady. Powiedz jej na osobności, co Ruta zapisała o nocnych wizytach.",
		 "Spytaj Wartę przy bramie o powróz."],
		["Ask Warta at the gate what she needed that rope for. Quietly, please.",
		 "Find the captain at the village gate. Speak in private about the nightly visits in Ruta’s notes.",
		 "Ask Warta about the rope at the gate."]
	],
	44: [
		["Wypróbuj kratę przy bramie. Wolę usłyszeć ten zgrzyt teraz, póki mamy czas na drugą próbę.",
		 "Stań w osadzie twarzą do bramy. Przy lewym słupie znajdziesz przeciwwagę. Opuść kratę i podnieś ją z powrotem.",
		 "Sprawdź przeciwwagę po lewej od bramy, od strony osady."],
		["Test the portcullis at the gate. I’d rather hear it grind now, while we still have time for a second try.",
		 "Face the gate from inside the village. Use the counterweight by the left post to lower the portcullis and raise it again.",
		 "Test the weight by the left gatepost, inside the village."]
	],
	45: [
		["Chodź do ogniska w osadzie. Rozłóżmy obok siebie księgę Dobromira i kartki Ruty.",
		 "Przy ognisku sprawdź każde nazwisko z księgi porcji. Zobaczymy, kto po naparze musiał wrócić do Ruty.",
		 "Porównaj zapiski przy ognisku w osadzie."],
		["Come to the village fire. Let’s lay Dobromir’s ledger beside Ruta’s notes.",
		 "At the fire, check each name in the ration ledger. Let’s see who had to go back to Ruta after taking the brew.",
		 "Compare the records at the village fire."]
	],
	50: [
		["Za młynem skręć na cmentarz. Pokonaj jednego z wartowników przy kostnicy. Reszcie dajmy poleżeć.",
		 "Za Spalonym Młynem trzymaj się zachodniej drogi. Przy grobach wypatruj królewskiego wartownika z tarczą. Wystarczy, że pokonasz jednego.",
		 "Pokonaj wartownika na cmentarzu za młynem."],
		["Past the mill, turn into the cemetery. Take down one sentry by the mortuary. Let the others rest.",
		 "Take the western road past the burnt mill. Look for a royal sentry with a shield among the graves. One will do.",
		 "Defeat a sentry in the cemetery beyond the mill."]
	],
	51: [
		["W kostnicy poszukaj mosiężnej dłoni. To uchwyt szuflady z zapiskami. Skąd ja to wiem…?",
		 "Idź między grobami do kraty kostnicy. Pociągnij za uchwyt w kształcie dłoni i przeczytaj, co zostało z notatek.",
		 "Otwórz szufladę z mosiężną dłonią w kostnicy."],
		["Look for a brass hand at the mortuary. It opens the drawer with the notes. How do I know that…?",
		 "Go between the graves to the mortuary grate. Pull the hand-shaped handle and read what’s left of the notes.",
		 "Open the drawer with the brass hand at the mortuary."]
	],
	52: [
		["Wosk pękł. Zanieś go do lazaretu w Wypalonej wsi. Sprawdźmy, czy znak z matrycy pasuje do mojej obręczy.",
		 "Z cmentarza idź ścieżką na wschód. Na stole przy ruinach lazaretu poszukaj mosiężnej matrycy. Przyłóż do niej pieczęć.",
		 "Sprawdź pieczęć w lazarecie w Wypalonej wsi."],
		["The wax split. Take it to the infirmary in the burnt hamlet. Let’s see whether the die matches my band.",
		 "Follow the east path out of the cemetery. Find the brass die on the infirmary table by the ruins. Match the seal against it.",
		 "Check the seal at the infirmary in the burnt hamlet."]
	],
	53: [
		["Ostrzeż Wartę przy bramie osady. Powiedz jej, co zrobiłem. Wszystko.",
		 "Wróć z lazaretu do osady. Możesz użyć kamienia wsi. Warta musi wiedzieć, że król może rozkazać ludziom otworzyć bramę.",
		 "Ostrzeż Wartę przy bramie osady."],
		["Warn Warta at the village gate. Tell her what I did. All of it.",
		 "Return to the village from the infirmary. You can use the hamlet waystone. Warta needs to know the king can order her people to open the gate.",
		 "Warn Warta at the village gate."]
	],
	60: [
		["Kiedy zechcesz zacząć obronę, powiedz Warcie przy bramie, że już czas. Ja będę nasłuchiwał.",
		 "Uzupełnij zapasy w osadzie. Podejdź do Warty przy bramie i zgłoś gotowość dopiero wtedy, gdy chcesz walczyć.",
		 "Zgłoś Warcie gotowość przy bramie."],
		["Tell Warta at the gate when you’re ready to stand watch. I’ll listen for him.",
		 "Stock up in the village. Speak to Warta at the gate and tell her you’re ready only when you want the fight to begin.",
		 "Tell Warta at the gate you’re ready."]
	],
	61: [
		["Opuść kratę! Przeciwwaga przy lewym słupie, jak na próbie!",
		 "Od strony osady stań przy lewym słupie bramy. Pociągnij za przeciwwagę, żeby spuścić wewnętrzną kratę!",
		 "Lewy słup bramy! Opuść kratę!"],
		["Drop the portcullis! Counterweight by the left post, just like we practised!",
		 "From inside the village, go to the left gatepost. Pull the counterweight to drop the inner portcullis!",
		 "Left gatepost! Drop the portcullis!"]
	],
	62: [
		["Dwóch przy kracie! Za nimi idzie chorąży z obstawą. Oszczędź ludzi, też słyszą ten rozkaz!",
		 "Przepuść pierwszych dwóch przez przewężenie i odetnij im drogę do osady. Potem uważaj na trójkę ze sztandarem.",
		 "Odeprzyj dwie fale nieumarłych przed bramą."],
		["Two at the gate! The standard-bearer and his escort are behind them. Spare the villagers, they hear the order too!",
		 "Let the first two through the narrow gap and cut them off. Watch for the three behind the banner.",
		 "Repel both waves of undead at the gate."]
	],
	63: [
		["Złam drzewce sztandaru przed bramą. Im bliżej tej chorągwi, tym głośniej go słyszę!",
		 "Stań przed wrotami osady. Złam drzewce chorągwi na wprost i zabierz odłamek z oprawy.",
		 "Złam sztandar przed bramą i zabierz odłamek."],
		["Break the standard outside the gate. The closer we get to that banner, the louder he gets!",
		 "Go outside the village gate. Snap the banner pole straight ahead and take the shard from its mount.",
		 "Snap the standard outside the gate and take the shard."]
	],
	64: [
		["Wróć do Warty przy bramie. Chcę, żeby najpierw usłyszała czyjś własny głos.",
		 "Od złamanego sztandaru wróć za wrota i porozmawiaj z Wartą. Powiedz jej, co było w oprawie.",
		 "Porozmawiaj z Wartą po obronie bramy."],
		["Go back to Warta at the gate. Let her hear someone speaking of their own free will.",
		 "Go back through the gate from the broken standard. Tell Warta what was inside the mount.",
		 "Speak to Warta after the siege."]
	],
	70: [
		["Ruszaj do Kaplicy Popiołu. Odłamek ze sztandaru powinien pasować do pieczęci na wrotach krypty.",
		 "Przed kaplicą zatrzymaj się przy zamkniętych wrotach na trakcie. Włóż odłamek w puste gniazdo królewskiej pieczęci.",
		 "Otwórz kryptę przed kaplicą odłamkiem ze sztandaru."],
		["Head for the Chapel of Ash. The shard from the standard should fit the seal on the crypt doors.",
		 "Stop at the sealed doors on the path to the chapel. Fit the shard into the empty socket in the royal seal.",
		 "Open the crypt by the chapel with the banner shard."]
	],
	71: [
		["Dwóch strażników pod kaplicą. Zajdź ich od tyłu, gdy podniosą tarcze.",
		 "Przy krypcie słuchaj rozkazu „Osłonić”. Obejdź strażników albo poczekaj, aż opuszczą tarcze. Wtedy uderz.",
		 "Przy krypcie zajdź obu strażników od tyłu."],
		["Two guards at the chapel. Get behind them when they raise their shields.",
		 "Listen for “Shield me” by the crypt. Circle the guards or wait until they lower their shields, then strike.",
		 "Flank both guards at the crypt."]
	],
	72: [
		["Patrz na koronę króla pod kaplicą. Kiedy rozbłyśnie, uderz! Ja przypilnuję, żebyś usłyszał rozkaz.",
		 "Gdy król zawoła „Powstać”, traf go od razu. Przerwiesz wskrzeszanie i przez chwilę będzie bezbronny.",
		 "Zabij króla przy kaplicy. Uderz, gdy korona błyśnie."],
		["Watch the king’s crown at the chapel. Strike when it flares! I’ll make sure you hear the order.",
		 "When the king calls “Rise”, hit him straight away. It’ll interrupt the resurrection and leave him stunned for a moment.",
		 "Kill the king at the chapel. Strike when the crown flares."]
	],
	73: [
		["Rozbij koronę. Spadła pod dzwon przy kaplicy. Dopóki ten kryształ pulsuje, słyszę go.",
		 "Podejdź pod dzwon przy Kaplicy Popiołu. Podnieś koronę ze schodów i roztrzaskaj kryształ.",
		 "Rozbij koronę pod dzwonem przy kaplicy."],
		["Shatter the crown. It fell beneath the bell at the chapel. I can still hear him while that crystal pulses.",
		 "Go to the bell at the Chapel of Ash. Pick up the crown on the steps and smash the crystal.",
		 "Shatter the crown under the chapel bell."]
	],
	74: [
		["Wróć do Warty przy bramie po nagrodę. Tym razem usłyszymy, co ona ma do powiedzenia.",
		 "Idź z kaplicy do osady. Zostaw w plecaku jedno miejsce na amulet i porozmawiaj z Wartą przy bramie.",
		 "Odbierz nagrodę u Warty przy bramie."],
		["Return to Warta at the gate for your reward. This time we’ll hear what she has to say.",
		 "Go back to the village from the chapel. Keep one slot free for the amulet and speak to Warta at the gate.",
		 "Claim your reward from Warta at the gate."]
	],
	75: [
		["Chodź na ucztę przy ognisku w osadzie. Słyszysz? Warta powiedziała „oboje”.",
		 "Wróć na rynek i usiądź przy ogniu z resztą osady. Postaw mnie tak, żebym widział ponad kubkami.",
		 "Usiądź z nami przy ognisku w osadzie."],
		["Come to the feast by the village fire. Did you hear that? Warta said “both of you.”",
		 "Join the others by the fire in the village square. Set me up high enough to see over the mugs.",
		 "Join us at the village fire."]
	],
	76: [
		["Prześpij się przy ognisku w osadzie. Ja wezmę pierwszą wartę. Drugą też, skoro już siedzę.",
		 "Załatw w osadzie, co jeszcze chcesz. Kiedy przy ogniu ułożysz się do snu, obudzisz się rano.",
		 "Odpocznij do rana przy ognisku."],
		["Sleep by the village fire. I’ll take first watch. Second too, since I’m sitting up anyway.",
		 "Finish your errands while we’re in town. When you settle down by the fire, you’ll sleep until morning.",
		 "Sleep until morning by the fire."]
	],
	80: [
		["Zapytaj Wartę przy bramie o wyrobisko. Tym razem sam cię proszę, zabierz mnie w góry.",
		 "W osadzie wybierz u Warty wyprawę do Głuchych Żył i przyjmij zlecenie. Potem ruszymy za młyn, do wejścia z latarnią.",
		 "Przyjmij u Warty wyprawę do wyrobiska."],
		["Ask Warta at the gate about the mine. This time I’m asking you to take me into the mountains.",
		 "Take the Hollow Veins contract from Warta at the village gate. Then we’ll go past the mill to the lantern at the entrance.",
		 "Accept the mine contract from Warta."]
	],
}

static func help(panel: Node, detail := 0) -> String:
	var p: Dictionary = panel.wearer
	var step: int = p.get("trakt_step",0)
	if not CLUES.has(step): return ""
	var pos: Vector2 = p.p
	if p.get("practice_skull",false):
		return _training(pos,detail)
	if step == 30 and not Mill.inside(pos):
		if detail == 2: return _t("Pokaż mi kwit woźnicy.","Show me the carter’s receipt.")
		if detail == 1: return _t("Rozłóż przy mnie kwit z dłoni woźnicy. Zobaczmy, co jeszcze widać pod tą mokrą pieczęcią.",
			"Unfold the receipt from the carter’s hand. Let’s see what I can read beneath that damp seal.")
		return _t("Pokaż mi kwit woźnicy. Chcę obejrzeć pieczęć.","Show me the carter’s receipt. I need to see the seal.")
	if Mill.inside(pos) and step > 30:
		if step > 31: return _t("Schodami na górę. To, czego szukamy, jest poza młynem.","Take the stairs up. What we need is outside the mill.")
		if detail == 2: return _t("Wyjdź z piwnicy po schodach.","Take the stairs out of the cellar.")
		if detail == 1: return _t("Schody są naprzeciw postumentu. Wyjdź nimi pod młyn, potem wróć do osady.","The stairs face the pedestal. Take them out to the mill, then return to the village.")
		return _t("Najpierw po schodach na górę. Potem zaniesiemy kwit Dobromirowi do osady.","Up the stairs first. Then we’ll take the receipt to Dobromir in the village.")
	var line := ""
	if step >= 80 or (panel.tracked_npc == Expedition.TRACK and panel.journal_entries.has(Expedition.TRACK)):
		line = _mine(p,detail)
	elif Cave.inside(pos):
		line = _t("Wyjdź z wyrobiska przy torach. Nasz trop prowadzi na powierzchnię.","Leave the mine by the tracks. Our trail leads above ground.")
	else:
		line = _local(panel,step,detail)
	if not line.is_empty(): return line
	return CLUES[step][int(L.english())][clampi(detail,0,2)]

static func _training(pos: Vector2, detail: int) -> String:
	var station := Training.nearby(pos)
	if station.is_empty():
		if detail == 2: return _t("Na polanie przywołaj wroga przy kamieniu.","Summon an enemy at a stone in the clearing.")
		if detail == 1:
			return _t("Podejdź do kamienia na północnym wschodzie polany. Przywołaj jednego szczura i spróbuj uderzyć, zanim cię ugryzie.",
				"Go to the stone in the northeast corner of the clearing. Summon a single rat and try to hit it before it bites.")
		return _t("Na polanie wybierz kamień z jednym szczurem. Tylko proszę, nie ćwicz na mnie rzutu do celu.",
			"Try the single rat stone in the clearing. Just promise you won’t use me for target practice.")
	var prompt := L.t(station.prompt) + "."
	if detail == 2: return prompt
	if detail == 0:
		return prompt + _t(" Ten kamień zadziała od razu. Ja wolę oglądać z torby.",
			" This stone works instantly. I’d rather watch from the bag.")
	if station.foes.size() > 1:
		return _t("Przy tym kamieniu przyjdzie ich kilku. Ustąp o krok, aż pierwszy oderwie się od reszty. Wtedy uderz.",
			"This stone summons a group. Back off until the first one breaks away, then strike.")
	match station.foes[0]:
		"warden":
			return _t("Dzwonnik uderza dookoła. Przy zamachu odskocz daleko, potem wróć i oddaj.",
				"The Bellkeeper strikes all around him. Step well clear as he winds up, then strike back.")
		"orc_archer","orc_mage":
			return _t("Przywołaj orka i zejdź z linii strzału, gdy zacznie mierzyć. Spróbuj podejść, zanim znów wyceluje.",
				"Summon the orc. Sidestep as he takes aim, then close in before his next shot.")
		"zombie":
			return _t("Popielnik ma długie łapy. Cofnij się przy zamachu. Jak chybi, masz czas na mocny cios.",
				"The Ash Walker’s arms are longer than they look. Back off as it swings, then charge a heavy blow.")
		"rat":
			return _t("Ze szczurem ćwicz krótki cios i odskok. Im bliżej stoisz, tym bardziej smakują mu twoje kostki.",
				"Practise a quick hit and a step back with the rat. Stay close and it’ll get a taste for your ankles.")
	return _t("Poczekaj na zamach i zajdź go od tyłu. Zobaczysz, że nie zdąży się obrócić.",
		"Wait for the wind-up, then slip behind him. You’ll see he can’t turn mid-swing.")

# When the quest prop is already in reach, point to the thing in front of us.
const AT_SITE := {
	32:["Tutaj, pod murkiem. Policz worki w każdym stosie. Ja policzę jeszcze raz dla pewności.",
		"Here by the low wall. Count the sacks in each stack. I’ll count again to be sure."],
	33:["Zajrzyj pod tę ławę. Potem przyświeć mi w głębi pieca. Oby był pusty.",
		"Look under this bench. Then give me some light at the back of the oven. I hope it’s empty."],
	41:["Zerwij tu gałązkę srebrnika dla Ruty. Kiedyś poznałbym go po zapachu.",
		"Pick a sprig of silverleaf here for Ruta. I could’ve picked it out by smell… once."],
	44:["Pociągnij za tę przeciwwagę przy słupie. Posłuchaj, czy krata o coś nie haczy.",
		"Pull this counterweight by the post. Listen for the portcullis catching on something."],
	51:["Widzisz tę mosiężną dłoń przy kracie? Pociągnij za nią. Chcę zobaczyć pismo na tych kartkach.",
		"See the brass hand by the grate? Pull it. I need to see the handwriting on those pages."],
	52:["Przyłóż pieczęć do śladu na mojej obręczy. Zaczekaj… Już. Jestem gotów.",
		"Press the seal to the mark on my band. Wait… All right. I’m ready."],
	61:["Pociągnij za przeciwwagę! Opuść kratę, już!",
		"Pull the counterweight! Drop the portcullis, now!"],
	63:["Złam to drzewce! Przy samym sztandarze ledwie słyszę własny głos!",
		"Snap that pole! This close to the standard I can barely hear my own voice!"],
	70:["Wsuń odłamek w gniazdo na wrotach. Cokolwiek za nimi usłyszysz, pozwól mi odpowiedzieć.",
		"Fit the shard into the socket on the doors. Whatever you hear beyond them, let me answer."],
	73:["Rozbij kryształ w koronie. Tu, na schodach. Proszę.",
		"Smash the crystal in the crown. Here on the steps. Please."],
}

static func _local(panel: Node, step: int, detail: int) -> String:
	var p: Dictionary = panel.wearer
	if detail == 0 and AT_SITE.has(step) and p.p.distance_to(Chapter.Sites.target(step,p.p,p.get("count",0))) <= Chapter.REACH:
		return AT_SITE[step][int(L.english())]
	match step:
		31:
			var game := panel.get_parent()
			if game and game.get("nearby_site") == "Kupiec":
				if detail == 2: return _t("Pokaż Dobromirowi kwit i próbkę.","Show Dobromir the receipt and sample.")
				if detail == 1: return _t("Niech Dobromir sprawdzi pieczęć na kwicie w swojej księdze. To on ma klucze do składu.",
					"Have Dobromir check the seal on the receipt against his ledger. He’s got the store keys.")
				return _t("Dobromir jest tuż obok. Pokaż mu kwit i mąkę. Zobaczymy, czy pozna pieczęć.",
					"Dobromir’s right here. Show him the receipt and flour. Let’s see if he knows the seal.")
		50:
			var area := Journey.region(p.p)
			if area == "Cmentarz przy rozstajach":
				if detail == 2: return _t("Pokonaj wartownika. Uderz po jego zamachu.","Defeat a sentry. Strike after he swings.")
				if detail == 1: return _t("Na cmentarzu wystarczy jeden królewski wartownik. Wywab go spomiędzy grobów i cofnij się, gdy uniesie miecz. Po ciosie jest twój.",
					"One royal sentry in the cemetery will do. Lure him out from the graves and step back as he raises his sword. He’s yours after the swing.")
				return _t("Pokonaj jednego wartownika przy kostnicy. Kiedy uniesie miecz, cofnij się. Niech najpierw trafi w powietrze.",
					"Take down a sentry by the mortuary. Step back when he raises his sword. Let him hit thin air first.")
			if area == "Wypalona wieś" or area == "Kaplica Popiołu":
				if detail == 2: return _t("Pokonaj wartownika na cmentarzu na zachód od wsi.","Defeat a sentry in the cemetery west of the hamlet.")
				if detail == 1: return _t("Od kaplicy wróć w stronę młyna. Na zachód od wypalonej wsi leży cmentarz. Tam trzeba pokonać królewskiego wartownika.",
					"Follow the road from the chapel towards the mill. The cemetery lies west of the burnt hamlet. Defeat a royal sentry there.")
				return _t("Szukamy kostnicy na cmentarzu na zachód od wypalonej wsi. Musimy pokonać jednego z wartowników.",
					"We need the mortuary in the cemetery west of the burnt hamlet. We’ll have to defeat one of the sentries.")
		60:
			if p.get("potions",1) == 0 and detail != 2:
				if detail == 1: return _t("Dobromir sprzedaje mikstury przy stojaku z bronią. Po zakupy idź teraz, zanim zgłosisz Warcie gotowość do obrony.",
					"Dobromir sells potions by the weapon rack. Go now, before you tell Warta you’re ready to stand watch.")
				return _t("Zanim zgłosisz Warcie gotowość przy bramie, kup miksturę u Dobromira. Ani kropli nam nie zostało.",
					"Buy a potion from Dobromir before you report to Warta at the gate. We’re all out.")
		62:
			match p.get("count",0):
				1: return _t("Jeszcze jeden przy kracie. Potem nadciągnie chorąży z obstawą.","One more at the gate. Then the standard-bearer and his escort.")
				2: return _t("Druga fala! Trzech pod sztandarem. Cofnij się pod kratę, żeby cię nie obeszli.","Second wave! Three by the banner. Fall back to the gate so they can’t flank you.")
				3: return _t("Jeszcze dwóch przed bramą!","Two more outside the gate!")
				4: return _t("Przed bramą został jeden. Pokonaj go, zanim znów usłyszą rozkaz!","One left outside the gate. Bring him down before they hear another order!")
		41:
			if p.get("count",0) == 1: return _t("Jedna gałązka jest. Po drugą idź w głąb sadu na północny wschód.","One sprig in hand. Look deeper in the orchard to the northeast for the other.")
			if p.get("count",0) == 2: return _t("Brakuje nam jednej gałązki. Wróć ścieżką ku osadzie do pierwszej kępy.","We need one more sprig. Follow the path back towards the village to the first patch.")
		71:
			if p.get("count",0) == 1:
				if detail == 2: return _t("Obejdź ostatniego strażnika przy krypcie.","Flank the last guard at the crypt.")
				if detail == 1: return _t("Został jeden strażnik krypty. Gdy zasłoni się tarczą, uderz od tyłu albo zaczekaj, aż ją opuści.",
					"One crypt guard left. Strike from behind when he raises his shield or wait for him to lower it.")
				return _t("Ostatni strażnik przy krypcie. Zajdź go od tyłu. Te tarcze zawsze były za ciężkie.",
					"Last guard at the crypt. Get behind him. Those shields were always too heavy.")
		74:
			if "bellheart" not in p.get("owned",[]) and Bag.first_free(p.get("bag",{})).is_empty():
				if detail == 2: return _t("Zwolnij miejsce na amulet od Warty.","Make room for Warta’s amulet.")
				if detail == 1: return _t("Odłóż coś do kufra obok Ruty albo sprzedaj u Dobromira. Potem odbierz amulet od Warty przy bramie.",
					"Stash something by Ruta’s stall or sell it to Dobromir. Then collect your amulet from Warta at the gate.")
				return _t("Plecak pełny. Zwolnij jedno miejsce na amulet, zanim wrócimy do Warty przy bramie.",
					"Your bag’s full. Free a slot for the amulet before we go back to Warta at the gate.")
	return ""

static func _mine(p: Dictionary, detail: int) -> String:
	var contract: Dictionary = p.get("expedition",{})
	var below := Cave.inside(p.p)
	var depth: int = contract.get("clears",0)
	match contract.get("state","idle"):
		"ready":
			if below:
				if detail == 2: return _t("Wyjdź przy torach i wróć do Warty.","Leave by the tracks and return to Warta.")
				if detail == 1 and Expedition.sample_available(contract,p.get("cave_run_id","")):
					return _t("Przed wyjściem możesz zabrać próbkę rudy z żyły w ostatniej komorze. Potem idź wzdłuż torów do wyjścia i wróć do Warty.",
						"Before leaving, you can take an ore sample from the vein in the last chamber. Follow the tracks out and return to Warta.")
				if detail == 1: return _t("Idź za torami z powrotem do wejścia. Po wyjściu miń młyn i wróć do Warty przy bramie osady.",
					"Follow the tracks back to the entrance. Once outside, go past the mill and report to Warta at the village gate.")
				return _t("Wyrobisko czyste. Wróć po torach do wyjścia. Warta przy bramie winna ci zapłatę.",
					"Mine’s clear. Follow the tracks out. Warta owes you a reward at the village gate.")
			if detail == 2: return _t("Odbierz zapłatę u Warty przy bramie.","Collect your pay from Warta at the gate.")
			if detail == 1 and depth > 0: return _t("Wróć do osady i zwolnij miejsce w plecaku. U Warty przy bramie odbierz nagrodę za wyrobisko.",
				"Go back to the village and make room in your bag. Collect the mine reward from Warta at the gate.")
			if detail == 1: return _t("Wróć do osady i porozmawiaj z Wartą przy bramie. Za oczyszczenie obu odnóg należy ci się zapłata.",
				"Go back to the village and talk to Warta at the gate. She owes you for clearing both branches.")
			return _t("Idź po zapłatę do Warty przy bramie osady. Ty liczysz monety, ja przypilnuję, żebyś nie wrócił pod ziemię bez odpoczynku.",
				"Collect your pay from Warta at the gate. You count the coins, I’ll see that you rest before heading back underground.")
		"active":
			if not below:
				if detail == 2: return _t("Zejdź do wyrobiska za młynem.","Enter the mine past the mill.")
				if detail == 1: return _t("Minij Spalony Młyn i poszukaj na rozstajach skalnego wejścia z latarnią. Tamtędy zejdziesz do wyrobiska.",
					"Go past the burnt mill. Look for a lantern by a rocky entrance at the crossroads. That’s our way into the mine.")
				return _t("Za młynem na rozstajach wypatruj latarni. Tam schodzimy do wyrobiska. Ty pierwszy, z oczywistych powodów.",
					"Look for the lantern at the crossroads past the mill. That’s the way down into the mine. You first, for obvious reasons.")
			# Joining another party counts when its depth meets the contract.
			if p.get("cave_tier",0) < Expedition.depth(contract):
				if detail == 2: return _t("Za płytko. Wyjdź przy torach.","Too shallow. Leave by the tracks.")
				if detail == 1: return _t("Warta płaci za głębię %d. Ta drużyna walczy płycej. Przy torach wróć na powierzchnię i poczekaj na swoją kolej.",
					"Warta’s paying for depth %d. This party hasn’t gone deep enough. Leave by the tracks and wait your turn.") % Expedition.depth(contract)
				return _t("To płytsza wyprawa. Wróć do wyjścia przy torach i zaczekaj, aż zwolni się wyrobisko.",
					"This expedition is too shallow. Return to the exit by the tracks and wait for the mine to empty.")
			if detail == 1 and p.get("cave_tier",0) >= 3:
				return _t("Sprawdź obie odnogi za torami. Przy błękitnej żyle wybiegnij z kręgu, zanim Nadzorca uderzy.",
					"Check both branches beyond the rails. At the blue vein, leave the circle before the Overseer strikes.")
			if detail == 1: return _t("Za torami chodnik się rozwidla. Zajrzyj do obu odnóg i sprawdź na mapie, gdzie jeszcze coś się rusza.",
				"The tunnel forks beyond the tracks. Check both branches. Your map shows where there’s still movement.")
			var left: int = p.get("cave_remaining",-1)
			if detail == 2:
				if left == 1: return _t("Pokonaj ostatniego wroga.","Kill the last enemy.")
				if left > 1: return _t("Wrogów w wyrobisku zostało %d.","%d enemies left in the mine.") % left
				return _t("Oczyść obie odnogi.","Clear both branches.")
			if left == 1: return _t("Został jeden wróg. Sprawdź obie odnogi wyrobiska.","One enemy left. Check both branches of the mine.")
			if left > 1: return _t("W wyrobisku zostało ich %d. Oczyść obie odnogi za torami.","%d left in the mine. Clear both branches past the tracks.") % left
			return _t("Oczyść obie odnogi wyrobiska za torami.","Clear both branches of the mine past the tracks.")
	if below:
		if detail == 2: return _t("Wyjdź przy torach i zapytaj Wartę o zlecenie.","Leave by the tracks and ask Warta for a contract.")
		if detail == 1: return _t("Idź wzdłuż torów do wyjścia. Wróć przez młyn do osady i przyjmij zlecenie u Warty, zanim tu znów zejdziesz.",
			"Follow the tracks out. Go past the mill to the village and accept Warta’s contract before you come down again.")
		return _t("Wyjdź przy torach i przyjmij zlecenie u Warty przy bramie. Wolę, żeby ci za to płacili.",
			"Leave by the tracks and take Warta’s contract at the gate. I’d like you to get paid for this.")
	if depth > 0:
		if detail == 1: return _t("Poproś Wartę przy bramie o zlecenie na głębię %d. Gdy je przyjmiesz, wrócimy do wejścia z latarnią za młynem.",
			"Ask Warta at the gate for the depth %d contract. Once you’ve accepted it, return to the lantern past the mill.") % Expedition.depth(contract)
		if detail == 2: return _t("U Warty przyjmij próbę głębi %d.","Take Warta’s depth %d trial.") % Expedition.depth(contract)
		return _t("Przy bramie zapytaj Wartę o próbę głębi %d. Ciekaw jestem, dokąd jeszcze prowadzą te tory.",
			"Ask Warta at the gate for the depth %d trial. I wonder how far those rails go.") % Expedition.depth(contract)
	return ""

static func reward(panel: Node) -> String:
	var tile := _current(panel)
	if tile.is_empty() or tile.get("reward","").is_empty():
		return _t("Nikt nam za to nie obiecywał zapłaty.","Nobody promised us payment for that.")
	return tile.title + " · " + tile.reward

# Greetings are specific to a moment in the plot. A story about the world
# must never send a player back to a task they already finished.
static func tales(panel: Node) -> Array[String]:
	var p: Dictionary = panel.wearer
	var lines: Array[String] = []
	if p.get("practice_skull",false):
		lines.append(_t("Na tej polanie możesz wybrać sobie przeciwnika. Na Trakcie to przeważnie on wybiera ciebie.",
			"Here you get to choose your opponent. On the trail they usually choose you."))
	else:
		if p.trakt_step >= 76:
			lines.append(_t("Od uczty myślę o tej jednej kropli krwi na palcu Dobromira. Ileż to trzeba przeżyć, żeby ucieszyć się ze skaleczenia.",
				"I keep thinking of that drop of blood on Dobromir’s finger at supper. Imagine living through enough to be glad of a cut."))
		if p.trakt_step >= 44:
			lines.append(_t("Warta oddała ci klucz do bramy. Spróbuj sobie wyobrazić strażnika, który boi się własnych rąk.",
				"Warta gave you the gate key. Imagine a guard who fears her own hands."))
		if p.trakt_step >= 41:
			lines.append(_t("Dobromir zaznaczał w księdze listkiem każdego, kto dostał napar. Zawsze uważałem, że o ludziach najwięcej mówią dopiski na marginesie.",
				"Dobromir drew a leaf beside each person given the brew. I’ve always thought the margins tell you most about a man."))
		lines.append(_t("Pod deskami młyna najpierw słyszałem kroki, potem zobaczyłem but. Gdybyś wtedy poszedł dalej, wciąż bym tam leżał.",
			"I heard footsteps through the mill floor. Then I saw a boot. If you’d walked on, I’d still be there."))
	lines.append(_t("Na rozstajach jedna droga prowadzi na cmentarz, druga do spalonej wsi. Piękny wybór na spacer we dwoje.",
		"At the crossroads one path leads to the cemetery, the other to the burnt village. Delightful choices for a stroll together."))
	lines.append(_t("Zauważ, co stoi pośrodku osady. Ognisko. Przy ogniu od razu widać, kto nie wrócił na noc.",
		"Look at the middle of the village. A fire. One look around it tells you who didn’t come home for the night."))
	lines.append(_t("Najgorsze w cmentarzu są te wszystkie daty. Kiedyś znałem własną. Dziś wolę obchodzić dzień, w którym mnie podniosłeś.",
		"The worst thing about a cemetery is all those dates. I used to know my own. Now I celebrate the day you picked me up."))
	return lines
