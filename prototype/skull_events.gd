extends Node

## Local, read-only reactions. Keep observing deaths when Kostek is in the bag,
## but only animate and speak while he owns the hand and the chat is closed.
const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")
const Field := preload("res://skull_field.gd")
const Bindings := preload("res://bindings.gd")
const Journey := preload("res://journey.gd")
const Quests := preload("res://quests.gd")
const Lore := preload("res://skull_memories.gd")
const Voice := preload("res://skull_voice.gd")
const COOLDOWN := 16.0
const AFTER_DEATH := 90.0

var last_line := ""
var voice := Voice.new()
var caption := Label.new()
var _spoken := {}
var _cooldown := 0.0
var _held := 0.0
var _scan := 0.0
var _wounded := false
var _warning_delay := 0.0
var _dead := false
var _death_time := 0.0
var _foe := ""
var _had_potion := false
var _speech_time := 0.0
var _duration := 0.0

func _ready():
	name = "SkullEvents"
	add_child(voice)
	add_child(caption)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_stylebox_override("normal",Style.surface(Color("#131317e6"),Style.BORDER,12))
	caption.add_theme_color_override("font_color",Color("#b7f4e3"))
	caption.add_theme_font_size_override("font_size",16)
	caption.hide()
	caption.minimum_size_changed.connect(func(): caption.size.y = 0)
	var hud = get_parent().hud
	hud.location_card.resized.connect(_layout)
	hud.resized.connect(_layout)
	hud.top_cards.append(caption)
	_layout()

func _exit_tree():
	if is_instance_valid(get_parent().hud): get_parent().hud.top_cards.erase(caption)

func _layout():
	var hud = get_parent().hud
	var corner: Rect2 = hud.location_card.get_rect()
	caption.position = Vector2(corner.position.x,corner.end.y+8)
	caption.size = Vector2(minf(415,hud.size.x*0.49),0)

func reset():
	silence()
	_spoken.clear()
	_cooldown = 0.0
	_warning_delay = 0.0
	_wounded = false
	_dead = false
	_death_time = 0.0
	_foe = ""
	_had_potion = false
	last_line = ""
	caption.text = ""

func silence():
	_held = 0.0
	_scan = 0.0
	_end_line()

func _end_line():
	if not caption.visible: return
	caption.hide()
	voice.stop()
	var game := get_parent()
	if game.skull and not game.chatting(): game.skull.set_talking(false)

func recent_death() -> bool:
	return _death_time > 0.0

func after_death() -> String:
	if not recent_death():
		return _say("Nie widziałem twojej ostatniej śmierci. Własną też pamiętam jak przez mgłę.",
			"I missed your last death. Mine's a little hazy too.")
	# Proximity isn't proof of a kill. Never invent the killer from the snapshot.
	var advice := ""
	if not _foe.is_empty():
		advice = _say("Kiedy padłeś, najbliżej był %s. ","Closest when you fell was %s. ") % Field.enemy_name(_foe)
		match _foe:
			"warden","overseer":
				return advice + _say("Gdy bierze zamach, wybiegnij z kręgu. Po ciosie twoja kolej.",
					"Leave the circle as he winds up. After the blow it's your turn.")
			"orc_archer","orc_mage":
				return advice + _say("Zejdź z linii strzału albo schowaj się za murem.",
					"Sidestep the shot or get behind a wall.")
	if _had_potion:
		return advice + Bindings.format(_say("Mikstura została w torbie. Następnym razem wypij ją wcześniej [Q]. Proszę.",
			"You still had a potion in your bag. Drink it sooner next time [Q]. Please."))
	return advice + _say("Skończyły ci się mikstury. Uzupełnij zapas, zanim ruszymy w drogę.",
		"You were out of potions. Stock up before we head out.")

static func _say(pl: String, en: String) -> String:
	return en if L.english() else pl

func _process(delta: float):
	var game := get_parent()
	var p: Dictionary = game.panel.wearer
	if not game.panel.in_session or not p.has("hp"):
		silence()
		return
	if p.hp <= 0:
		if not _dead:
			_warning_delay = 0.0
			_foe = Field.nearest(game).get("kind","")
			_had_potion = p.potions > 0
			_death_time = AFTER_DEATH
			_cooldown = 0.0
			_wounded = false
			_dead = true
			_spoken.erase("alive")
		silence()
		return
	_dead = false
	_death_time = maxf(0.0,_death_time-delta)
	_cooldown = maxf(0.0,_cooldown-delta)
	_warning_delay = maxf(0.0,_warning_delay-delta)
	if p.hp*2 >= p.max_hp: _wounded = false
	if not game.skull or not game.skull.visible or not game.hud.visible or game.panel.visible or game.chatting() or game.treasure_toast.visible:
		silence()
		return
	_held += delta
	if caption.visible:
		_speech_time += delta
		var letters := int(_speech_time*32)
		var prev := int((_speech_time-delta)*32)
		if letters > prev and prev < last_line.length():
			game.skull.articulate(last_line.substr(prev,letters-prev))
		if letters >= last_line.length(): game.skull.set_talking(false)
		caption.modulate.a = clampf((_duration-_speech_time)*3.0,0.0,1.0)
		if _speech_time >= _duration: _end_line()
	if _held < 0.45: return
	# A health warning may interrupt a joke. Rearm only after recovery.
	if p.hp*10 <= p.max_hp*3:
		if not _wounded and _warning_delay <= 0.0:
			_wounded = true
			_warning_delay = 10.0
			if p.potions > 0:
				_speak("danger",Bindings.format(_say("Wypij miksturę [Q]! Nie zostawiaj mnie tu w błocie.",
					"Drink a potion [Q]! Don't leave me here in the mud.")))
			else:
				_speak("danger",_say("Ani kropli w torbie. Wycofaj się! Do ognia w osadzie!",
					"Not a drop left. Fall back! To the fire in town!"))
		return
	if _cooldown > 0.0: return
	_scan -= delta
	if _scan > 0.0: return
	_scan = 0.35
	_observe(game,p)

func _observe(game: Node, p: Dictionary):
	if recent_death() and not _spoken.has("alive"):
		_once("alive","relief","Oddychasz… Dobrze. Znaczy, kto by mnie teraz nosił?",
			"You're breathing… Good. I mean, who else would carry me?")
		return
	var foe := Field.nearest(game)
	if foe.get("kind","") == "skeleton" and not _spoken.has("bones"):
		_once("bones","amused","Moment… Chyba znam tego skurwysyna.","Wait… I think I know that bastard.")
		return
	var region := Journey.region(p.p)
	if region == "Cmentarz przy rozstajach" and not _spoken.has("home"):
		_once("home","amused","Ach, rodzinne strony.","Ah, the old family plot.")
		return
	# Old save keys may coexist with a new campaign. Never mix accounts of the mill.
	var q: Dictionary = {} if p.has("trakt_step") else p.get("quests",{})
	if not _spoken.has("royal") and Lore.knows(p,"confession") and not Lore.knows(p,"crown"):
		_once("royal","royal","Tak jest, Wasza Wysokość… Co? Nic nie mówiłem.",
			"Yes, Your Majesty… What? I didn't say anything.")
	elif Quests.progress(q,Quests.RAID) == 4 and not _spoken.has("order"):
		_once("order","sad","„O świcie rozdać chleb”… Pokaż to Warcie. Teraz.",
			"“Hand out the bread at dawn”… Show it to Warta. Now.")
	elif Quests.progress(q,"Strazniczka") == 3 and not _spoken.has("wax"):
		_once("wax","curious","Pusty grób. I komu tu tak ciekł wosk?",
			"An empty grave. Who was dripping wax all over it?")
	elif Quests.progress(q,"Zielarka") == 1 and not _spoken.has("blood"):
		_once("blood","sad","Czarna krew… Ruta miała rację. Uważaj na popielniki.",
			"Black blood… Ruta was right. Watch out for ash walkers.")
	elif Quests.progress(q,"Kupiec") == 4 and not _spoken.has("bread"):
		_once("bread","annoyed","Trzy nacięcia. Obiecaj mi, że nie spróbujesz nawet skórki.",
			"Three cuts. Promise you won't taste even the crust.")
	elif game.nearby_site == "Kupiec" and Lore.knows(p,"receipt") and not Lore.knows(p,"store") and not _spoken.has("receipt"):
		_once("receipt","curious","Pokaż mu kwit. Niech sam policzy kreski.",
			"Show him the receipt. Let him count the marks himself.")
	elif game.nearby_site == "Kupiec" and Lore.knows(p,"store") and not Lore.knows(p,"oven") and not _spoken.has("store"):
		_once("store","sad","Dwanaście kresek, jedenaście worków. Zajrzyj pod ławę przy piecu.",
			"Twelve marks, eleven sacks. Look under the bench by the oven.")
	elif game.nearby_site == "Strazniczka" and Lore.knows(p,"crown") and not _spoken.has("quiet"):
		_once("quiet","relief","Słyszysz? Tylko skrzypienie bramy. Jak mi tego brakowało.",
			"Hear that? Just the gate creaking. How I've missed that.")
	elif game.nearby_site == "Kupiec" and not _spoken.has("buy") and not Lore.knows(p,"receipt"):
		_once("buy","curious","Pokaż, co chcesz kupić. Byle po cichu. Dobromir ma dobry słuch.",
			"Show me what you want to buy. Quietly. Dobromir has sharp ears.")
	elif game.nearby_site == "Zielarka" and p.hp < p.max_hp and not _spoken.has("heal"):
		_once("heal","sad","Poproś Rutę, żeby zerknęła na tę ranę. Dla mojego spokoju.",
			"Ask Ruta to take a look at that wound. For my peace of mind.")
	elif p.p.distance_to(game.bell_site) <= 9.0 and not _spoken.has("bell"):
		_once("bell","curious","Delikatnie z tym dzwonem. W środku mam niezłe echo.",
			"Easy on that bell, will you? It echoes in here.")
	elif region == "Spalony Młyn" and not _spoken.has("mill"):
		_once("mill","sad","Czujesz tę mąkę? Dziwne. Ja też. A przecież nie mam nosa.",
			"Smell the flour? Odd. So do I. And I haven't got a nose.")
	elif region == Journey.Cave.TITLE and not _spoken.has("mine"):
		_once("mine","danger","Zanim pójdziemy dalej… pamiętasz drogę do wyjścia, prawda?",
			"Before we go any further… you remember the way out, right?")
	elif _held > 25.0 and foe.is_empty() and not _spoken.has("question"):
		_once("question","curious","A ty? Czego byś się bał, gdybyś już raz umarł?",
			"What about you? What would you fear if you'd died once already?")

func _once(id: String, mood: String, pl: String, en: String):
	_spoken[id] = true
	_speak(mood,_say(pl,en))

func _speak(mood: String, line: String):
	var game := get_parent()
	last_line = line
	_cooldown = COOLDOWN
	_speech_time = 0.0
	_duration = maxf(3.2,1.6+line.length()/22.0)
	_layout()
	caption.text = "Kostek   ·   " + line
	caption.modulate.a = 1.0
	caption.show()
	voice.set_volume(game.panel.prefs.option("skull_volume"))
	voice.whisper()
	game.skull.react(mood)
	game.skull.set_talking(true)
