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
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Rozmowa z Kostkiem, relacja, gesty, warianty i granice wiedzy")
	quit(0 if failures.is_empty() else 1)
