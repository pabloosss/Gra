extends SceneTree

const Banter := preload("res://skull_banter.gd")
const Words := preload("res://skull_words.gd")
const View := preload("res://skull_view.gd")
var failures := PackedStringArray()

func check(ok: bool, why: String):
	if not ok: failures.append(why)

func _initialize():
	var voice := Banter.new()
	for topic in Banter.LINES:
		var rows: Array = Banter.LINES[topic]
		for row in rows:
			check(row[0] in View.REACTIONS,topic + " lacks gesture " + row[0])
			for i in [1,2]:
				check(not row[i].is_empty() and row[i].length() <= 180,topic + " length")
		check(rows[0][1] != rows[1][1] and rows[0][2] != rows[1][2],topic + " repeated")
	for step in [30,39,40,52,53,73,74,79,80]:
		var actor := {"trakt_step":step}
		for question in ["Kostku, jak się czujesz?","Czy ty mnie lubisz?","Co sądzisz o mnie?","Co zrobisz po wszystkim?","Czego się boisz?","Czy się mnie boisz?","Jest mi smutno","Ty idioto!","I'm lonely","Will you forgive me?","Do you miss anyone?","I died again","I won't leave you","What do you want?"]:
			var q := Words.normalize(question)
			for en in [true,false]:
				for jokes in [true,false]:
					var a := voice.answer(actor,q,en,jokes)
					var b := voice.answer(actor,q,en,jokes)
					check(not a.is_empty() and a != b,"%s @ %d" % [q,step])
					var pair := Words.normalize(a + " " + b)
					if step < 53: check(not Words.contains_any(pair,["lazaret","infirmary","chlop","boy","kostnic","mortuary"]),q)
					if step < 74: check(not Words.contains_any(pair,[" schod"," steps","chapel"]),q)
					if step < 80: check(not Words.contains_any(pair,["gornik","miners","tunnel","chodnik"]),q)
	var hero := {"trakt_step":52,"hp":9,"max_hp":9}
	for other in ["czy warta sie boi","jak sie czuje ruta","co pamietasz","czy mnie lubisz bo byles doradca","ile kosztuje helm","zart","i need help","you told me about the crown","nie zostawie cie jesli zdradzisz tajemnice","nie wybaczam ci","czego zalujesz"]:
		check(voice.answer(hero,other,false,true).is_empty(),"Claimed an external topic " + other)
	hero.trakt_step = 53
	check("Dziękuję" in voice.answer(hero,"wybaczam ci",false,true),"Accepted forgiveness")
	check(not voice.answer(hero,"nie wybaczam ci",false,true).is_empty(),"Respects refusal")
	check("lazarecie" in voice.answer(hero,"lubisz mnie",false,true),"Friendship after confession")
	check("czasz" in voice.answer(hero,"jestes glupi",false,true),"Can tease back")
	check("iryt" in voice.answer(hero,"jestes glupi",false,false),"No teasing if disabled")
	hero.hp = 1
	voice.answer(hero,"jestes glupi",false,true)
	check(voice.mood == "afraid","No teasing in danger")
	check(voice.answer({"trakt_step":24},"jak sie czujesz",false,true).is_empty(),"Not free yet")
	check(voice.answer({"trakt_step":80,"practice_skull":true},"czego zalujesz",false,true).is_empty(),"No training revelations")
	check_social()
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Rozmowa z Kostkiem, relacja, gesty, warianty i granice wiedzy")
	quit(0 if failures.is_empty() else 1)


func check_social():
	var voice := Banter.new()
	var groups := {
		"well":["Siemka Kostku, jak tam?", "co u cb", "jak tma", "jak sie czujes", "hey, what's up?"],
		"doing":["co robisz", "co rb", "co robsiz", "co robissz", "Kostku, siema, co porabiasz?"],
		"day":["jak dzień", "jak ci mija dzień?", "jak ci minął dzień?"],
		"self":["opowiedz coś o sobie","powiedz mi coś o sobie", "opowiedz cos o sobei"],
		"assist":["jak ci mogę pomóc?", "jak moge ci pomc", "can I help you?"],
		"bored":["nudzi mi sie", "nudzi mi se", "nuda", "I'm bored"],
		"miss":["tęskniłeś?", "teskniles za mna", "did you miss me?"],
		"friend":["lubisz mnie", "czy ty mnie lubisz, Kostku?", "lubizs mnie"]
	}
	for topic in groups:
		for phrase in groups[topic]:
			check(voice._topic(Words.normalize(phrase)) == topic,"Unrecognised social phrase " + phrase)
		for step in [30,40,52,53,74,80]:
			for jokes in [true,false]:
				var history := []
				for i in 4:
					# Rebuild the in-memory counters, like leaving the game.
					var restored := Banter.new()
					restored.avoid(history)
					var q := Words.normalize(groups[topic][i % groups[topic].size()])
					var answer := restored.answer({"trakt_step":step},q,false,jokes)
					check(not answer.is_empty() and not answer in history,"Repeated after return %s @ %d" % [topic,step])
					if step < 53: check(not Words.contains_any(Words.normalize(answer),["krol","doradc","lazaret","kostnic","koron"]),"Early confession "+answer)
					if step < 74: check(not "korona pękła" in answer,"Early victory")
					history.append(answer)
	for phrase in ["jak tam dojść", "co robisz z moim złotem", "co u Ruty?", "jak mi możesz pomóc?", "co robisz w zadaniu", "tęsknisz za królem?", "jak ci się podoba hełm", "opowiedz mi o młynie", "czy lubisz miecze", "co jest tam", "siemka", "witaj Kostku", "powtarzasz się", "nie o to pytam", "bredzisz"]:
		check(voice._topic(Words.normalize(phrase)).is_empty(),"Hijacked a different topic " + phrase)
	var early := {"trakt_step":30}
	var choices := Banter.LINES.doing
	voice.avoid([choices[0][2],choices[1][1].to_upper()])
	check(voice.answer(early,"co robisz",false,true) == choices[2][1],"Avoid both translations")
	voice.avoid([choices[1][1],choices[2][1],choices[0][1],choices[3][1]])
	check(voice.answer(early,"co robisz",false,true) == choices[1][1],"Prefer oldest when all heard")
	voice.avoid([])
	check(voice.answer(early,"co robisz",false,true) == choices[2][1],"Resume after clearing history")
	var practice := {"trakt_step":80,"practice_skull":true}
	check(voice.answer(practice,"opowiedz o sobie",false,true) == Banter.LINES.self_practice[0][1],"No mill or palace on practice ground")
	voice.answer({"trakt_step":30,"hp":1,"max_hp":8},"nudzi mi sie",false,true)
	check(voice.mood == "afraid","No jokes while injured")
