extends RefCounted

const L := preload("res://language.gd")
# The third branch always modifies the profession's active ability. Each
# entry supplies a value per rank, in metres, seconds, percentages or hits.
const BRANCHES := {
	"barbarian":["Krwawy wir","#ff6f55","spin",["wide","scars","break","harvest","final","chill","clock","thirst","rend","echo"]],
	"knight":["Święta tarcza","#ffe88c","ward",["hold","wide","stop","reflect","heal","bind","clock","return","allies","echo"]],
	"mage":["Władca burzy","#8cc4ff","bolt",["extra","reach","leap","stun","ice","ash","clock","surge","drain","echo"]],
	"ranger":["Grad strzał","#9ce66f","rain",["wide","nails","scars","venom","break","hunt","clock","frost","finish","echo"]],
	"rogue":["Skok cienia","#e9acff","step",["reach","venom","scars","veil","break","ambush","clock","heal","cloud","echo"]],
	"necromancer":["Legion umarłych","#a3f398","army",["bind","armor","frost","mark","reap","feast","clock","burst","bulwark","legion"]]
}

const NODES := {
	"spin_wide":["Rozmach","Krwawy wir sięga wszystkich wrogów do %s m.",[4.5,5,5.5]],
	"spin_scars":["Głębokie rany","Krwawienie po Wirze trwa %s s.",[4,5,6]],
	"spin_break":["Złamanie","Wir przerywa zamachy zwykłych wrogów i opóźnia kolejny atak o %s s.",[0.5,1,1.5]],
	"spin_harvest":["Łaknienie","Traf Wirem co najmniej dwóch wrogów, by odzyskać %s pkt życia.",[1,2,3]],
	"spin_final":["Ostatni obrót","Wir dobija zwykłych wrogów, którym po trafieniu zostało do %s%% życia.",[10,20,30]],
	"spin_chill":["Ścięgna","Wir spowalnia trafionych o połowę na %s s.",[1,2,3]],
	"spin_clock":["Koło rzezi","Krwawy wir odnawia się co %s s.",[6,5,4]],
	"spin_thirst":["Impet","Każdy zabity Wirem wróg zwraca %s pkt kondycji.",[2,4,6]],
	"spin_rend":["Jucha","Wir zadaje o %s%% więcej obrażeń już krwawiącym wrogom.",[20,35,50]],
	"spin_echo":["Tornado","Po 0,6 s drugi wir uderza wokół twojej nowej pozycji za %s%% obrażeń.",[35,60,85]],

	"ward_hold":["Ostoja","Święta tarcza chroni cię przez %s s.",[2.5,3,3.5]],
	"ward_wide":["Krąg światła","Zwiększa promień uderzenia Świętej tarczy do %s m.",[4.5,5,5.5]],
	"ward_stop":["Rozbrojenie","Po fali zwykli wrogowie nie mogą rozpocząć ataku przez %s s.",[1.5,2,2.5]],
	"ward_reflect":["Zwierciadło","Gdy tarcza chroni cię przed ciosem, napastnik traci %s pkt życia.",[1,2,3]],
	"ward_heal":["Modlitwa","Włącz tarczę z połową życia lub mniej, by odzyskać %s pkt życia.",[1,2,3]],
	"ward_bind":["Pokuta","Pierwsza fala przykuwa zwykłych wrogów do ziemi na %s s.",[1,2,3]],
	"ward_clock":["Strażnica","Święta tarcza odnawia się co %s s.",[8,7,6]],
	"ward_return":["Hart","Każde trafienie zatrzymane przez Świętą tarczę zwraca %s pkt kondycji.",[2,4,6]],
	"ward_allies":["Braterstwo","Tarcza na %s s osłania też innych graczy do 5 m od ciebie.",[0.5,1,1.5]],
	"ward_echo":["Sąd","Po wygaśnięciu własnej tarczy druga fala zadaje %s%% obrażeń wokół ciebie.",[60,90,120]],

	"bolt_extra":["Rozgałęzienie","Łańcuch błyskawic razi do %s różnych wrogów.",[5,6,7]],
	"bolt_reach":["Piorunochron","Pierwszy cel Łańcucha może być oddalony o %s m.",[16,18,20]],
	"bolt_leap":["Przewodnik","Błyskawica przeskakuje między wrogami na odległość do %s m.",[6,7,8]],
	"bolt_stun":["Porażenie","Piorun przerywa zamachy zwykłych wrogów i opóźnia ich ataki o %s s.",[0.5,1,1.5]],
	"bolt_ice":["Gradobicie","Piorun oszrania trafionych na %s s. Z Okowami lodu możesz ich potem zamrozić kulą.",[2,3,4]],
	"bolt_ash":["Spalony ślad","Każdy zabity piorunem razi sąsiadów do 2,5 m za %s%% mocy pierwszego trafienia.",[20,35,50]],
	"bolt_clock":["Nawałnica","Łańcuch błyskawic odnawia się co %s s.",[6,5,4]],
	"bolt_surge":["Przeciążenie","Jeśli piorun trafi tylko jednego wroga, zada mu o %s%% więcej obrażeń.",[25,50,75]],
	"bolt_drain":["Ładunek","Trafienie przynajmniej 3 wrogów jednym piorunem odnawia %s pkt many.",[1,2,3]],
	"bolt_echo":["Piorun kulisty","Po 0,5 s pierwszy cel ponownie przyciąga piorun za %s%% obrażeń, jeśli wciąż żyje.",[35,60,85]],

	"rain_wide":["Szeroki ostrzał","Salwy Gradu strzał obejmują obszar w promieniu %s m.",[3.6,4,4.4]],
	"rain_nails":["Kolce","Przygwożdżenie zwykłych wrogów po każdej salwie trwa %s s.",[1,1.5,2]],
	"rain_scars":["Zadziory","Pierwsza salwa wywołuje krwawienie trwające %s s.",[2,3,4]],
	"rain_venom":["Wilcze ziele","Ostatnia salwa zatruwa trafionych na %s s.",[2,3,4]],
	"rain_break":["Przeszycie","Pierwsza salwa przerywa ataki zwykłych wrogów na %s s.",[0.5,1,1.5]],
	"rain_hunt":["Łowy","Złap co najmniej dwóch wrogów w pierwszą salwę, aby odzyskać %s pkt kondycji.",[2,4,6]],
	"rain_clock":["Kołczan","Grad strzał odnawia się co %s s.",[7,6,5]],
	"rain_frost":["Szron na grocie","Każda salwa spowalnia trafionych o połowę na %s s.",[2,3,4]],
	"rain_finish":["Dobitka","Ostatnia salwa zadaje o %s%% więcej obrażeń wrogom z połową życia lub mniej.",[40,70,100]],
	"rain_echo":["Ciemne niebo","Grad strzał zasypuje ten sam obszar łącznie %s salwami co 0,65 s.",[4,5,6]],

	"step_reach":["Przeniknięcie","Skok cienia dosięga widocznego przeciwnika do %s m.",[9,10,12]],
	"step_venom":["Czarny jad","Trucizna ze Skoku cienia działa przez %s s.",[5,6,7]],
	"step_scars":["Podcięcie","Skok cienia wywołuje dodatkowo krwawienie przez %s s.",[2,3,4]],
	"step_veil":["Zniknięcie","Przez %s s po skoku ciosy przeciwników nie zadają ci obrażeń.",[0.5,1,1.5]],
	"step_break":["Cisza","Skok przerywa zamach zwykłego przeciwnika i ucisza go na %s s.",[1,1.5,2]],
	"step_ambush":["Początek końca","Skok na przeciwnika z pełnym życiem zadaje o %s%% większe obrażenia.",[20,35,50]],
	"step_clock":["Lekki krok","Skok cienia odnawia się co %s s.",[5,4,3]],
	"step_heal":["Kradzież życia","Skok na już zatrutego przeciwnika odnawia %s pkt życia.",[1,2,3]],
	"step_cloud":["Miazmat","Przy lądowaniu zatruwasz też innych wrogów w promieniu 3 m na %s s.",[2,3,4]],
	"step_echo":["Sobowtór","Po 0,4 s cień ponawia cięcie za %s%% podstawowych obrażeń, jeśli cel wciąż jest w pobliżu.",[40,70,100]],

	"army_bind":["Więź dusz","Twoje szkielety pozostają u twego boku przez %s s od przywołania.",[40,50,60]],
	"army_armor":["Płyty kostne","Każdy nowy szkielet wytrzyma więcej ciosów. Zaczyna z %s pkt życia.",[7,9,11]],
	"army_frost":["Zimny dotyk","Cios szkieletu spowalnia ruch wroga o połowę na %s s.",[0.5,1,1.5]],
	"army_mark":["Rozkaz śmierci","Gdy wskażesz cel własnym atakiem, ciosy szkieletów zadają mu dodatkowo %s pkt obrażeń.",[1,2,3]],
	"army_reap":["Zszywanie","Szkielet, który zabije wroga, odzyskuje %s pkt życia.",[2,4,6]],
	"army_feast":["Myto dusz","Gdy szkielet zabije wroga, odzyskujesz %s pkt many.",[1,2,3]],
	"army_clock":["Pobudka","Straż umarłych odnawia się co %s s.",[13,11,9]],
	"army_burst":["Rozpad","Śmierć szkieletu rani wrogów do 2,5 m za %s%% obrażeń twojej kuli ognia.",[50,75,100]],
	"army_bulwark":["Żywy mur","Przywołanie straży daje ci na %s s ochronę przed atakami.",[1,1.5,2]],
	"army_legion":["Nieumarła armia","Jednym czarem przywołujesz %s. Każdy zajmuje własne miejsce w szyku.",[3,4,5]]
}

static func value(p: Dictionary, key: String, base := 0.0) -> float:
	var rank: int = p.get("talents",[]).count(key)
	return float(NODES[key][2][mini(3,rank)-1]) if rank else base

static func describe(key: String, rank: int, localize := true) -> String:
	var data: Array = NODES[key]
	var amount := str(data[2][rank-1])
	if localize and L.english(): return L.t(data[1]) % amount
	amount = amount.replace(".",",")
	if key == "army_legion": amount += " szkieletów" if rank == 3 else " szkielety"
	return data[1] % amount
