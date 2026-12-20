extends RefCounted

## Only complete social utterances belong here. A longer question can name a
## secret, an NPC, a price or a personal preference and must keep its context.
const Words := preload("res://skull_words.gd")
var mood := "curious"
var _turns := {}
var _recent := {}

# Oldest reply first. Remember positions so that, if every line was used,
# the one the player heard least recently becomes available first.
func avoid(lines: Array):
	_recent.clear()
	for i in lines.size():
		if lines[i] is String: _recent[Words.normalize(lines[i])] = i

func _choose(topic: String) -> Array:
	var choices: Array = LINES[topic]
	var start: int = _turns.get(topic,0)
	var pick := start
	var oldest := -1
	for offset in choices.size():
		var i := (start + offset) % choices.size()
		var row: Array = choices[i]
		var heard := maxi(_recent.get(Words.normalize(row[1]),-1),_recent.get(Words.normalize(row[2]),-1))
		if offset == 0 or heard < oldest:
			pick = i
			oldest = heard
			if heard < 0: break
	_turns[topic] = (pick + 1) % choices.size()
	return choices[pick]

# Recognise a single missing, doubled or transposed letter in a short list
# of whole questions. A longer sentence like "jak tam dojść" stays intact.
const COMMON := {
	"jak tam":"well","co u ciebie":"well","jak leci":"well","jak sie czujesz":"well",
	"co robisz":"doing","jak minal dzien":"day","opowiedz cos o sobie":"self",
	"nudzi mi sie":"bored","teskniles":"miss","teskniles za mna":"miss","lubisz mnie":"friend",
	"jak moge ci pomoc":"assist","jak ci moge pomoc":"assist"
}

static func _slip(q: String, form: String) -> bool:
	if absi(q.length()-form.length()) > 1: return false
	var i := 0
	while i < mini(q.length(),form.length()) and q[i] == form[i]: i += 1
	if q.length() < form.length(): return q.substr(i) == form.substr(i+1)
	if q.length() > form.length(): return q[i] != " " and q.substr(i+1) == form.substr(i)
	if i == q.length(): return true
	return i+1 < q.length() and q[i+1] == form[i] and q[i] == form[i+1] and q.substr(i+2) == form.substr(i+2)

func _topic(q: String) -> String:
	for _i in 3:
		var first := q.get_slice(" ",0)
		if first not in ["hej","ej","siema","siemka","elo","czesc","witaj","kostku","kostek","hejka","hey","hi"]: break
		q = q.trim_prefix(first + " ")
	q = q.trim_suffix(" xd").trim_suffix(" haha").trim_suffix(" kostku").trim_suffix(" kostek")
	q = q.trim_prefix("powiedz mi ").trim_prefix("czy ").trim_prefix("a ty ").trim_prefix("no ").trim_prefix("ty ")
	match q:
		"lubisz muzyke","jaka muzyke lubisz","lubisz spiew","czego sluchasz","do you like music","what music do you like": return "music"
		"jaki jest twoj ulubiony kolor","jaki kolor lubisz","twoj ulubiony kolor","jaki masz ulubiony kolor","what s your favorite color","what is your favourite colour": return "color"
		"lubisz deszcz","lubisz jak pada","do you like rain","do you like the rain": return "rain"
		"co jesz","jestes glodny","chce ci sie jesc","co lubisz jesc","czy ty jesz","co bys zjadl","mozesz jesc","lubisz piwo","what do you eat","are you hungry","can you eat": return "hungry"
		"o czym snisz","co ci sie sni","miewasz sny","masz sny","what do you dream about","do you dream": return "dream"
		"jak sie czujesz","jak tam","jak leci","co u ciebie","co u cb","co tam","co tam u ciebie","co tam u cb","jak tam u ciebie","jak tam u cb","co slychac","co tam slychac","co nowego","wszystko gra","jak sie masz","jak sie trzymasz","jak ci jest","wszystko dobrze","dobrze sie czujesz","jak samopoczucie","jak tam zycie","how are you","how are you doing","you alright","how do you feel","are you okay","are you ok","what s up","how s it going": return "well"
		"co robisz","co tam robisz","co teraz robisz","co porabiasz","co tam porabiasz","czym sie zajmujesz","co rb","co tam rb","co kombinujesz","what are you doing","what are you up to": return "doing"
		"jak dzien","jak tam dzien","jak twoj dzien","jak ci mija dzien","jak mija dzien","jak minal dzien","jak minal ci dzien","jak ci minal dzien","how s your day","how was your day": return "day"
		"opowiedz o sobie","opowiedz mi o sobie","opowiedz cos o sobie","opowiedz mi cos o sobie","powiedz cos o sobie","cos o sobie","opowiedz swoja historie","przedstaw sie","tell me about yourself","tell me something about yourself","introduce yourself": return "self"
		"nudzi mi sie","nuda","ale nuda","nudze sie","nudno mi","zabaw mnie","i m bored","i am bored","entertain me": return "bored"
		"teskniles","tesknisz","teskniles za mna","tesknisz za mna","brakowalo ci mnie","tesknilem za toba","tesknilam za toba","did you miss me","do you miss me","i missed you": return "miss"
		"jak moge ci pomoc","jak ci moge pomoc","jak ci pomoc","moge ci jakos pomoc","moge ci pomoc","w czym ci pomoc","w czym moge ci pomoc","potrzebujesz pomocy","czego ci trzeba","co moge dla ciebie zrobic","how can i help you","can i help you","what can i do for you": return "assist"
		"co o mnie myslisz","co myslisz o mnie","jak mnie oceniasz","co o mnie sadzisz","co sadzisz o mnie","what do you think of me","what do you make of me": return "opinion"
		"lubisz mnie","mnie lubisz","lubisz mnie jeszcze","lubisz mnie w ogole","lubisz mnie troche","lubisz mnie choc troche","lubisz mnie czy nie","lubisz mnie wgl","lubisz mnie tez","jestesmy kumplami","lubisz mnie stary","polubiles mnie","jestes moim przyjacielem","jestesmy przyjaciolmi","zostaniesz ze mna","bedziesz moim przyjacielem","lubie cie","jestes moim kumplem","are we friends","do you like me","i like you","are you my friend","will you stay with me": return "friend"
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
	for form in COMMON:
		if _slip(q,form): return COMMON[form]
	return ""

# Each row has a gesture and its two translations. Repetition advances the
# conversation even if the player switches language or rephrases the question.
const LINES := {
	"music":[
		["warm","Lubię, gdy ktoś nuci po drodze. Po paru krokach nawet ja łapię rytm.","I like it when someone hums on the road. After a few steps even I catch the rhythm."],
		["thinking","Najbardziej te melodie, które pamiętasz jeszcze długo po tym, jak ktoś przestał grać.","The best tunes stay with you long after the last note."],
		["curious","Zanucisz coś? Po pierwszych nutach poznam, czy znam resztę.","Hum a few bars for me? I might know the rest."]],
	"color":[
		["warm","Zielony. Taki jak pierwsza trawa, która przebija się przez popiół.","Green. Like the first grass pushing up through ash."],
		["curious","Zieleń. Pamiętasz, jak wygląda las zaraz po deszczu? Właśnie taka.","Green. Remember how the woods look just after rain? That shade."],
		["wink","Nadal zielony. A twój?","Still green. Yours?"]],
	"rain":[
		["warm","Lubię go słuchać spod dachu. Deszcz w oczodole to już zupełnie inna sprawa.","I like hearing it from under a roof. Rain in an eye socket is another matter."],
		["thinking","Na liściach brzmi dobrze. Na mojej obręczy trochę za głośno.","I like it on leaves. On my iron band it gets a bit loud."],
		["curious","Owszem, ale gdy zacznie padać, weź mnie pod płaszcz.","I do, but tuck me under your cloak if it starts."]],
	"hungry":[
		["skeptical","Spójrz pod moją żuchwę. Widzisz tam coś, co zatrzymałoby choć okruszek?","Look under my jaw. See anything that could hold so much as a crumb?"],
		["sigh","Głodu już nie czuję. Za smakiem czasem tęsknię.","I don’t get hungry any more. I sometimes miss the taste."],
		["warm","Ty się najedz. Ja dotrzymam ci towarzystwa.","You eat. I’ll keep you company."]],
	"dream":[
		["thinking","Czasem śni mi się, że schodzę po schodach. Budzę się, kiedy patrzę pod nogi.","Sometimes I dream I’m walking down stairs. I wake up when I look down at my feet."],
		["whisper","Śni mi się często to samo. Ktoś mnie woła, a ja mogę odwrócić głowę bez niczyjej pomocy.","I often have the same dream. Someone calls and I turn my head all by myself."],
		["curious","A tobie zdarza się śnić, że masz ciało kogoś innego?","Do you ever dream you have someone else’s body?"]],
	"doing":[
		["lookout","Próbuję spojrzeć ci przez ramię. Obróć mnie odrobinę, samym wzrokiem nie dam rady.","Trying to look over your shoulder. Turn me a little, will you? My eyes only go so far."],
		["thinking","Układam sobie, co ci powiem, jeśli mnie upuścisz. Na razie jest bardzo niegrzecznie.","Thinking what to say if you drop me. It’s very rude so far."],
		["wink","Ćwiczę mruganie jednym okiem. No i jak?","Practising my wink. How did I do?"],
		["curious","Patrzę ci na ręce. Jak zaczynasz mocniej ściskać, wiem, że coś się święci.","Watching your hands. When your grip tightens, I know something’s up."]],
	"doing_plain":[
		["lookout","Nasłuchuję. Próbuję odróżnić twoje kroki od echa.","Listening. Trying to tell your footsteps from their echo."],
		["thinking","Odtwarzam w myślach drogę, którą tu przyszliśmy.","Going back over the way we came, in my head."],
		["warm","Przyglądam ci się. Zawsze tak marszczysz czoło, kiedy o coś pytasz?","Watching you. Do you always frown like that when you ask a question?"],
		["curious","Zastanawiam się, skąd znasz te strony. Opowiesz mi?","Wondering how you came to know these parts. Will you tell me?"]],
	"day":[
		["warm","Najlepsza część? Ktoś właśnie zapytał, jak mi minął dzień.","Best part? Someone just asked how my day went."],
		["thinking","Gubię rachubę. Skąd mam wiedzieć, kiedy kończy się dzień, skoro nie zasypiam?","Honestly? I lose track. How do you know one day’s over when you never fall asleep?"],
		["curious","Długi. Miałem dość czasu, żeby wymyślić, o co cię spytać. Za czym najbardziej tęsknisz w drodze?","Long. I had time to think of a question for you. What do you miss most on the road?"],
		["sigh","Trochę mi dziś brakuje zwyczajnej rozmowy. Co u ciebie?","I’ve been missing ordinary conversation today. How about you?"]],
	"self":[
		["curious","Mów mi Kostek. Najpierw poznałem twój but, dopiero potem ciebie. Przez kratę mało było widać.","Call me Kostek. I met your boot before I met you. Couldn’t see much through the grate."],
		["whisper","Pod młynem czekałem na kogoś, kto odpowie na mój szept. Wiesz, ile razy pomyliłem kroki ze stukiem żaren?","Under the mill I waited for someone to answer my whisper. I kept mistaking the millstones for footsteps."],
		["thinking","Gdy puściła obręcz, przez chwilę milczałem. Chciałem sprawdzić, czy mogę.","When the band came loose, I stayed quiet for a while. I wanted to see if I could."],
		["warm","Lubię, kiedy ktoś mi przerywa. W piwnicy mogłem mówić godzinami. Strasznie mi się znudził własny głos.","I like being interrupted. In the cellar I could talk for hours. I grew very tired of my own voice."]],
	"self_truth":[
		["sad","Byłem królewskim doradcą. Za pierwszym razem chciałem tylko, żeby ktoś mógł pożegnać się z bliskimi.","I was the king’s adviser. The first time, I only wanted someone to be able to say goodbye."],
		["thinking","Zawsze musiałem wiedzieć, co będzie, jeśli spróbuję jeszcze raz. W lazarecie zapłacił za to ktoś inny.","I always had to know what would happen if I tried once more. In the infirmary, someone else paid for it."],
		["whisper","Potrafię powiedzieć, jak zginąłem, bez drżenia głosu. Przy tym chłopcu, który uniósł rękę… jeszcze mi się nie udaje.","I can tell you how I died without my voice shaking. That boy raising his hand… not yet."],
		["sigh","Kiedyś król pytał mnie o radę. Dziś, kiedy ty pytasz, dłużej się zastanawiam.","A king used to ask me for advice. Now when you ask, I take a little longer to think."]],
	"self_free":[
		["relief","Mów mi Kostek. Od kiedy korona pękła, mogę powiedzieć to imię i słyszę tylko siebie.","Call me Kostek. Since the crown broke, I can say that name and hear only myself."],
		["warm","Byłem królewskim doradcą. Bardziej mi odpowiada bycie twoim towarzyszem.","I was a royal adviser. I much prefer being your companion."],
		["thinking","Wciąż słyszę w myślach tę wodę pod kaplicą. Pierwszą rzecz, którą usłyszałem, gdy ucichły rozkazy.","I can still hear the water under the chapel in my head. The first sound after the orders stopped."],
		["whisper","Kiedy pękła korona, przez chwilę myślałem, że zamilknę na zawsze. Potem usłyszałem, jak mnie wołasz.","When the crown broke, I thought I’d go quiet forever. Then I heard you calling me."]],
	"self_practice":[
		["curious","Kostek. Gadająca czaszka. Co dziś ćwiczysz?","Kostek. Talking skull. What are you practising today?"],
		["lookout","Lubię patrzeć na walkę z bliska. Stąd dobrze widać, kiedy ktoś bierze zamach.","I like to watch a fight up close. From here I can see the wind-up."],
		["warm","Jestem tu, żeby ci towarzyszyć na treningu. Możesz spytać o broń albo o przeciwnika.","I’m here to keep you company while you train. Ask me about a weapon or an opponent."]],
	"bored":[
		["wink","Zagrajmy w lustro. Spróbuj mrugnąć tym samym okiem co ja.","Let’s play mirrors. Try winking with the same eye as me."],
		["skeptical","Możesz mnie stuknąć w czoło. Raz. Podkreślam to ostatnie słowo.","You can tap my forehead. Once. Emphasis on that last word."],
		["bow","Zobacz, czego się nauczyłem. Ukłon bez kręgosłupa wymaga pewnej wprawy.","Look what I’ve learnt. Bowing without a spine takes practice."],
		["curious","Poproś mnie o kawał. Mam jeden o kupcu, który chciał mi sprzedać buty.","Ask me for a joke. I know one about a merchant who wanted to sell me boots."]],
	"bored_plain":[
		["thinking","Opowiem ci coś o świecie, jeśli masz ochotę. A może wolisz wiedzieć, czego się boję?","I could tell you about the world. Or would you rather hear what scares me?"],
		["curious","Gdyby jutro można było ruszyć w dowolną stronę, dokąd byśmy poszli?","If we could go anywhere tomorrow, where would we go?"],
		["lookout","Wybierz coś w pobliżu. Sprawdźmy, czy obaj zauważyliśmy to samo.","Pick something nearby. Let’s see whether we noticed the same thing."],
		["warm","Zostań chwilę. Chętnie posłucham, co ci się ostatnio śniło.","Stay a while. I’d like to hear what you’ve been dreaming of."]],
	"miss":[
		["warm","Tak. Za twoim głosem. Zwłaszcza za tą chwilą, kiedy już słyszę, że chcesz o coś zapytać.","Yes. I missed your voice. Especially that moment when I can hear you’re about to ask something."],
		["whisper","Brakowało mi tego, że zadaję pytanie i naprawdę nie wiem, co usłyszę.","I missed asking a question and genuinely not knowing what answer I’d get."],
		["relief","Tak. Dobrze, że znów możemy pogadać. Jak ci minął ten czas?","I did. It’s good to talk again. How have you been?"],
		["sigh","Za tobą łatwo zatęsknić. Wystarczy, że na trochę zamilkniesz.","It’s easy to miss you. All you have to do is go quiet for a little while."]],
	"assist":[
		["warm","Mów do mnie od czasu do czasu. Nawet jeśli nie potrzebujesz rady.","Talk to me now and then. Even when you don’t need advice."],
		["whisper","Jeśli zamierzasz mnie gdzieś odłożyć, powiedz, kiedy wrócisz. Nie znoszę zgadywać.","If you’re going to put me down somewhere, tell me when you’ll be back. I hate guessing."],
		["curious","Spytaj czasem, co o tym wszystkim myślę. Mam sporo do powiedzenia.","Ask what I make of all this once in a while. I’ve got a lot to say."],
		["thinking","Kiedy zacznę mówić szeptem, przysuń mnie bliżej. Łatwiej mi wtedy dokończyć zdanie.","When I drop to a whisper, hold me closer. It’s easier to finish a sentence that way."]],
	"well":[
		["curious","Kręci mi się w głowie. Ty tak zawsze chodzisz, czy dziś wyjątkowo?","My head's spinning. Do you always walk like this, or is today special?"],
		["wink","Sprawdziłem zęby. Wszystkie są. A ty jak się trzymasz?","Counted my teeth. All present. How are you holding up?"],
		["warm","Lepiej, kiedy mnie o to pytasz. Aż wstyd, jakie to proste.","Better for being asked. Embarrassing how simple that is."],
		["thinking","Dziwnie. Wciąż się łapię na tym, że chcę odetchnąć z ulgą.","Odd. I keep trying to breathe a sigh of relief."]],
	"well_plain":[
		["relief","Lepiej. Wciąż łapię się na tym, że mówię szeptem.","Better. I still catch myself whispering."],
		["warm","Dobrze mi słyszeć twój głos. A tobie jak dziś?","It’s good to hear your voice. How are you today?"],
		["thinking","Wciąż mi się czasem wydaje, że muszę prosić o głos. Zaraz mi przejdzie.","I still feel like I need permission to speak sometimes. It’ll pass."],
		["nod","Spokojniej. Dobrze mi w twoim towarzystwie.","Calmer. I like your company."]],
	"well_village":[
		["thinking","Od kiedy usłyszałem, ile było porcji, liczę ludzi przy ogniu.","Since I heard how many portions there were, I’ve been counting people by the fire."],
		["whisper","Niespokojnie. Każdy kaszel słyszę dwa razy.","Uneasy. Every cough echoes in my head."],
		["sad","Chciałbym wiedzieć, czy tej nocy wszyscy będą jeszcze w stanie sami się położyć.","I wish I knew if they’d all be able to get themselves to bed tonight."],
		["sigh","Martwię się. Dobrze by mi zrobiła choć jedna dobra wiadomość.","I’m worried. I could use one piece of good news."]],
	"well_truth":[
		["sigh","Lżej mi, odkąd wiesz. Trochę mi wstyd, że aż tak lżej.","I feel lighter now that you know. I’m ashamed of quite how much lighter."],
		["sad","Wciąż wraca mi tamta sala. A potem słyszę twoje kroki i wiem, gdzie jestem.","I keep seeing that ward. Then I hear your footsteps and I know where I am."],
		["whisper","Słucham, czy jeszcze mówisz do mnie tak samo jak przed kostnicą.","Listening to see if you still speak to me the way you did before the mortuary."],
		["warm","Spokojniej. Wreszcie mogę spojrzeć ci w oczy, kiedy pytasz.","Calmer. I can finally look you in the eye when you ask."]],
	"well_free":[
		["relief","Wspaniale. Przed chwilą przez całą minutę myślałem o niczym.","Wonderful. Just spent a whole minute thinking about absolutely nothing."],
		["warm","Słyszę wiatr. Dopiero teraz zauważyłem, jak głośno szumią drzewa.","I can hear the wind. I never noticed how loud the trees are."],
		["curious","Dobrze. I pierwszy raz od dawna naprawdę chcę wiedzieć, co przyniesie jutro.","Good. For the first time in ages I actually want to see what tomorrow brings."],
		["sigh","Jeszcze czekam, aż w tej ciszy coś się odezwie. Ale już się jej nie boję.","I’m still waiting for something to break the silence. I don’t fear it anymore."]],
	"opinion":[
		["skeptical","Spod podłogi ktoś cię zawołał, więc trzeba było tam zejść, tak? Ja bym posłał po kogoś z długą włócznią.","Something called to you from under the floor, so down you went. I’d have fetched someone with a longer spear."],
		["warm","Najpierw pytasz, czy żyję. Dopiero potem, do czego się przydam. Doceniam kolejność.","First you asked if I was alive. Then what use I might be. I appreciate the order."],
		["curious","Masz więcej ciekawości niż rozsądku. To akurat dobrze znam.","You’ve got more curiosity than sense. I know the feeling."],
		["thinking","Ktoś inny dawno zapytałby, ile jestem wart. Ty pytasz, co myślę.","Someone else would have asked what I was worth by now. You ask what I think."]],
	"opinion_plain":[
		["warm","Kto inny usłyszałby szept i zatrzasnął klapę. Ty dajesz mi dokończyć zdanie.","Someone else would have heard a whisper and slammed the hatch. You let me finish a sentence."],
		["thinking","Kiedy pytasz, jak się mam, czekasz na odpowiedź. Mało kto to robi.","When you ask how I am, you wait for an answer. Few people do."],
		["curious","Zdaje mi się, że lubisz sprawdzać wszystko na własne oczy. Podoba mi się to.","You seem to like seeing things for yourself. I like that."],
		["nod","Umiesz słuchać. Inaczej oboje byśmy teraz milczeli.","You know how to listen. Otherwise we’d both be quiet right now."]],
	"opinion_truth":[
		["whisper","W kostnicy spodziewałem się uderzenia o kamień. Poczułem, jak poprawiasz chwyt, żebym nie spadł.","In the mortuary I expected stone against my skull. I felt you shift your grip so I wouldn’t fall."],
		["warm","Znasz już moje pismo. A wciąż chcesz słuchać, co mam do powiedzenia.","You’ve seen my handwriting. You still want to hear what I have to say."],
		["thinking","Podziwiam, że po tym wszystkim wciąż obchodzi cię moje zdanie.","I admire that you still care what I think after all that."],
		["nod","Masz dość odwagi, żeby pytać o rzeczy, których ja bałem się nawet zapisać.","You have the courage to ask about things I was afraid even to write down."]],
	"opinion_free":[
		["warm","Kiedy na schodach zapadła cisza, dwa razy usłyszałem swoje imię. Za drugim razem już wiedziałem, że komuś na mnie zależy.","When the steps fell silent, I heard my name twice. The second time, I knew someone cared."],
		["bow","Gdyby ktoś pytał, z kim warto ruszyć w drogę, wskazałbym ciebie.","If anyone asks who’s worth travelling with, I’ll point them your way."],
		["thinking","Wiesz, kiedy słuchać, a kiedy roztrzaskać koronę. Rzadkie połączenie.","You know when to listen and when to smash a crown. A rare combination."],
		["relief","Dobrze mieć obok kogoś, przy kim mogę sobie pozwolić na chwilę nieuwagi.","It’s good to be with someone I can let my guard down around."]],
	"friend":[
		["curious","Jeszcze wczoraj wystarczyłoby mi, że masz ręce. Dziś trochę by mi brakowało twoich pytań.","Yesterday a pair of hands would have been enough. Today I’d miss your questions."],
		["whisper","Lubię. Mogę już przestać udawać, że to wyłącznie interes?","I like you. Can I stop pretending this is strictly business now?"],
		["warm","Tak. Jak się potkniesz, najpierw patrzę, czy nic ci nie jest. Dopiero potem liczę zęby.","Yes. If you stumble, I check you’re all right before I count my teeth."],
		["nod","Lubię. Nawet gdybyśmy nie mieli żadnej wspólnej sprawy, chętnie bym z tobą pogadał.","I do. Even if we had no business together I’d still want to talk to you."]],
	"friend_plain":[
		["warm","Tak. Z tobą łatwiej mi powiedzieć, że się boję.","Yes. With you it’s easier to admit when I’m scared."],
		["nod","Lubię cię. Kiedy pytasz, czekasz na odpowiedź.","I like you. When you ask something, you wait for an answer."],
		["whisper","Jesteś mi bliską osobą. Dziwnie to brzmi na głos.","You’re dear to me. It sounds strange out loud."],
		["relief","Tak. Ucieszyło mnie już samo pytanie.","Yes. I’m glad you even asked."]],
	"friend_truth":[
		["warm","Tak. Najtrudniej było mi opowiedzieć o lazarecie właśnie tobie.","Yes. Of all the people I could tell about the infirmary, you were the hardest."],
		["whisper","Bardziej, niż chciałbym przyznać. Dlatego tak się bałem twojej odpowiedzi.","More than I care to admit. That’s why I dreaded your answer."],
		["nod","Tak. Gdybym mógł teraz iść o własnych siłach, poszedłbym obok ciebie.","Yes. If I could walk on my own now, I’d walk beside you."],
		["warm","Lubię. Miałem nadzieję, że po tym, co ci wyznałem, jeszcze mnie o to spytasz.","I do. I hoped you’d still ask me that after my confession."]],
	"friend_free":[
		["warm","Tak. Teraz mogę wybrać, z kim pójdę, i sam widzisz, gdzie jestem.","Yes. I get to choose who I travel with now. See where I am?"],
		["relief","Przy ogniu zostaw dla mnie miejsce obok siebie. Ja bym dla ciebie zostawił.","Save me the place beside you at the fire. I’d save it for you."],
		["whisper","Tak. Bałem się, że gdy ucichną rozkazy, nie będziesz już mieć o co mnie pytać.","Yes. I was afraid that once the orders stopped you’d have nothing left to ask me."],
		["nod","Pewnie. Przyszło mi nawet do głowy, że to ja mógłbym kiedyś ciebie poprosić o radę.","Of course. It even crossed my mind that one day I might ask you for advice."]],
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
		["warm","Trzymaj mnie bliżej. Oboje na tym skorzystamy.","Hold me closer. It’ll do us both good."],
		["thinking","Czego najbardziej? Łatwiej mi było, kiedy powiedziałem to głośno.","What scares you most? It helped me to say it out loud."],
		["whisper","Zwolnij na chwilę. Ja też muszę się czasem rozejrzeć dwa razy.","Slow down a moment. Sometimes I need a second look around too."]],
	"alone":[
		["warm","Przysuń mnie do siebie. Chętnie posiedzę z tobą, nawet w ciszy.","Bring me closer. I’d be glad to sit with you, even in silence."],
		["whisper","Jestem tu. O kim teraz myślisz?","I’m here. Who are you thinking about?"],
		["thinking","Najbardziej brakuje mi czasem kogoś, kto by po prostu posiedział obok. Zostać tu z tobą?","Sometimes what I miss most is someone to sit beside me. Shall I stay here with you?"],
		["warm","To boli. Jeśli zechcesz pogadać, usłyszę cię nawet szeptem.","That hurts. If you want to talk, I can hear you even if you whisper."]],
	"comfort":[
		["warm","Dziś ty mówisz, ja słucham. Mamy tyle czasu, ile potrzebujesz.","You talk today. I’ll listen. Take as long as you need."],
		["whisper","Na chwilę możemy tu przysiąść. Jeśli chcesz, potrzymam język za zębami.","We can sit here a while. I’ll hold my tongue if you like."],
		["warm","Oprzyj się na chwilę. Powiesz mi, co cię tak zmęczyło?","Rest a moment. Will you tell me what’s worn you out?"],
		["sigh","Nie musisz szukać ładnych słów. Mów, jak jest.","You don’t have to dress it up. Tell me how it is."]],
	"hold":[
		["afraid","Hej. Słyszysz mnie? Mów do mnie, choćby po jednym słowie.","Hey. Can you hear me? Keep talking to me, even one word at a time."],
		["shiver","Jeszcze chwilę, proszę. Jeszcze chcę słyszeć twój głos.","A little longer, please. I still want to hear your voice."],
		["danger","Odłóż mnie na chwilę. Zajmij się sobą, proszę.","Put me down a moment. Take care of yourself first, please."],
		["afraid","Słyszę cię. Oszczędzaj oddech, trzeba opatrzyć te rany.","I can hear you. Save your breath, those wounds need tending."]],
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
		if topic in ["opinion","promise","fear","wish"]: return ""
		if topic == "friend": topic = "friend_plain"
		if topic == "self": topic = "self_practice"
		step = 30
	if topic in ["forgiven","refused","regret"] and step < 53: return ""
	if topic == "wish" and step >= 74: topic = "later"
	var urgent: bool = p.has_all(["hp","max_hp"]) and p.hp * 3 <= p.max_hp
	if urgent and topic in ["well","praise","jab","doubt","opinion","happy","bored","doing","day","assist"]: topic = "hold"
	if step >= 40 and step < 74 and topic in ["doing","bored","friend","opinion"]: humor = false
	var stage := "_mine" if step >= 80 else "_free" if step >= 74 else "_truth" if step >= 53 else "_village" if step >= 40 else ""
	if stage == "_mine" and not LINES.has(topic + stage): stage = "_free"
	if stage == "_free" and not LINES.has(topic + stage): stage = "_truth"
	if not stage.is_empty() and LINES.has(topic + stage): topic += stage
	elif not humor and LINES.has(topic + "_plain"): topic += "_plain"
	var row := _choose(topic)
	mood = row[0]
	return row[2 if english else 1]
