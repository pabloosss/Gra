extends SceneTree

const Opinion := preload("res://skull_opinion.gd")
const Story := preload("res://corruption_script.gd")
const Words := preload("res://skull_words.gd")
const SECRETS := {
	31:["dwanascie workow","twelve sacks"],
	33:["jedenascie","eleven"],
	40:["kazdy jadl","everyone ate"],
	41:["nie czuje palcow","felt his fingers"],
	43:["dwie porcje","two helpings","powroz","rope"],
	44:["rygl","krata opadla","bolts","portcullis"],
	50:["oba skrzydla","both gates","kostnic","mortuary"],
	51:["mosiez","brass hand","lazaret","infirmary"],
	52:["chlopiec","boy "],
	53:["doradc","adviser","krol ","koron","crown","the king","scieto","beheaded","trial"],
	63:["sztandar","banner"],
	64:["odlamek","shard"],
	74:["korona pekla","crown shattered"],
	76:["uczty","supper","podstawk","little stand"],
	80:["gornik","kilof","picks","miner","wyrobisk","my seal","my stamp"]
}
var failures := PackedStringArray()

func check(ok: bool, why: String):
	if not ok: failures.append(why)

func _initialize():
	for english in [false,true]:
		var seen := {}
		for step in Story.STEPS:
			var p := {"trakt_step":step}
			var views := Opinion.views(p,english)
			var why := Opinion.why(p,english)
			if step < 30:
				check(views.is_empty() and why.is_empty(),"No early access at %s" % step)
				continue
			check(views.size() >= 3,"Few views at %s" % step)
			views.append(why)
			for line in views:
				var text := Words.normalize(line)
				check(not seen.has(text),"Duplicate %s" % line)
				seen[text] = step
				check(not text.is_empty() and line.length() < 165 and "[" not in line,"Bad line %s" % line)
				check(line != Story.objective(step) and line != Story.hint(step),"Journal line %s" % line)
				for limit in SECRETS:
					if step < limit: check(not Words.contains_any(text+" ",SECRETS[limit]),"Early disclosure at %d, before %d, %s" % [step,limit,line])
		var practice := {"trakt_step":30,"practice_skull":true}
		var test_lines := Opinion.views(practice,english)
		check(test_lines.size() >= 3 and not Opinion.why(practice,english).is_empty(),"No training dialogue")
		practice.trakt_step = 80
		check(test_lines == Opinion.views(practice,english),"Practice ignores campaign")
		check(Opinion.views({"trakt_step":50},english).size() >= 4,"Four stances on the order")
		var mine := {"trakt_step":80,"expedition":{"state":"active"}}
		var active := Opinion.why(mine,english)
		mine.expedition.state = "ready"
		check(active != Opinion.why(mine,english),"Reason reflects contract")
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Opinie i motywy Kostka na wszystkich etapach, PL i EN")
	quit(0 if failures.is_empty() else 1)
