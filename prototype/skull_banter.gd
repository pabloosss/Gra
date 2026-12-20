extends RefCounted

## Only complete social utterances belong here. A longer question can name a
## secret, an NPC, a price or a personal preference and must keep its context.
var mood := "curious"
var _turns := {}

func _topic(q: String) -> String:
	q = q.trim_prefix("hej ").trim_prefix("ej ")
	for name in ["kostku","kostek"]:
		q = q.trim_prefix(name + " ").trim_suffix(" " + name)
	q = q.trim_prefix("powiedz mi ").trim_prefix("czy ").trim_prefix("a ty ").trim_prefix("no ").trim_prefix("ty ")
	match q:
		"jak sie czujesz","jak tam","jak leci","co u ciebie","co tam","co slychac","wszystko gra","jak sie masz","jak ci jest","wszystko dobrze","dobrze sie czujesz","how are you","how are you doing","you alright","how do you feel","are you okay","are you ok": return "well"
		"co o mnie myslisz","co myslisz o mnie","jak mnie oceniasz","co o mnie sadzisz","co sadzisz o mnie","what do you think of me","what do you make of me": return "opinion"
		"lubisz mnie","mnie lubisz","polubiles mnie","jestes moim przyjacielem","jestesmy przyjaciolmi","zostaniesz ze mna","bedziesz moim przyjacielem","lubie cie","jestes moim kumplem","are we friends","do you like me","i like you","are you my friend","will you stay with me": return "friend"
		"czego sie boisz","czego boisz sie najbardziej","czego sie najbardziej boisz","boisz sie","czego sie lekasz","czego sie obawiasz","masz pietra","are you scared","are you afraid","what are you afraid of","what scares you","what scares you most": return "fear"
		"boisz sie mnie","mnie sie boisz","sie mnie boisz","are you afraid of me","are you scared of me": return "fear_me"
		"samotnie ci","jestes samotny","czujesz sie samotny","tesknisz za kims","bylo ci samotnie","are you lonely","do you get lonely","do you miss anyone": return "lonely"
		"czego chcesz","czego pragniesz","o czym marzysz","masz marzenia","co bys chcial","czego ci brakuje","what do you want","what do you dream of","what do you miss": return "wish"
		"co zrobisz potem","co zrobisz pozniej","co zrobisz jak to sie skonczy","co zrobisz po wszystkim","co bedzie z toba","jakie masz plany","co bedzie potem z toba","what will you do afterwards","what will you do when this is over","what will you do after this","what are your plans": return "later"
		"nie zostawie cie","nie zostawie cie samego","nie porzuce cie","obiecuje ze cie nie zostawie","obiecuje ze cie nie porzuce","nie rozbije cie","ochronie cie","zawsze bede z toba","i won t leave you","i will not leave you","i won t abandon you","i ll protect you","i promise i won t leave you": return "promise"
		"wybaczam ci","przebaczam ci","i forgive you": return "forgiven"
		"nie wybacze ci","nie wybaczam ci","nigdy ci nie wybacze","nie moge ci wybaczyc","i can t forgive you","i won t forgive you","i don t forgive you": return "refused"
		"zalujesz","czego zalujesz","masz wyrzuty sumienia","zalujesz tego","do you regret it","what do you regret","do you feel guilty": return "regret"
		"wybaczysz mi","wybacz mi","przepraszam","przepraszam cie","sorry","i m sorry","i am sorry","will you forgive me","forgive me": return "sorry"
		"dobrze sie czuje","jest mi dobrze","mam dobry humor","ciesze sie","u mnie dobrze","jestem szczesliwy","jestem szczesliwa","i m happy","i feel good","i m doing well": return "happy"
		"boje sie","troche sie boje","mam pietra","stresuje sie","jestem przerazona","jestem przerazony","i m scared","i am scared","i m afraid","i am afraid": return "afraid"
		"jestem samotny","jestem samotna","czuje sie samotny","czuje sie samotna","nie mam nikogo","jest mi samotnie","i m lonely","i feel lonely","i am lonely","i have no one": return "alone"
		"jest mi smutno","smutno mi","jest mi zle","zle sie czuje","mam dosc","nie dam rady","nie daje rady","pociesz mnie","jestem zmeczony","jestem zmeczona","mam zly dzien","i am sad","i m sad","i feel awful","i m tired","i can t do this","comfort me","cheer me up": return "comfort"
		"zaraz zgine","umieram","chyba umre","nie przezyje","i m dying","i m going to die","i won t make it": return "hold"
		"znowu zginalem","znowu zginelam","znow zginalem","znow zginelam","znowu padlem","znowu padlam","i died again","i keep dying": return "again"
		"jestes super","jestes swietny","jestes najlepszy","jestes madry","jestes kozak","dobrze gadasz","dobrze ze jestes","dobra robota","brawo","you re the best","you re brilliant","well done","good job","glad you re here": return "praise"
		"jestes glupi","glupi jestes","ale ty glupi","idioto","idiota","glupku","glupio gadasz","jestes idiota","ale z ciebie dzban","dzbanie","you re an idiot","idiot","you re stupid": return "jab"
		"serio","naprawde","na pewno","bez jaj","zartujesz","chyba sobie zartujesz","powaznie","nie wierze","really","seriously","are you kidding","you re kidding","no way": return "doubt"
	return ""

# Each row has a gesture and its two translations. Repetition advances the
# conversation even if the player switches language or rephrases the question.
const LINES := {
	"well":[
		["curious","Kręci mi się w głowie. Ty tak zawsze chodzisz, czy dziś wyjątkowo?","My head's spinning. Do you always walk like this, or is today special?"],
		["wink","Sprawdziłem zęby. Wszystkie są. A ty jak się trzymasz?","Counted my teeth. All present. How are you holding up?"]],
	"well_plain":[
		["relief","Lepiej. Wciąż łapię się na tym, że mówię szeptem.","Better. I still catch myself whispering."],
		["warm","Dobrze mi słyszeć twój głos. A tobie jak dziś?","It’s good to hear your voice. How are you today?"]],
	"well_village":[
		["thinking","Od kiedy usłyszałem, ile było porcji, liczę ludzi przy ogniu.","Since I heard how many portions there were, I’ve been counting people by the fire."],
		["whisper","Niespokojnie. Każdy kaszel słyszę dwa razy.","Uneasy. Every cough echoes in my head."]],
	"well_truth":[
		["sigh","Lżej mi, odkąd wiesz. Trochę mi wstyd, że aż tak lżej.","I feel lighter now that you know. I’m ashamed of quite how much lighter."],
		["sad","Wciąż wraca mi tamta sala. A potem słyszę twoje kroki i wiem, gdzie jestem.","I keep seeing that ward. Then I hear your footsteps and I know where I am."]],
	"well_free":[
		["relief","Wspaniale. Przed chwilą przez całą minutę myślałem o niczym.","Wonderful. Just spent a whole minute thinking about absolutely nothing."],
		["warm","Słyszę wiatr. Dopiero teraz zauważyłem, jak głośno szumią drzewa.","I can hear the wind. I never noticed how loud the trees are."]],
	"opinion":[
		["skeptical","Spod podłogi ktoś cię zawołał, więc trzeba było tam zejść, tak? Ja bym posłał po kogoś z długą włócznią.","Something called to you from under the floor, so down you went. I’d have fetched someone with a longer spear."],
		["warm","Najpierw pytasz, czy żyję. Dopiero potem, do czego się przydam. Doceniam kolejność.","First you asked if I was alive. Then what use I might be. I appreciate the order."]],
	"opinion_plain":[
		["warm","Kto inny usłyszałby szept i zatrzasnął klapę. Ty dajesz mi dokończyć zdanie.","Someone else would have heard a whisper and slammed the hatch. You let me finish a sentence."],
		["thinking","Kiedy pytasz, jak się mam, czekasz na odpowiedź. Mało kto to robi.","When you ask how I am, you wait for an answer. Few people do."]],
	"opinion_truth":[
		["whisper","W kostnicy spodziewałem się uderzenia o kamień. Poczułem, jak poprawiasz chwyt, żebym nie spadł.","In the mortuary I expected stone against my skull. I felt you shift your grip so I wouldn’t fall."],
		["warm","Znasz już moje pismo. A wciąż chcesz słuchać, co mam do powiedzenia.","You’ve seen my handwriting. You still want to hear what I have to say."]],
	"opinion_free":[
		["warm","Kiedy na schodach zapadła cisza, dwa razy usłyszałem swoje imię. Za drugim razem już wiedziałem, że komuś na mnie zależy.","When the steps fell silent, I heard my name twice. The second time, I knew someone cared."],
		["bow","Gdyby ktoś pytał, z kim warto ruszyć w drogę, wskazałbym ciebie.","If anyone asks who’s worth travelling with, I’ll point them your way."]],
	"friend":[
		["curious","Jeszcze wczoraj wystarczyłoby mi, że masz ręce. Dziś trochę by mi brakowało twoich pytań.","Yesterday a pair of hands would have been enough. Today I’d miss your questions."],
		["whisper","Lubię. Mogę już przestać udawać, że to wyłącznie interes?","I like you. Can I stop pretending this is strictly business now?"]],
	"friend_truth":[
		["warm","Tak. Najtrudniej było mi opowiedzieć o lazarecie właśnie tobie.","Yes. Of all the people I could tell about the infirmary, you were the hardest."],
		["whisper","Bardziej, niż chciałbym przyznać. Dlatego tak się bałem twojej odpowiedzi.","More than I care to admit. That’s why I dreaded your answer."]],
	"friend_free":[
		["warm","Tak. Teraz mogę wybrać, z kim pójdę, i sam widzisz, gdzie jestem.","Yes. I get to choose who I travel with now. See where I am?"],
		["relief","Przy ogniu zostaw dla mnie miejsce obok siebie. Ja bym dla ciebie zostawił.","Save me the place beside you at the fire. I’d save it for you."]],
	"fear":[
		["shiver","Że pewnego dnia odłożysz mnie na kamień i ruszysz dalej. A ja będę słyszał, jak cichną kroki.","That one day you’ll set me on a stone and walk on. And I’ll hear your footsteps fade."],
		["whisper","Tego stukotu pod młynem. Sam stukałem. Musiałem sprawdzić, czy jeszcze coś słyszę.","That tapping under the mill. It was me. I had to know I could still hear."]],
	"fear_village":[
		["afraid","Że wrócimy do pieca i nie będzie już komu rozpalić ognia.","That we’ll get back to the oven and there’ll be no one left to light it."],
		["sad","Że któreś z tych imion usłyszę już tylko przy grobie.","That the next time I hear one of those names, it’ll be at a graveside."]],
	"fear_truth":[
		["shiver","Że kiedyś znów usłyszę własny głos i nie będę mógł przerwać w pół słowa.","That one day I’ll hear my own voice again and won’t be able to stop mid-word."],
		["sad","Że gdybyś zobaczył mnie wtedy, w lazarecie, wcale byś po mnie nie wrócił.","That if you’d seen me in the infirmary, you’d never have come back for me."]],
	"fear_free":[
		["thinking","Kiedy dzwoni dzwon, jeszcze przez chwilę zaciskam zęby. Potem puszcza.","When the bell rings, I still clench my teeth for a moment. Then it passes."],
		["relief","Trochę. Z każdym dniem krócej nasłuchuję.","A little. Each day I spend less time listening for it."]],
	"fear_me":[
		["whisper","Trochę. Wystarczy, że rozluźnisz palce, i zaraz się dowiem, jak twardy jest kamień.","A little. All you have to do is loosen your grip and I’ll find out how hard stone is."],
		["thinking","Coraz mniej. Już nie zaciskam zębów za każdym razem, kiedy zmieniasz rękę.","Less and less. I’ve stopped clenching my teeth every time you switch hands."]],
	"fear_me_truth":[
		["sad","W kostnicy bałem się ciebie bardziej niż śmierci. Śmierć już znałem.","In the mortuary I feared you more than death. I knew death already."],
		["warm","Już nie. Wiesz o mnie najgorsze, a wciąż mnie niesiesz.","Not now. You know the worst about me. You’re still carrying me."]],
	"lonely":[
		["sad","Najgorzej, kiedy coś mnie rozbawi i nie mam komu tego powiedzieć.","It’s worst when something makes me laugh and there’s no one to tell."],
		["warm","Teraz mniej. Nawet jak milczysz, słyszę twoje kroki.","Less so now. Even when you’re quiet I can hear your footsteps."]],
	"wish":[
		["thinking","Zobaczyć deszcz spod gołego nieba. W piwnicy słyszałem go przez kamień.","I’d like to see rain under an open sky. In the cellar I heard it through stone."],
		["warm","Przesiedzieć z kimś wieczór przy ogniu i ani razu nie musieć wołać o pomoc.","To spend an evening by a fire with someone and never once have to call for help."]],
	"wish_village":[
		["sad","Żeby przy następnym czytaniu listy ktoś odpowiedział na każde imię.","Next time they read the list, I’d like to hear an answer to every name."],
		["thinking","Żeby z pieca znów pachniało chlebem i żeby nikt się wtedy nie cofnął.","I want to smell bread from that oven again and see nobody flinch."]],
	"wish_truth":[
		["sigh","Chciałbym wrócić do chwili, gdy ten chłopiec podniósł rękę. Zamknąć notes. Wyjść.","I wish I could go back to the moment that boy raised his hand. Close the notebook. Walk out."],
		["whisper","Usłyszeć, jak ktoś odmawia. I mieć pewność, że może.","To hear someone say no. And know they’re free to."]],
	"later":[
		["thinking","Jeśli doczekamy spokojnego poranka, chciałbym obejrzeć wschód słońca. Możesz jeszcze spać. Wystarczy parapet.","If we get a quiet morning, I’d like to see the sun rise. You can sleep in. A windowsill will do."],
		["curious","A masz już dokąd wracać? Pytam, bo chętnie bym ci potowarzyszył.","Do you have somewhere to go back to? I ask because I’d like to come along."]],
	"later_free":[
		["relief","Właśnie się zorientowałem, że mogę zmienić zdanie. Daj mi się tym nacieszyć.","I’ve just realised I can change my mind. Give me a moment to enjoy that."],
		["warm","Dziś chcę posiedzieć przy ogniu. Jutro, jeśli mnie zabierzesz, pójdę z tobą.","Tonight I want to sit by the fire. Tomorrow, if you’ll have me, I’ll go with you."]],
	"later_mine":[
		["lookout","W góry. Chcę zobaczyć ten chodnik na własne oczy. Tym razem pójdę z przodu.","To the mountains. I want to see that tunnel for myself. This time I’ll go first."],
		["thinking","Muszę spytać górników, co odsłonili. Za długo zadowalałem się cudzym opisem.","I need to ask the miners what they uncovered. I’ve relied on other people’s accounts too long."]],
	"promise":[
		["whisper","Powiedz to jeszcze raz. Pod młynem ćwiczyłem sobie w myślach, jak to będzie brzmiało.","Say it again. Under the mill I used to imagine what that would sound like."],
		["relief","Dobrze. Teraz mogę na chwilę zamknąć oczy.","Good. Now I can close my eyes for a while."]],
	"promise_truth":[
		["warm","Nawet teraz, kiedy wiesz? Dziękuję.","Even now that you know? Thank you."],
		["whisper","Bałem się spytać, czy mogę zostać. Oszczędzasz mi tego.","I was afraid to ask if I could stay. You’ve spared me that."]],
	"promise_free":[
		["warm","Tym razem ja ci to obiecam. Zostanę.","My turn to promise you. I’ll stay."],
		["relief","Wiem. Na schodach dość długo czekałeś, aż odpowiem.","I know. You waited a long time for an answer on those steps."]],
	"forgiven_truth":[
		["whisper","Dziękuję. Przez chwilę pozwól mi po prostu to usłyszeć.","Thank you. Let me just hear that for a moment."],
		["sad","Tobie wierzę. Sam sobie jeszcze nie umiem wybaczyć.","I believe you. I can’t quite forgive myself yet."]],
	"refused_truth":[
		["sad","Wiem. Chciałem, żebyś wiedział, zanim zdecydujesz.","I know. I wanted you to know before you decided."],
		["sigh","Nie będę cię przekonywał. W lazarecie mogłem przerwać próby.","I won’t argue. I could have stopped the trials at the infirmary."]],
	"regret_truth":[
		["sad","Tak. Zobaczyłem, że zmarły mnie słucha, i od razu chciałem sprawdzić, co jeszcze potrafi.","Yes. I saw the dead man obey me and immediately wanted to see what else he could do."],
		["whisper","Wciąż pamiętam rękę tego chłopca. Nawet kiedy zamknę oczy.","I can still see that boy’s hand. Even with my eyes shut."]],
	"sorry":[
		["warm","Przyjmuję. Mnie też czasem język wyprzedza myśli.","Accepted. Sometimes my tongue gets ahead of me too."],
		["nod","Już dobrze. Możemy iść dalej razem.","It’s all right. We can carry on together."]],
	"happy":[
		["warm","Dobrze to słyszeć. Co ci tak poprawiło humor?","Good to hear. What lifted your spirits?"],
		["relief","Posłuchaj, jak inaczej brzmi twój głos. Lubię go takim.","Listen to how different your voice sounds. I like it that way."]],
	"afraid":[
		["whisper","Ja też. Będę nasłuchiwał z tyłu, jeśli chcesz.","Me too. I’ll listen behind us if you like."],
		["warm","Trzymaj mnie bliżej. Oboje na tym skorzystamy.","Hold me closer. It’ll do us both good."]],
	"alone":[
		["warm","Przysuń mnie do siebie. Chętnie posiedzę z tobą, nawet w ciszy.","Bring me closer. I’d be glad to sit with you, even in silence."],
		["whisper","Jestem tu. O kim teraz myślisz?","I’m here. Who are you thinking about?"]],
	"comfort":[
		["warm","Dziś ty mówisz, ja słucham. Mamy tyle czasu, ile potrzebujesz.","You talk today. I’ll listen. Take as long as you need."],
		["whisper","Na chwilę możemy tu przysiąść. Jeśli chcesz, potrzymam język za zębami.","We can sit here a while. I’ll hold my tongue if you like."]],
	"hold":[
		["afraid","Hej. Słyszysz mnie? Mów do mnie, choćby po jednym słowie.","Hey. Can you hear me? Keep talking to me, even one word at a time."],
		["shiver","Jeszcze chwilę, proszę. Jeszcze chcę słyszeć twój głos.","A little longer, please. I still want to hear your voice."]],
	"again":[
		["relief","Aż do tej chwili nie byłem pewien, czy znów cię usłyszę.","Until this moment I wasn’t sure I’d ever hear you again."],
		["sigh","Kiedy zapada taka cisza, zaczynam liczyć. Nie pytaj, do ilu doszedłem.","When it goes that quiet I start counting. Don’t ask how far I got."]],
	"praise":[
		["bow","Gdybym miał kapelusz, już bym nim zamiatał ziemię.","If I had a hat, I’d be sweeping the ground with it."],
		["laugh","Mów dalej. Zawsze podejrzewałem, że masz świetny gust.","Go on. I always suspected you had excellent taste."]],
	"praise_plain":[
		["bow","Dziękuję. Sporo dla mnie znaczy, że to mówisz.","Thank you. It means a lot coming from you."],
		["warm","Dobrze wiedzieć, że w czymś ci pomogłem.","It’s good to know I’ve helped you."]],
	"jab":[
		["skeptical","Śmiała ocena jak na kogoś, kto prosi czaszkę o radę.","Bold verdict from someone who asks a skull for advice."],
		["annoyed","Masz jeszcze jeden taki komplement w zanadrzu? Chcę wiedzieć, czy już się obrażać.","Any more compliments coming? I need to know if I should take offence yet."]],
	"jab_plain":[
		["sigh","Dobrze, słucham. Co cię tak zirytowało?","All right, I’m listening. What upset you?"],
		["skeptical","Łatwiej mi będzie się poprawić, jeśli powiesz, w czym się mylę.","It’ll be easier to do better if you tell me what I got wrong."]],
	"doubt":[
		["skeptical","Widzę, że przydałby się drugi świadek.","I see we could use a second witness."],
		["thinking","Która część brzmi tak nieprawdopodobnie?","Which part sounds so unlikely?"]],
}

func answer(p: Dictionary, q: String, english: bool, humor: bool) -> String:
	mood = "curious"
	var step: int = p.get("trakt_step",0)
	if step < 30: return ""
	var topic := _topic(q)
	if topic.is_empty(): return ""
	var practice: bool = p.get("practice_skull",false)
	if practice:
		if topic in ["opinion","promise","friend","fear","wish"]: return ""
		step = 30
	if topic in ["forgiven","refused","regret"] and step < 53: return ""
	if topic == "wish" and step >= 74: topic = "later"
	var urgent: bool = p.has_all(["hp","max_hp"]) and p.hp * 3 <= p.max_hp
	if urgent and topic in ["well","praise","jab","doubt","opinion","happy"]: topic = "hold"
	var stage := "_mine" if step >= 80 else "_free" if step >= 74 else "_truth" if step >= 53 else "_village" if step >= 40 else ""
	if stage == "_mine" and not LINES.has(topic + stage): stage = "_free"
	if stage == "_free" and not LINES.has(topic + stage): stage = "_truth"
	if not stage.is_empty() and LINES.has(topic + stage): topic += stage
	elif not humor and LINES.has(topic + "_plain"): topic += "_plain"
	var choices: Array = LINES[topic]
	var turn: int = _turns.get(topic,0)
	_turns[topic] = (turn + 1) % choices.size()
	var row: Array = choices[turn]
	mood = row[0]
	return row[2 if english else 1]
