extends RefCounted

## Each checkpoint names the task ahead. Only past scenes inform the lines.
## Row zero explains the current goal. The rest are independent opinions.
const PRACTICE := -1
const LINES := {
	PRACTICE: [
		["Tu możesz sprawdzić, ile czasu masz na unik. Wolałbym, żebyś pomylił się tutaj.", "Here you can practise timing a dodge. I’d rather you got it wrong here."],
		["Kiedy patrzę, jak ćwiczysz, mam odruch, żeby się uchylić. Ciekawe, czym.", "Watching you practise makes me want to duck. With what, I wonder."],
		["Lubię ten moment tuż przed ciosem. Oboje jeszcze wierzymy, że się uda.", "I like the instant before a swing. We both still believe it’ll land."],
		["Wiesz, co mi się tu podoba? Można odsapnąć i spróbować jeszcze raz.", "Know what I like here? You can catch your breath and try again."]
	],
	30: [
		["Woda zmyła nazwę odbiorcy. Może poznam dostawę po pieczęci i kreskach.", "The water washed the name away. I might recognise the shipment by the seal and the tally."],
		["Dziwne uczucie. Chcę coś powiedzieć, otwieram usta i wychodzi dokładnie to, co chciałem.", "Strange feeling. I open my mouth and out comes exactly what I meant to say."],
		["Gdyby ten woźnica puścił kwit, zostałaby nam garść pyłu. Ciekawe, czy o tym wiedział.", "If that carter had let go of the receipt, we’d have a pinch of dust to go on. I wonder if he knew."],
		["Muszę ci coś wyznać. Kiedy zobaczyłem twój but nad kratą, liczyłem najwyżej na kopniaka.", "A confession. When I saw your boot above the grate, the best I hoped for was a kick."]
	],
	31: [
		["Dobromir ma księgę składu. Jeśli obie pieczęcie są takie same, wiemy, gdzie trafiła ta mąka.", "Dobromir keeps the store ledger. If the seals match, we’ll know where that flour went."],
		["Najchętniej usłyszałbym teraz, że piekarz zaspał. Choćby trzy dni z rzędu.", "I’d dearly love to hear that the baker overslept. Three days running, if need be."],
		["Ten biedak jechał po żyto. A ja się martwię tym, co przywiózł za pierwszym razem.", "That poor man went to fetch rye. I’m worried about what he brought the first time."],
		["Widziałem, co sypali do mąki. Nigdy tak bardzo nie chciałem się mylić.", "I saw what went into the flour. I’ve never wanted so badly to be wrong."],
		["Jak myślisz, ile bochenków wychodzi z jednego worka? Właśnie. Wolę nie liczyć.", "How many loaves do you reckon you get from a sack? Exactly. I’d rather not count."]
	],
	32: [
		["Jeżeli znajdziemy wszystkie dwanaście worków, może jeszcze zdążymy zatrzymać wypiek.", "If all twelve sacks are there, we might still stop the baking."],
		["Dwie kłódki na mąkę. Dobromir chyba bał się, że ktoś zgłodnieje bardziej, niż się przestraszy.", "Two padlocks on flour. I suspect Dobromir feared someone might be hungrier than they were scared."],
		["Dwie noce liczenia i prosi, żebyśmy policzyli za niego. Znam to uczucie.", "Two nights counting and he wants us to count again. I know that feeling."],
		["W życiu nie kibicowałem jeszcze workom. No, dalej. Pełny tuzin.", "Never cheered for sacks before. Come on, then. A full dozen."]
	],
	33: [
		["Zabrakło jednego worka. Jeśli trafił do piekarza, przy piecu powinien zostać ślad.", "One sack is missing. If the baker took it, there should be a trace by the oven."],
		["Liczyłem razem z tobą. Przy oknie tak bardzo chciałem zobaczyć czwarty.", "I counted along with you. I wanted so badly to see a fourth one by that window."],
		["Oby to był złodziej. Złodzieja z workiem można jeszcze dogonić.", "I hope it was a thief. You can still catch a thief carrying a sack."],
		["Już rozumiem, czemu Dobromir wracał tu nocą. Sam bym wrócił.", "Now I see why Dobromir came back at night. So would I."]
	],
	34: [
		["Wiemy, że piekli z tej mąki. W księdze porcji będą nazwiska tych, którym trzeba pomóc.", "We know they baked with that flour. The ration ledger should name the people who need help."],
		["Popatrz, jak się cieszyłem na widok spalonego chleba. Oby reszta też się spaliła.", "Imagine being glad to see a burnt loaf. I hope the rest burned too."],
		["Mam nadzieję, że Dobromir skąpił porcji. Możesz mu potem powiedzieć, że to był komplement.", "I hope Dobromir was stingy with the rations. You can tell him later I meant it kindly."],
		["Boję się, że rozpoznam pierwsze nazwisko w tej księdze.", "I’m afraid I’ll recognise the very first name in that ledger."]
	],
	40: [
		["Dobromir też jadł ten chleb. Przy opatrywaniu dłoni zobaczymy, jak się trzyma.", "Dobromir ate the bread too. Tending his cut will tell us how he’s faring."],
		["Sam jadł ten chleb. Gdyby wiedział, co w tym chlebie siedzi, zrobiłby to?", "He tasted it himself. Would he have done that if he’d known what was in it?"],
		["Kiedy doszedł do małego z końca ulicy, miałem ochotę zamknąć mu tę księgę.", "When he got to the little lad down the lane, I wanted to close the book for him."],
		["Każdemu po równo. W inny dzień powiedziałbym, że trafiliśmy na uczciwego kupca.", "Equal shares for everyone. Any other day I’d say we’d found an honest merchant."]
	],
	41: [
		["Te listki w księdze oznaczają chorych, którym Ruta dała napar. Potrzebuje zapasu srebrnika.", "Those leaves mark the people Ruta gave her brew to. She needs a supply of silverleaf."],
		["Patrzyłem na tę szmatkę i czekałem, aż poczerwienieje. Ty też?", "I kept waiting for that cloth to turn red. Did you?"],
		["Dwa dni nie czuje palców, a jeszcze pilnuje, żeby starczyło grochu dla sąsiadów.", "He hasn’t felt his fingers in two days and he’s still making sure the neighbours have enough peas."],
		["Teraz już wiem, co mnie tak uderzyło. Chyba Dobromir bardziej się boi, że mu nie uwierzymy, niż że straci dłoń.", "I know what struck me. I think Dobromir fears our doubts more than losing his hand."]
	],
	42: [
		["Ziele już mamy. Dzięki oznaczeniom w księdze pomożemy Rucie rozdzielić porcje.", "We’ve got the herb. The marks in the ledger will help us portion out Ruta’s brew."],
		["Chciałbym, żeby te listki znaczyły „zdrowy”. Na razie znaczą tylko „dostał napar”.", "I wish those leaves meant “well again”. So far they only mean “had the brew”."],
		["Ciekaw jestem, kto dba o Rutę, kiedy ona zajmuje się całą osadą.", "I wonder who looks after Ruta while she’s looking after the whole village."],
		["Przy rozlewaniu mógłbym liczyć kubki. Z tym akurat jeszcze sobie radzę.", "I could count the cups while you pour. That’s one thing I can still manage."]
	],
	43: [
		["Warta prosiła Rutę o powróz. Chcę wiedzieć, po co. Przy całej straży może nam nie powiedzieć.", "Warta asked Ruta for rope. I want to know why. She might not tell us in front of her guards."],
		["Zauważyłeś, jak długo Ruta patrzyła na garnek? Chyba dopiero wtedy pomyślała, kto ją zastąpi.", "Did you see how long Ruta stared at the pot? I think she’d only just thought about who could take over."],
		["Dwie porcje dla siebie. A ja głupi liczyłem, że jeden kubek załatwia sprawę.", "Two helpings for herself. And here I was hoping one cup would do the trick."],
		["Ktoś inny umie już zrobić napar. Może teraz Ruta wreszcie prześpi choć godzinę.", "Someone else can make the brew now. Maybe Ruta can get an hour’s sleep at last."]
	],
	44: [
		["Jeśli Warta znowu straci władzę nad rękami, krata może być naszą ostatnią osłoną.", "If Warta loses control of her hands again, that portcullis may be all we have left."],
		["Też bym się bał tego „proszę”. Przez moment można uwierzyć, że wolno odmówić.", "That “please” would scare me too. For a moment you might believe you could refuse."],
		["Warta oddała ci klucz. Mnie było ciężko oddać ci pod opiekę samą głowę.", "Warta handed you the key. I had trouble trusting you with just my head."],
		["Ile trzeba mieć odwagi, żeby dowodzić strażą i poprosić, by ktoś pilnował ciebie?", "Imagine commanding the watch and having to ask someone to watch over you. That takes courage."]
	],
	45: [
		["Dobromir wie, kto jadł. Ruta wie, komu wróciła gorączka. Dopiero razem zobaczymy, jak źle jest w osadzie.", "Dobromir knows who ate. Ruta knows whose fever came back. Together we can tell how bad it is."],
		["Do uniesienia tych rygli trzeba kilku osób. Ilu ludzi słyszy to samo co Warta?", "It would take several people to lift those bolts. How many hear what Warta hears?"],
		["Krata opadła jak trzeba. Pierwszy raz od młyna ucieszyło mnie brzęczenie żelaza.", "The portcullis fell just right. First time since the mill I’ve been glad to hear iron rattle."],
		["Chciałbym znaleźć choć jedno nazwisko, obok którego Ruta nie musiała nic dopisać.", "I’d like to find just one name that needed no further notes from Ruta."]
	],
	50: [
		["Przy kostnicy wartownik zagradza nam drogę. Za nim jest coś, co może wyjaśnić, czemu słyszę to samo co Warta.", "The sentry blocks the way to the mortuary. Something in there might explain why I hear what Warta hears."],
		["Warta usłyszała rozkaz chwilę po mnie. Jeśli znów go usłyszę, może zdążę ją ostrzec.", "Warta heard the order a moment after I did. Next time I might be able to warn her."],
		["Wiesz, na co czekałem przy ogniu? Że Ruta odłoży pióro. A ona dopisała siebie.", "Know what I was hoping for by the fire? That Ruta would put her pen down. Then she added her own name."],
		["„Oba skrzydła”. Ktoś po drugiej stronie tej bramy spodziewa się szerokiego przejścia.", "“Both gates.” Someone on the other side is counting on a very wide entrance."],
		["Boję się tego, co znajdziemy w kostnicy. Jeszcze bardziej się boję, że nic tam nie znajdziemy.", "I’m afraid of what we’ll find in the mortuary. I’m even more afraid we’ll find nothing."]
	],
	51: [
		["Ten sam znak na tarczy i na klapie młyna. W zapiskach z lazaretu może być coś o tych rozkazach.", "The shield and the mill hatch bear the same mark. The infirmary notes may tell us something about those orders."],
		["Dziwne. Tyle rzeczy zapomniałem, a tę mosiężną dłoń widzę, jakbym jej wczoraj dotykał.", "Odd. I’ve forgotten so much, yet I see that brass hand as clearly as if I touched it yesterday."],
		["Ktoś postawił wartownika przy starych papierach. Ciekawe, kto miał ich nie przeczytać.", "Someone put a sentry in front of old papers. I wonder who was never meant to read them."],
		["Wolałbym sam otworzyć tę szufladę. Wtedy mógłbym jeszcze przez chwilę udawać, że się zacięła.", "I’d rather open the drawer myself. Then I could pretend it was stuck for a little longer."]
	],
	52: [
		["Na mojej obręczy został odcisk. Jeśli pieczęć pasuje, te kartki mają ze mną więcej wspólnego, niż sądziłem.", "There’s an imprint on my band. If the seal fits, those pages have more to do with me than I thought."],
		["„Chłopiec żyje”. Ktoś musiał to dopisać. Chciałbym wiedzieć, co z nim było dalej.", "“The boy is alive.” Someone had to add that. I wish I knew what became of him."],
		["Po co aż trzy pieczęcie? Tyle samo było przy mojej szczęce. Zaczyna mi się to składać.", "Why three seals? That’s how many held my jaw. I’m beginning to see a pattern."],
		["Przez chwilę chciałem, żebyś zamknął szufladę i zostawił wszystko w środku. Mnie też.", "For a moment I wanted you to shut the drawer and leave everything inside. Me too."]
	],
	53: [
		["Król może zmusić skażonych do otwarcia bramy. Warta musi poznać jego plan, póki sama decyduje, co zrobić.", "The king can force the tainted to open the gate. Warta needs to know his plan while she can still choose what to do."],
		["Powinienem był skończyć próby, kiedy żołnierz powiedział imię żony. Dałem mu jeszcze jedno polecenie.", "I should have stopped the trials when the soldier spoke his wife’s name. I gave him one more order."],
		["Chciałbym umieć powiedzieć Warcie, co z nią robią, tak żeby się nie bała. Nie umiem.", "I wish I knew how to tell Warta what they’re doing to her without frightening her. I don’t."],
		["Wciąż trzymasz mnie w dłoni. Odkąd przypomniałem sobie lazaret, co chwilę to sprawdzam.", "You’re still holding me. Ever since I remembered the infirmary I keep checking."],
		["Jeśli znów usłyszę go przed Wartą, ostrzegę ją. Choć raz chciałbym jej się do czegoś przydać.", "If I hear him before Warta does, I’ll warn her. I’d like to be some use to her for once."]
	],
	60: [
		["Gdy zaczniemy wartę, może już nie być chwili na uzupełnienie zapasów. Dlatego Warta czeka na twój znak.", "Once our watch starts, there may be no time to restock. That’s why Warta’s waiting for your signal."],
		["Warta wciąż chce stać przy bramie. Ja bym chyba poprosił o miejsce przy kuchni.", "Warta still wants to stand at the gate. I think I’d have asked for kitchen duty."],
		["Dobrze, że sprawdziliśmy tę kratę. Na samą myśl o ryglach zęby mi dzwonią.", "Glad we tested that portcullis. Just thinking about the bolts sets my teeth chattering."],
		["Jeżeli usłyszę go pierwszy, dam ci znać. Tyle mogę ci obiecać.", "If I hear him first, I’ll tell you. That much I can promise."]
	],
	61: [
		["Już podnieśli rygle. Tylko krata może teraz zagrodzić umarłym drogę do osady.", "The bolts are up. Only the portcullis can keep the dead out of the village now."],
		["Król nawet nie potrzebował tarana. Wystarczyły mu ich ręce.", "The king didn’t even need a ram. Their hands were enough."],
		["Boję się, że Warta wszystko widzi. Tak jak ja pod młynem.", "I’m afraid Warta can see it all. Just as I could at the mill."],
		["Dobromir i Ruta zabrzmieli zupełnie tak samo. Słyszałeś?", "Dobromir and Ruta sounded exactly alike. Did you hear that?"]
	],
	62: [
		["Część umarłych zdążyła przejść. Mieszkańcy na ich drodze nie zdołają sami się obronić.", "Some of the dead got through. The people in their path can’t fend them off alone."],
		["Krata trzyma. Chyba jeszcze mamy szansę.", "The portcullis is holding. We might still have a chance."],
		["Znam ten strach. Człowiek chce krzyczeć, a z ust wychodzi rozkaz.", "I know that fear. You want to scream and an order comes out."],
		["Warta oddała klucz, bo wierzyła, że ich ochronisz. Ja też w to wierzę.", "Warta gave you the key because she believed you’d protect them. So do I."]
	],
	63: [
		["Przy sztandarze głos króla zagłusza wszystko. Jeśli to przez tę oprawę, złamanie drzewca da Warcie szansę.", "The king’s voice drowns everything out near the banner. If it’s the mount, breaking the pole could give Warta a chance."],
		["Ta chorągiew jest groźniejsza od całego szeregu mieczy.", "That banner scares me more than a whole rank of swords."],
		["Ledwo słyszę, co do mnie mówisz. A jego słyszę aż za dobrze.", "I can barely hear you. Him, I hear all too well."],
		["Oby wystarczyła jej chwila ciszy. Tyle, żeby złapać za korbę.", "I hope a moment of quiet is enough for her. Just long enough to grab the crank."]
	],
	64: [
		["Wrota są zamknięte. Teraz chcę się dowiedzieć od Warty, co pamięta z ataku.", "The gates are shut. Now I want to hear what Warta remembers of the attack."],
		["Widziałeś, jak szybko chwyciła za korbę? Musiała na tę chwilę czekać od początku.", "See how fast she grabbed the crank? She must have been waiting for that moment all along."],
		["Ci sami ludzie, te same ręce. I jak tylko mogli, zatrzasnęli wrota.", "Same people, same hands. And the instant they could, they slammed the gates shut."],
		["Taki mały odłamek. A wystarczył, żeby prawie cała osada mówiła jednym głosem.", "Such a little shard. Enough to make a whole village speak with one voice."]
	],
	70: [
		["Dopóki król rozkazuje z krypty, może przysłać następnego chorążego. Drugi raz możemy nie zdążyć.", "As long as the king commands from the crypt he can send another standard-bearer. We may be too late next time."],
		["Warta uklękła, żeby spojrzeć mi w oczy. Wiesz, jak rzadko ktoś sobie zadaje ten trud?", "Warta knelt to look me in the eye. Do you know how few people bother?"],
		["Myślę o tym, co mu powiem. Ciągle poprawiam pierwsze zdanie.", "I’m thinking about what I’ll say to him. I keep changing the first sentence."],
		["Kiedyś król pytał mnie o radę. Ciekawe, czy choć raz zamierzał jej posłuchać.", "The king used to ask my advice. I wonder if he ever meant to take it."]
	],
	71: [
		["Tarcze straży zasłaniają króla. Z tyłu strażnicy są odsłonięci.", "The guards’ shields protect the king. Their backs are exposed."],
		["Kazał mi powtórzyć. A ja milczałem. Udało mi się.", "He told me to repeat it. I stayed silent. I did it."],
		["Na tych tarczach liczył ludzi jak worki z mąką.", "On those shields he counted people like sacks of flour."],
		["Przy naszej dzwonnicy zostawił puste miejsce. Bardzo mi się tak podoba.", "He left the space beside our bell tower blank. I like it that way."]
	],
	72: [
		["Przy każdym „Powstać” król odsłania kryształ. Dopóki może wzywać kolejnych, walka będzie trwała.", "Each time the king calls “Rise” he exposes the crystal. The fight will go on as long as he can summon more."],
		["Kiedyś wystarczył mu jeden martwy żołnierz. Teraz ciągle mu mało.", "One dead soldier used to be enough for him. Now there’s no satisfying him."],
		["Słyszę rozkaz i mogę cię przed nim ostrzec. Nareszcie przydaje się ten mój głos.", "I hear the order and I can warn you. My voice is finally doing some good."],
		["Chcę, żeby to było ostatnie słowo, jakie od niego usłyszę.", "I want that to be the last word I ever hear him say."]
	],
	73: [
		["Król nie żyje, ale kryształ w koronie wciąż pulsuje. Nie zaryzykuję, że ktoś znów przez niego przemówi.", "The king is dead but the crystal in his crown still pulses. I won’t risk someone speaking through it again."],
		["Boję się. Nie wiem, czy po rozbiciu korony jeszcze mnie usłyszysz.", "I’m afraid. I don’t know if you’ll still hear me once the crown breaks."],
		["Gdyby to była ostatnia chwila, chciałbym ci podziękować. Za ten dzień przy kracie młyna.", "If this is our last moment, I want to thank you. For that day at the mill grate."],
		["Ciągle czekam na następny rozkaz. Mam dość czekania.", "I’m still waiting for the next order. I’m tired of waiting."]
	],
	74: [
		["Warta wciąż czeka na wieści. Chcę, żeby dowiedziała się od nas, że już nikt jej nie rozkazuje.", "Warta’s still waiting for news. I want her to hear from us that no one commands her anymore."],
		["Wiesz, co słyszę, kiedy przestajesz mówić? Wodę. Tylko wodę.", "Know what I hear when you stop talking? Water. Just water."],
		["Mam ochotę wygłosić długą, okropnie nudną mowę. Całą własnymi słowami.", "I feel like making a long, terribly dull speech. Every word my own."],
		["Chyba pierwszy raz cieszę się na widok otwartej bramy.", "I think this is the first time I’m looking forward to seeing an open gate."]
	],
	75: [
		["Czekają na nas przy ogniu. Ktoś policzył gości i doliczył mnie. To dla mnie ważne.", "They’re waiting by the fire. Someone counted the guests and included me. That matters to me."],
		["„Oboje”. Warta powiedziała „oboje”. Myślałem, że będę musiał zostać w plecaku.", "“Both of you.” Warta said “both of you”. I thought I’d have to stay in the bag."],
		["Będę dziś wspominał woźnicę. Szkoda, że przy tym stole zabraknie akurat jego.", "I’ll be thinking of the carter tonight. I wish he could have been at that table."],
		["Warta odwiązała powróz. Jedna noc spokojnego snu. Tyle jej się chyba należy.", "Warta untied the rope. A good night’s sleep. I reckon she’s earned that much."]
	],
	76: [
		["Bo wreszcie możemy przespać noc. Warta ma bramę pod opieką, a przy ogniu jest miejsce dla nas obu.", "Because we can finally sleep through the night. Warta has the gate and there’s room by the fire for us both."],
		["Pierwszy raz widziałem człowieka tak szczęśliwego, że skaleczył się w palec.", "I’ve never seen a man so delighted to cut his finger."],
		["Z tej podstawki widziałem cały stół. Myślę, że zabiorę ją w drogę.", "I could see the whole table from that little stand. I think I’ll take it along."],
		["W połowie uczty złapałem się na tym, że przestałem liczyć kromki.", "Halfway through supper I realised I’d stopped counting slices."]
	],
	80: [
		["Górnik przyniósł kamień z moją pieczęcią. Warta organizuje wyprawy. Chcę sprawdzić, skąd ten kamień się tam wziął.", "The miner brought a stone bearing my seal. Warta organises expeditions. I want to know how that stone got there."],
		["Powinienem był wtedy zejść na dół i sam policzyć ludzi. Teraz ciągle słyszę to pytanie o kilofy.", "I should have gone down and counted the men myself. Now I keep hearing that question about the picks."],
		["Martwy Król już nikomu nie zagrozi. Tego, co leży w górach, wciąż się boję.", "The Dead King won’t threaten anyone again. What lies in those mountains still scares me."],
		["W młynie prosiłem, żebyś mnie stamtąd wyniósł. Tym razem sam chcę zejść pod ziemię.", "At the mill I begged you to carry me out. This time I want to go underground."]
	]
}

static func _lines(p: Dictionary) -> Array:
	if p.get("practice_skull",false): return LINES[PRACTICE]
	return LINES.get(p.get("trakt_step",0),[])

static func views(p: Dictionary, english: bool) -> Array[String]:
	var rows := _lines(p)
	var result: Array[String] = []
	for i in range(1,rows.size()):
		result.append(rows[i][int(english)])
	return result

static func why(p: Dictionary, english: bool) -> String:
	var rows := _lines(p)
	if rows.is_empty(): return ""
	if not p.get("practice_skull",false) and p.get("trakt_step",0) == 80:
		var contract: Dictionary = p.get("expedition",{})
		match contract.get("state","idle"):
			"active":
				return "Warta’s paying us to clear both branches. A single enemy can block the way back." if english else "Warta płaci za oczyszczenie obu odnóg. Nawet jeden wróg może odciąć drogę powrotną."
			"ready":
				return "We finished the job. Warta owes you your pay and she’ll know if there’s more work." if english else "Robota skończona. Warta jest ci winna zapłatę. U niej też dowiemy się, czy są dalsze zlecenia."
	return rows[0][int(english)]
