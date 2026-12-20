extends Node

## Only urgent health warnings can interrupt combat when the skull is stowed.
const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")
const Field := preload("res://skull_field.gd")
const Bindings := preload("res://bindings.gd")
const Journey := preload("res://journey.gd")
const Sites := preload("res://corruption_sites.gd")
const Voice := preload("res://skull_voice.gd")
const COOLDOWN := 16.0
const AFTER_DEATH := 90.0
const MOMENT_LIFETIME := 14.0
enum Moment { NONE, RESCUE, LAST_BOTTLE, LEVEL }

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
var _previous_hp := -1
var _previous_potions := -1
var _previous_xp := -1
var _moment := Moment.NONE
var _moment_left := 0.0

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
	_forget_moment()
	_spoken.clear()
	_cooldown = 0.0
	_warning_delay = 0.0
	_wounded = false
	_dead = false
	_death_time = 0.0
	_foe = ""
	_had_potion = false
	last_line = ""

func silence():
	_held = 0.0
	_scan = 0.0
	_end_line()

func _end_line():
	if not caption.visible: return
	caption.hide()
	caption.text = ""
	voice.stop()
	if get_parent().skull and not get_parent().chatting(): get_parent().skull.set_talking(false)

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
			"warden","overseer","Martwy Król","Strażnik Młyna":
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

# Keep one short-lived observation while the hero has both hands busy.
# Never infer a rescue merely from loading a save, buying or selling a flask.
func _forget_moment():
	_previous_hp = -1
	_previous_potions = -1
	_previous_xp = -1
	_moment = Moment.NONE
	_moment_left = 0.0

func _track_changes(p: Dictionary, delta: float):
	var xp: int = p.get("xp",0)
	_moment_left -= delta
	if _moment_left <= 0 or p.hp*2 < p.max_hp or (_moment == Moment.LAST_BOTTLE and p.potions > 0):
		_moment = Moment.NONE
	if _previous_hp >= 0 and p.hp*2 >= p.max_hp:
		# Withdraw a stale warning even when this is not the first rescue.
		if _wounded: _end_line()
		if p.potions < _previous_potions and p.hp > _previous_hp:
			if _previous_hp*10 <= p.max_hp*3 and not _spoken.has("rescue"):
				_moment = Moment.RESCUE
				_moment_left = MOMENT_LIFETIME
				if _wounded: _cooldown = minf(_cooldown,3.0)
			elif p.potions == 0 and not _spoken.has("empty"):
				_moment = Moment.LAST_BOTTLE
				_moment_left = MOMENT_LIFETIME
		elif xp > _previous_xp and _moment == Moment.NONE and Journey.level(xp) > Journey.level(_previous_xp):
			_moment = Moment.LEVEL
			_moment_left = MOMENT_LIFETIME
	_previous_hp = p.hp
	_previous_potions = p.potions
	_previous_xp = xp

func _process(delta: float):
	var game := get_parent()
	var p: Dictionary = game.panel.wearer
	if not game.panel.in_session or not p.has("hp") or p.get("trakt_step",0) < 30 or game.scene.visible:
		_forget_moment()
		silence()
		return
	if p.hp <= 0:
		if not _dead:
			_forget_moment()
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
	_track_changes(p,delta)
	if p.hp*2 >= p.max_hp: _wounded = false
	var held: bool = game.skull and game.skull.visible
	if game.panel.visible or game.chatting() or game.treasure_toast.visible:
		silence()
		return
	_held = _held + delta if held else 0.0
	if caption.visible:
		_speech_time += delta
		var letters := int(_speech_time*32)
		var prev := int((_speech_time-delta)*32)
		if held and letters > prev and prev < last_line.length():
			game.skull.articulate(last_line.substr(prev,letters-prev))
		if held and letters >= last_line.length(): game.skull.set_talking(false)
		caption.modulate.a = clampf((_duration-_speech_time)*3.0,0.0,1.0)
		if _speech_time >= _duration: _end_line()
	if held and _held < 0.45: return
	# A health warning may interrupt a joke. Rearm only after recovery.
	if p.hp*10 <= p.max_hp*3:
		if not _wounded and _warning_delay <= 0.0:
			_wounded = true
			_warning_delay = 10.0
			if game.in_refuge and not p.get("practice_skull",false):
				if game.nearby_site == "Zielarka":
					_speak("danger",_say("Ruta jest tuż obok. Pokaż jej ranę, proszę.",
						"Ruta’s right here. Please, show her the wound."))
				else:
					_speak("danger",_say("Już za bramą. Chodź do ognia, odpocznij.",
						"We’re inside the gates. Come rest at the fire."))
			elif p.potions > 0:
				_speak("danger",Bindings.format(_say("Mikstura [Q]! Teraz. Zostań ze mną.",
					"Potion [Q]! Now. Stay with me.")))
			else:
				_speak("danger",_say("Ani kropli w torbie. Wycofaj się! Do ognia w osadzie!",
					"Not a drop left. Fall back! To the fire in town!"))
		return
	if not held: return
	# A sentry can come into view after the first cemetery whisper.
	# Wait for the line to finish, but don't wait out a full idle cooldown.
	if _cooldown > 0.0 and (caption.visible or p.trakt_step != 50 or _spoken.has("sentry")): return
	_scan -= delta
	if _scan > 0.0: return
	_scan = 0.35
	_observe(game,p)

func _observe(game: Node, p: Dictionary):
	var step: int = p.trakt_step
	var region := Journey.region(p.p)
	var foe := Field.nearest(game)
	var skeleton: bool = foe.get("kind","") == "skeleton"
	var cemetery := region == "Cmentarz przy rozstajach"
	if step == 50 and cemetery and skeleton and not _spoken.has("sentry"):
		_once("sentry","lookout","Wartownik. Schowaj mnie. Kiedy uniesie miecz, zejdź mu z drogi.",
			"Sentry. Put me away. When he lifts his sword, step aside.")
		return
	if _cooldown > 0.0 or game.skull_memory.prefers_quiet(): return
	var jokes: bool = game.skull_memory.likes_jokes() and (step < 40 or step >= 75)
	if recent_death() and not _spoken.has("alive"):
		if jokes:
			_once("alive","relief","Oddychasz… Dobrze. Znaczy, kto by mnie teraz nosił?",
				"You're breathing… Good. I mean, who else would carry me?")
		else:
			_once("alive","sigh","Oddychasz. Siedziałem cicho i czekałem na ten dźwięk.",
				"You're breathing. I sat very still, waiting for that sound.")
		return
	if cemetery and step in [50,51,52]:
		if step == 50 and not _spoken.has("graves"):
			_once("graves","whisper","Ciszej. Między grobami dźwięk niesie się aż do kostnicy.",
				"Softly. Between these graves, sound carries all the way to the mortuary.")
		elif step >= 51 and p.p.distance_to(Sites.SITES[51]) < 6.0:
			if step == 51 and not _spoken.has("drawer"):
				_once("drawer","shiver","Mosiężna dłoń. Wiem, jak się otwiera tę szufladę. Skąd ja to wiem?",
					"The brass hand. I know how to open that drawer. How do I know that?")
			elif step == 52 and not _spoken.has("notes"):
				_once("notes","whisper","Przytrzymaj kartkę. Chcę jeszcze raz przeczytać to o chłopcu.",
					"Hold the page still. I want to read the part about the boy again.")
		return
	if foe.is_empty() and _moment != Moment.NONE:
		_respond_to_change(p,jokes)
		return
	if skeleton and jokes and not _spoken.has("bones"):
		_once("bones","amused","Spójrz na jego zęby. Mamy ten sam zgryz.","Look at his teeth. He's got my overbite.")
		return
	if cemetery and jokes and not _spoken.has("home"):
		_once("home","amused","Ach, rodzinne strony.","Ah, the old family plot.")
		return
	if not _spoken.has("royal") and step >= 53 and step < 74:
		_once("royal","royal","Tak jest, Wasza Wysokość… Nie. Już nie.","Yes, Your Majesty… No. Not anymore.")
	elif step == 31 and game.nearby_site == "Kupiec" and not _spoken.has("receipt"):
		_once("receipt","curious","Pokaż mu kwit. Patrz, na którym słowie się zatnie.","Show him the receipt. Watch which word trips him up.")
	elif step == 33 and not _spoken.has("sacks"):
		_once("sacks","warning","Jedenaście. Przeliczyłbym jeszcze raz, ale widzę, że też ci się nie zgadza.","Eleven. I'd count again, but I can see you’re one short too.")
	elif step == 40 and not _spoken.has("meal"):
		_once("meal","sad","Daj mu chwilę. Pamięta, komu podał każdą kromkę.","Give him a moment. He remembers every slice.")
	elif step == 74 and not _spoken.has("peace"):
		_once("peace","warm","Poczekaj. Chcę przez chwilę posłuchać tej wody.","Wait. I want to listen to the water for a while.")
	elif step == 76 and p.p.distance_to(game.hearth_site) <= 4.0 and not _spoken.has("feast"):
		_once("feast","warm","Ta podstawka… Zabierzemy ją? Ktoś się napracował, żebym widział wasze twarze.",
			"That little stand… Can we keep it? Someone went to all that trouble so I could see your faces.")
	elif game.nearby_site == "Kupiec" and p.potions == 0 and not _spoken.has("stock"):
		_once("stock","skeptical","Zanim pójdziemy, spytaj Dobromira o mikstury. W torbie już żadnej nie ma.",
			"Before we go, ask Dobromir for potions. There aren't any left in your bag.")
	elif game.nearby_site == "Kupiec" and not _spoken.has("buy"):
		_once("buy","curious","Pokaż, co chcesz kupić. Byle po cichu. Dobromir ma dobry słuch.",
			"Show me what you want to buy. Quietly. Dobromir has sharp ears.")
	elif game.nearby_site == "Zielarka" and p.hp < p.max_hp and not _spoken.has("heal"):
		_once("heal","sad","Poproś Rutę, żeby zerknęła na tę ranę. Dla mojego spokoju.",
			"Ask Ruta to take a look at that wound. For my peace of mind.")
	elif jokes and p.p.distance_to(game.bell_site) <= 9.0 and not _spoken.has("bell"):
		_once("bell","curious","Delikatnie z tym dzwonem. W środku mam niezłe echo.",
			"Easy on that bell, will you? It echoes in here.")
	elif region == "Spalony Młyn" and step >= 75 and not _spoken.has("rebuilt"):
		_once("rebuilt","warm","Kiedyś słyszałem tu tylko szczury. Teraz ktoś wbija gwoździe. Posłuchaj.",
			"I used to hear nothing but rats here. Now someone's hammering in nails. Listen.")
	elif region == "Spalony Młyn" and step < 75 and not _spoken.has("mill"):
		if jokes:
			_once("mill","sad","Czujesz tę mąkę? Dziwne. Ja też. A przecież nie mam nosa.",
				"Smell the flour? Odd. So do I. And I haven't got a nose.")
		else:
			_once("mill","whisper","Z tej strony młyna widać niebo. Spod podłogi widziałem tylko buty.",
				"From this side of the mill I can see the sky. From under the floor, all I saw was boots.")
	elif region == Journey.Cave.TITLE and not _spoken.has("mine"):
		_once("mine","danger","Zanim pójdziemy dalej… pamiętasz drogę do wyjścia, prawda?",
			"Before we go any further… you remember the way out, right?")
	elif _held > 25.0 and foe.is_empty() and not _spoken.has("question") and step < 40:
		_once("question","curious","A ty? Czego byś się bał, gdybyś już raz umarł?",
			"What about you? What would you fear if you'd died once already?")

func _respond_to_change(p: Dictionary, jokes: bool):
	match _moment:
		Moment.RESCUE:
			var nick: String = get_parent().skull_memory.nickname()
			var prefix := nick + "… " if not nick.is_empty() else ""
			if p.potions == 0:
				_spoken["empty"] = true
				_once("rescue","sigh",prefix+"Oddech wraca. Dobrze… To była ostatnia fiolka.",
					prefix+"Your breathing's steady again. Good… That was the last vial.")
			else:
				_once("rescue","relief",prefix+"Raz… dwa… Już dobrze. Liczyłem twoje oddechy.",
					prefix+"One… two… You're all right. I was counting your breaths.")
		Moment.LAST_BOTTLE:
			_once("empty","skeptical","Ostatnia fiolka. Zajrzyjmy do Dobromira, póki możemy tam dojść.",
				"Last vial. Let's visit Dobromir while we can still walk there.")
		Moment.LEVEL:
			if jokes and not _spoken.has("bow"):
				_once("bow","bow","Kolejny poziom! Należy ci się ukłon. Głębiej nie dam rady.",
					"Another level! You deserve a bow. That's as low as I can go.")
			elif not _spoken.has("growth"):
				_once("growth","warm","Kolejny poziom. Masz więcej sił i many. Dobrze mi z tobą po drodze.",
					"Another level. More health and mana. I'm glad we travel together.")
			else:
				# A silent nod is enough on subsequent levels.
				get_parent().skull.react("nod")
	_moment = Moment.NONE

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
	var volume: float = game.panel.prefs.option("skull_volume")
	voice.set_volume(volume*0.7 if mood == "whisper" else volume)
	voice.whisper()
	if game.skull and game.skull.visible:
		game.skull.react(mood)
		game.skull.set_talking(true)
