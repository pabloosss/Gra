extends PanelContainer

signal close_requested

const Memory := preload("res://skull_memory.gd")
const Dialogue := preload("res://skull_dialogue.gd")
const AI := preload("res://skull_ai.gd")
const Context := preload("res://skull_context.gd")
const View := preload("res://skull_view.gd")
const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")
const Emblems := preload("res://stat_emblems.gd")
const MINT := Color("#91e6d5")

var ai := AI.new()
var voice := preload("res://skull_voice.gd").new()
var skull: View
var heading := Label.new()
var prompts := GridContainer.new()
var dialogue := Dialogue.new()
var refresh := Timer.new()
var _installed_ai := false
var memory_button := Button.new()
var memories := preload("res://skull_memory_panel.gd").new()
var _owner := ""
var _topic := ""
var _asked_step := -1
var _taps := 0
var _tap_delay := 0
var dismiss := Button.new()
var transcript := RichTextLabel.new()
var status := Label.new()
var input_row := HBoxContainer.new()
var entry := LineEdit.new()
var send := Button.new()
var download := Button.new()
var _pending := ""
var _reply := ""
var _cursor := 0.0
var _pause := 0.0
var _revealed := 0
var _progress := ""

func _ready():
	hide()
	name = "SkullChat"
	theme = Style.new()
	z_index = 4
	var frame := Style.surface(Color("#131317f7"),Style.BORDER,16)
	frame.shadow_color = Color("#05040588")
	frame.shadow_size = 8
	add_theme_stylebox_override("panel",frame)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",6)
	add_child(stack)
	var title := HBoxContainer.new()
	stack.add_child(title)
	var emblem := TextureRect.new()
	emblem.texture = Emblems.icon("skull")
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(32,32)
	title.add_child(emblem)
	heading.text = "Kostek"
	heading.add_theme_font_override("font",Style.heading_font())
	heading.add_theme_font_size_override("font_size",23)
	heading.add_theme_color_override("font_color",Style.GOLD)
	heading.size_flags_horizontal = SIZE_EXPAND_FILL
	title.add_child(heading)
	dismiss.pressed.connect(func(): close_requested.emit())
	title.add_child(memory_button)
	memory_button.pressed.connect(toggle_memory)
	title.add_child(dismiss)
	stack.add_child(HSeparator.new())
	transcript.size_flags_vertical = SIZE_EXPAND_FILL
	transcript.scroll_following = true
	transcript.selection_enabled = true
	transcript.add_theme_font_size_override("normal_font_size",16)
	transcript.add_theme_color_override("default_color",Style.PAPER)
	stack.add_child(transcript)
	stack.add_child(memories)
	memories.hide()
	memories.changed.connect(_change_memory)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size",13)
	status.add_theme_color_override("font_color",Style.MUTED)
	prompts.columns = 2
	stack.add_child(prompts)
	for i in 4:
		var question := Button.new()
		question.size_flags_horizontal = SIZE_EXPAND_FILL
		question.add_theme_font_size_override("font_size",13)
		question.add_theme_color_override("font_color",Style.GOLD)
		question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		question.custom_minimum_size.y = 32
		question.pressed.connect(_quick.bind(question))
		prompts.add_child(question)
	stack.add_child(status)
	stack.add_child(input_row)
	entry.size_flags_horizontal = SIZE_EXPAND_FILL
	entry.max_length = 280
	entry.keep_editing_on_text_submit = true
	entry.text_submitted.connect(_send)
	input_row.add_child(entry)
	send.pressed.connect(func(): _send(entry.text))
	input_row.add_child(send)
	download.pressed.connect(_install_pressed)
	stack.add_child(download)
	add_child(refresh)
	refresh.wait_time = 0.40
	refresh.timeout.connect(_refresh_topics)
	add_child(voice)
	add_child(ai)
	ai.answer.connect(_generated)
	ai.failed.connect(_error)
	ai.setup.progress.connect(_progress_changed)
	ai.setup.completed.connect(_installed)
	get_viewport().size_changed.connect(_layout)
	set_process(false)

func _layout():
	var viewport := get_viewport_rect().size
	var small := viewport.y < 620
	size = Vector2(minf(532,viewport.x*0.52),minf(496,viewport.y-134))
	position = Vector2(16,maxf(8,(viewport.y-size.y-108)*0.5)).round()
	transcript.add_theme_font_size_override("normal_font_size",14 if small else 16)
	for button in prompts.get_children():
		button.add_theme_font_size_override("font_size",12 if small else 14)

func toggle_memory():
	if not visible or ai.busy: return
	if memories.visible:
		_show_chat()
		_update_controls()
		return
	_finish_speaking()
	voice.stop()
	skull.react("thinking")
	transcript.hide()
	input_row.hide()
	prompts.hide()
	status.hide()
	download.hide()
	memory_button.text = "Chat" if L.english() else "Rozmowa"
	entry.release_focus()
	memories.show()
	memories.present(get_parent().skull_memory.profile())
	_layout()

func _show_chat():
	memories.hide()
	for control in [transcript,input_row,prompts,status]: control.show()
	memory_button.text = "Memory" if L.english() else "Pamięć"
	_layout()

func _change_memory(key: String, value: Variant):
	if not visible or not memories.visible or _owner != get_parent().panel.wearer.get("character_id",""): return
	var memory: Memory = get_parent().skull_memory
	var ok := memory.change(key,value)
	if key in ["clear","enabled","nickname"]: get_parent().skull_events.last_line = ""
	if key in ["clear","enabled"]:
		entry.clear()
		_pending = ""
		_asked_step = -1
		_topic = ""
		dialogue = Dialogue.new()
		memory.restore_chat(ai,get_parent().panel.wearer.trakt_step)
		_history()
		if key == "clear":
			_taps = 0
			_tap_delay = 0
	var profile := memory.profile()
	if not ok: profile.saved = false
	memories.present(profile)
	skull.react("nod" if ok else "skeptical")

func _quick(button: Button):
	_send(button.text,button.get_meta("intent"))

func _refresh_topics():
	if not visible: return
	if _owner != get_parent().panel.wearer.get("character_id",""):
		close_requested.emit()
		reset()
		return
	var ids := ["help","comment","lore",dialogue.situation(get_parent())]
	for i in ids.size():
		var button := prompts.get_child(i) as Button
		var text := Dialogue.label(ids[i])
		if button.text != text:
			button.set_meta("intent",ids[i])
			button.text = text

func open(view: View):
	var owner: String = get_parent().panel.wearer.get("character_id","")
	if _owner != owner:
		reset()
		get_parent().skull_memory.restore_chat(ai,get_parent().panel.wearer.trakt_step)
	_owner = owner
	skull = view
	skull.set_listening(true)
	dismiss.text = "Close  Esc" if L.english() else "Zamknij  Esc"
	send.text = "Send" if L.english() else "Wyślij"
	entry.placeholder_text = "Ask Kostek…" if L.english() else "Zapytaj Kostka…"
	show()
	_show_chat()
	_refresh_topics()
	refresh.start()
	_update_controls()
	var hello := dialogue.greeting(get_parent())
	if not hello.is_empty():
		_speak(hello)
	elif ai.history.is_empty():
		_speaker(false)
		transcript.add_text("Still here. Go on." if L.english() else "Wciąż tu jestem. Pytaj.")

func _update_controls():
	_installed_ai = ai.setup.is_installed()
	download.visible = not _installed_ai and ai.setup.can_install()
	download.text = ("Cancel download" if L.english() else "Anuluj pobieranie") if ai.setup.is_installing() else (
		"Download Qwen 3.5 9B · 5.7 GB" if L.english() else "Pobierz Qwen 3.5 9B · 5,7 GB")
	download.tooltip_text = "Qwen 3.5 9B Q4_K_M + llama.cpp · Windows x64 · CPU"
	_history()
	_hint()
	entry.grab_focus()
	entry.caret_column = entry.text.length()

func _install_pressed():
	_finish_speaking()
	voice.stop()
	if ai.setup.is_installing():
		ai.setup.cancel()
		_progress = ""
		_update_controls()
	else:
		ai.setup.install()
		_update_controls()

func _progress_changed(message: String):
	_progress = message
	status.text = message

func _installed(success: bool, message: String):
	_progress = "" if success else message
	if not visible or memories.visible: return
	_finish_speaking()
	_update_controls()
	if success:
		_speak("Ah, my thoughts are back. What troubles you?" if L.english() else "O, wróciły mi myśli. Co cię trapi?")

func _speaker(player: bool):
	if transcript.get_total_character_count() > 0:
		transcript.newline()
		transcript.newline()
	transcript.push_color(Style.GOLD if player else MINT)
	transcript.add_text(("You" if L.english() else "Ty") if player else "Kostek")
	transcript.pop()
	transcript.newline()

func _history():
	transcript.clear()
	for message in ai.history:
		_speaker(message.role == "user")
		transcript.add_text(message.content)

func _set_busy(waiting: bool):
	memory_button.disabled = waiting
	send.disabled = waiting
	for button in prompts.get_children(): button.disabled = waiting
	skull.set_thinking(waiting)

func _send(value: String, intent := ""):
	var text := value.strip_edges().left(280)
	if not visible or memories.visible or ai.busy or text.is_empty(): return
	if _owner != get_parent().panel.wearer.get("character_id",""):
		close_requested.emit()
		reset()
		return
	_finish_speaking()
	voice.stop()
	_history()
	_speaker(true)
	transcript.add_text(text)
	_pending = text
	if entry.text.strip_edges() == text: entry.clear()
	entry.grab_focus()
	var previous := ""
	if ai.history.size() >= 2: previous = ai.history[-2].content
	var line := dialogue.answer(get_parent(),text,intent,previous)
	_topic = dialogue.topic
	if not line.is_empty():
		# A question that guesses a spoiler must not seed a later generation.
		ai.remember(text,line,false)
		_speak(line)
		return
	if not _installed_ai:
		line = dialogue.fallback(get_parent())
		_topic = dialogue.topic
		ai.remember(text,line,false)
		_speak(line)
		return
	_set_busy(true)
	status.text = "Kostek is thinking…  ·  Qwen 3.5 9B  ·  Esc to cancel" if L.english() else "Kostek zbiera myśli…  ·  Qwen 3.5 9B  ·  Esc przerywa"
	_asked_step = get_parent().panel.wearer.trakt_step
	ai.ask(text,Context.for_chat(get_parent()))

# The face is a physical target in screen space, independent of resolution
# and FOV. A tap never interrupts an answer or sends a game input.
func _input(event: InputEvent):
	if not visible or memories.visible or not event is InputEventMouseButton: return
	if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT or get_global_rect().has_point(event.position): return
	if not skull.hit_test(event.position): return
	get_viewport().set_input_as_handled()
	if ai.busy or Time.get_ticks_msec() < _tap_delay: return
	_tap_delay = Time.get_ticks_msec()+1200
	_taps += 1
	var lines := ["Ow. That’s my forehead.", "Is someone in there? Yes. Me.", "I’ll bite. I still have the teeth."] if L.english() else [
		"Au. To moje czoło.", "Czy ktoś tu mieszka? Tak. Ja.", "Ugryzę. Zębów mi akurat nie brakuje."]
	dialogue.mood = ["tap","amused","annoyed"][(_taps-1)%3]
	if _reply.is_empty() and get_parent().panel.wearer.hp*3 > get_parent().panel.wearer.max_hp:
		_history()
		_speak(lines[(_taps-1)%lines.size()])
	else: skull.react("tap")
	entry.grab_focus()

func _generated(text: String):
	# A creative reply must not invent a hidden revelation or a price.
	# Replace the corresponding transcript record too, including on reopen.
	var checked := dialogue.review(get_parent(),text,_pending)
	if _asked_step >= 0 and _asked_step != get_parent().panel.wearer.trakt_step:
		# The player may have completed a quest while the model was running.
		# Retain a harmless social answer without carrying it into the new stage.
		if ai.history.size() >= 2:
			ai.history[-1].share = false
			ai.history[-2].share = false
	if checked != text and ai.history.size() >= 2:
		ai.history[-1].content = checked
		ai.history[-1].share = false
		ai.history[-2].share = false
	if checked != text:
		_topic = dialogue.topic
		dialogue.thread.last = _topic
	_speak(checked,checked == text and _asked_step == get_parent().panel.wearer.trakt_step)

func _speak(text: String, free := false):
	if not visible: return
	if _owner != get_parent().panel.wearer.get("character_id",""):
		close_requested.emit()
		reset()
		return
	if not _pending.is_empty():
		var memory: Memory = get_parent().skull_memory
		memory.remember(_pending,text,get_parent().panel.wearer.trakt_step,free,_topic)
	_asked_step = -1
	dialogue.heard(text)
	_pending = ""
	_speaker(false)
	_reply = text
	_cursor = 0.0
	_revealed = 0
	_pause = 0.0
	status.text = "Kostek is speaking…" if L.english() else "Kostek mówi…"
	_set_busy(false)
	_refresh_topics()
	skull.react(dialogue.mood)
	voice.set_volume(get_parent().panel.prefs.option("skull_volume") * (0.72 if dialogue.mood == "whisper" else 1.0))
	voice.whisper()
	skull.set_talking(true)
	set_process(true)

func _process(delta: float):
	if _pause > 0.0:
		_pause -= delta
		if _pause > 0.0: return
		skull.set_talking(true)
	_cursor += 46.0*delta
	var count := mini(_reply.length(),int(_cursor))
	if count <= _revealed: return
	var segment := _reply.substr(_revealed,count-_revealed)
	transcript.add_text(segment)
	skull.articulate(segment)
	if "." in segment or "?" in segment or "!" in segment or "…" in segment:
		_pause = 0.17
		skull.set_talking(false)
	_revealed = count
	if count >= _reply.length(): _finish_speaking()

func _finish_speaking():
	set_process(false)
	skull.set_talking(false)
	_reply = ""
	_hint()

func _hint():
	if not get_parent().skull_memory.saved:
		status.text = "Could not save memories locally." if L.english() else "Nie udało się zapisać pamięci na tym komputerze."
	elif not _progress.is_empty():
		status.text = _progress
	elif not _installed_ai:
		status.text = "Game guide  ·  Free chat needs Qwen 3.5 9B in ai/" if L.english() else "Wiedza z gry  ·  Do swobodnej rozmowy dodaj Qwen 3.5 9B w ai/"
		if download.visible: status.text = "Game guide  ·  The world keeps moving" if L.english() else "Wiedza z gry  ·  Gra trwa podczas rozmowy"
	else:
		status.text = "Qwen 3.5 9B  ·  Enter to send  ·  The world keeps moving" if L.english() else "Qwen 3.5 9B  ·  Enter wysyła  ·  Gra trwa podczas rozmowy"

func _error(message: String):
	_set_busy(false)
	_history()
	if entry.text.is_empty(): entry.text = _pending
	_pending = ""
	entry.caret_column = entry.text.length()
	status.text = message

func close():
	if not visible: return
	refresh.stop()
	memories.hide()
	skull.set_listening(false)
	if ai.busy:
		ai.stop()
		_error("")
	_finish_speaking()
	voice.stop()
	entry.release_focus()
	hide()

func reset():
	close()
	ai.stop()
	ai.history.clear()
	_owner = ""
	_asked_step = -1
	_topic = ""
	_taps = 0
	_tap_delay = 0
	_pending = ""
	dialogue = Dialogue.new()
	transcript.clear()
	entry.clear()
