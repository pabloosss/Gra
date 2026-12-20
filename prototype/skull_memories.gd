extends RefCounted

## docs/fabula/kostek.md. Positive evidence comes exclusively from confirmed
## per-character scenes. Old quest counters, locations and chat never grant it.
const L := preload("res://language.gd")
const Words := preload("res://skull_words.gd")
# First *completed* checkpoint in the Act I server snapshot. Older saves
# have no trakt_step. Never translate old quest indices to new memories.
const AFTER := {"freed":30,"receipt":31,"store":33,"oven":34,"portions":40,
	"dobromir":41,"ruta":43,"warta":44,"notes":50,"confession":53,
	"siege":64,"crown":74,"miner":80}
const SCENES := {
	"freed":["Pod żarnami były trzy pieczęcie. Przez nie mówiłem, co mi kazano. Pomiędzy rozkazami czasem udawało mi się szepnąć coś własnego.","There were three seals under the millstones. They forced me to speak. Between orders I could sometimes whisper a word of my own."],
	"receipt":["Pamiętasz kwit? Nieumarli zmieszali czarny kryształ z mąką. Dwanaście worków pojechało pod dzwonnicę.","Remember the receipt? The dead mixed black crystal into the flour. Twelve sacks went to the settlement."],
	"store":["Cztery pod ścianą, cztery po prawej, trzy pod oknem. Jedenaście worków. Na kwicie było dwanaście.","Four at the back, four to the right, three by the window. Eleven sacks. The receipt said twelve."],
	"oven":["Pod ławą leżał pusty worek. Pieczęć młyna, w piecu zwęglony bochen. Już wiem, gdzie trafiła brakująca mąka.","An empty sack under the bench, the mill seal, a charred loaf in the oven. Now we know where the missing flour went."],
	"portions":["Dobromir przestał czytać nazwiska. Cała osada dostała po kromce. Ty przybyłeś później.","Dobromir stopped reading names. Everyone in the settlement had a slice. You arrived later."],
	"dobromir":["Rana na dłoni Dobromira nie krwawi. Chleb rozdał za darmo. Widziałeś te zera przy nazwiskach?","Dobromir’s wounded hand doesn’t bleed. He gave the bread away. Did you see those zeros beside the names?"],
	"ruta":["U Ruty gorączka wraca. Srebrnik kupuje jej trochę czasu. A ona ten czas poświęca innym.","Ruta’s fever keeps returning. Silverleaf buys her some time. She spends it on others."],
	"warta":["Warta słyszy przez sen rozkaz otwarcia bramy. Dlatego oddała ci klucz. Pilnuj go.","Warta hears an order to open the gate in her sleep. That’s why she gave you the key. Guard it."],
	"notes":["Przy ogniu porównaliśmy zapiski. Wszyscy, którzy jedli chleb, są skażeni. Pomiędzy rozkazami wciąż są sobą.","We compared notes at the fire. Everyone who ate the bread is tainted. Between orders they’re still themselves."],
	"confession":["Doradzałem królowi. Badałem kryształ w lazarecie, aż żywy chłopiec wykonał rozkaz dla zmarłego. Sprzeciwiłem się za późno. Król kazał mnie ściąć.","I advised the king. I studied the crystal until a living boy followed an order meant for a corpse. I objected too late. The king had me beheaded."],
	"siege":["Kiedy pękł znak na sztandarze, Warta sama złapała korbę. Przez cały czas widziała, co robi jej ręka.","When the sign on the banner shattered, Warta grabbed the crank. She had watched her hand the entire time."],
	"crown":["Król zginął. Korona pękła i rozkazy ucichły. Słyszysz mnie? Dobrze. Teraz już tylko mnie.","The king is dead. The crown broke and the orders stopped. Can you hear me? Good. Just me now."],
	"miner":["Poznaję znak, który przyniósł górnik. Kazałem zamurować dolny chodnik. Zabierz mnie w góry. Muszę zobaczyć, co odsłonili.","I know the miner’s mark. I ordered the lower gallery sealed. Take me to the mountains. I need to see what they uncovered."]
}

static func knows(p: Dictionary, scene: String) -> bool:
	return AFTER.has(scene) and p.get("trakt_step",0) >= AFTER[scene]

static func _t(pl: String, en: String) -> String:
	return en if L.english() else pl

static func known(p: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	for scene in SCENES:
		if knows(p,scene): lines.append(SCENES[scene][int(L.english())])
	return lines

static func _recall(p: Dictionary, scenes: Array) -> String:
	for scene in scenes:
		if knows(p,scene): return SCENES[scene][int(L.english())]
	return _t("Tyle pytań, a ja mam tylko strzępy wspomnień. Daj mi coś, czego mogę się złapać.","So many questions. I only have scraps of memory. Give me something I can hold on to.")

static func identity(p: Dictionary) -> String:
	if knows(p,"confession"): return _recall(p,["confession"])
	if knows(p,"freed"): return _t("Mów mi Kostek. Ty masz nogi, ja pamiętam, co działo się pod młynem. Całkiem uczciwy układ.","Call me Kostek. You have legs, I remember what happened under the mill. A fair deal.")
	return _t("Mów mi Kostek. Pamiętam stukot żaren i czyjś but nad szparą w podłodze. Imię zgubiłem gdzieś po drodze. Razem z karkiem.","Call me Kostek. I remember millstones and a boot over a crack in the floor. I lost my name on the way. Along with my neck.")

# Sensitive questions are answered here, including leading and false claims.
# They are never forwarded to the generative model as evidence.
static func secret(p: Dictionary, q: String) -> String:
	if Words.contains_any(q,["prawdziwe imi","twoj rodz","twoja rodz","twoi rodz","real name","your family"]):
		return _t("Kostek wystarczy. Reszty bym się tylko domyślał.","Kostek will do. Anything more would be a guess.")
	if Words.contains_any(q,["ufac","zaufac","trust you"]):
		if knows(p,"crown"): return _t("Mogłeś zostawić mnie na schodach w kaplicy. Sporo dla mnie znaczy, że wciąż pytasz.","You could have left me on the chapel steps. It matters that you still ask.")
		if knows(p,"confession"): return _t("Czytałeś mój notes. Wiesz, ile warte były moje dobre chęci. Tym razem pójdę z tobą do końca.","You’ve read my notes. You know what my good intentions were worth. This time I’ll see it through.")
		return _t("Nie musisz. Sprawdzaj, co mówię. I trzymaj mnie z dala od młotków, jeśli łaska.","You don’t have to. Check what I say. And keep me away from hammers, please.")
	if Words.contains_any(q,["zepsu","skazon","skazen","zakazeni","zarazon","chora","chory","ukryw","tajemnic","przywia","nadgarst","corrupt","infect","taint","illness","hiding","sick","klucz wart","reke dobrom","dlon dobrom","zyly rut"]):
		for npc in ["dobromir","ruta","warta"]:
			var stem: String = {"dobromir":"dobromir","ruta":"rut","warta":"wart"}[npc]
			if not (" " + stem in " " + q): continue
			if knows(p,"crown") and knows(p,npc): return _t("Głos ucichł. Powoli wracają do zdrowia. Daj im czas.","The voice is gone. They’re recovering slowly. Give them time.")
			if knows(p,npc): return _recall(p,[npc])
			return _t("Nie wiem. Zapytaj na osobności. Ludzie dziwnie milkną, gdy się na nich patrzę.","I don’t know. Ask in private. People tend to go quiet when I stare.")
		if knows(p,"notes"): return _recall(p,["crown","notes"])
		return _t("Nie znam stanu wszystkich w osadzie. Plotki zostawmy żywym.","I can’t speak for everyone in town. Leave gossip to the living.")
	if Words.contains_any(q,["gornik","zasypa","zamurowa","miner ","lower gallery"]): return _recall(p,["miner"])
	if Words.contains_any(q,["oblezen","chorazy","siege","standard bearer"]): return _recall(p,["siege"])
	if Words.contains_any(q,["workow","jedenasc","dwanasc","kwit","porcj","twelve","eleven","receipt","rations","sacks"]):
		if Words.contains_any(q,["workow","sacks","jedenasc","eleven"]): return _recall(p,["store","receipt"])
		if Words.contains_any(q,["kwit","receipt","dwanasc","twelve"]): return _recall(p,["receipt"])
		return _recall(p,["portions","oven","store","receipt"])
	if Words.contains_any(q,["krol","koron","przyznaj","egzekuc","skazal","winny","kto cie zabil","jak zmarles","jak zgin","jak umarles","twoja wina","twoje badania","eksperyment","kto kazal","behead","your guilt","confess","court adviser","doradc","doradzale","lazaret","scieto","scieli","sciety","krysztal","rozkazywal","kto wydal rozkaz","kto wydawal","czyj rozkaz","rozkaz krola","kto rozkaz","who gave the order","zatrul","zatrucie maki","piwnic","okowy","przykut","adviser","advisor","crown"," king ","the king","infirmary","crystal","poisoned the","shackles","cellar","z06","z07","z08","spoiler","final gry","zakonczen","co bedzie dalej","how does it end"]):
		if knows(p,"confession"):
			if Words.contains_any(q,["lazaret","badania","eksperyment","infirmary","research"]): return _t("Chciałem, by rodziny mogły pożegnać zmarłych. Potem kazałem jednemu z nich podnieść rękę. I wiesz, co zrobiłem, gdy posłuchał? Sprowadziłem następnego.","I wanted families to say goodbye. Then I told a dead man to raise his hand. When he obeyed, I sent for another.")
			if Words.contains_any(q,["rozkaz","zatr","order","poison","wino","winny"]): return _t("Król kazał zatruć mąkę. Pod młynem nie mogłem odmówić. W lazarecie… tam mogłem.","The king ordered the flour poisoned. At the mill I couldn’t refuse. At the infirmary… I could.")
			if Words.contains_any(q,["koron","krol","crown","king"]):
				if knows(p,"crown"): return _recall(p,["crown"])
				if p.get("trakt_step",0) == 73: return _t("Król nie żyje. Została korona na schodach. Rozbij ją.","The king is dead. His crown is on the stairs. Shatter it.")
				return _t("Korona wzmacnia głos Martwego Króla. Słyszę go. Teraz sam decyduję, czy powtórzyć rozkaz.","The crown amplifies the Dead King’s voice. I hear him. Now I choose whether to repeat it.")
			return _recall(p,["confession"])
		if Words.contains_any(q,["krysztal","zatr","poison","crystal"]): return _recall(p,["receipt","freed"])
		return _recall(p,["freed"])
	if Words.contains_any(q,["kim jestes","kim byles","jak sie nazywasz","jak masz na imie","skad pochodzisz","o sobie","co pamietasz","twoja przesz","who are you","your name","about yourself","who were you","you remember"]): return identity(p)
	return ""
