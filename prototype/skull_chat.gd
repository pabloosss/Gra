extends PanelContainer

signal close_requested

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
var prompts := HBoxContainer.new()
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
	stack.add_theme_constant_override("separation",8)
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
	title.add_child(dismiss)
	stack.add_child(HSeparator.new())
	transcript.size_flags_vertical = SIZE_EXPAND_FILL
	transcript.scroll_following = true
	transcript.selection_enabled = true
	transcript.add_theme_font_size_override("normal_font_size",16)
	transcript.add_theme_color_override("default_color",Style.PAPER)
	stack.add_child(transcript)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size",13)
	status.add_theme_color_override("font_color",Style.MUTED)
	stack.add_child(prompts)
	for i in 3:
		var question := Button.new()
		question.size_flags_horizontal = SIZE_EXPAND_FILL
		question.add_theme_font_size_override("font_size",13)
		question.add_theme_color_override("font_color",Style.GOLD)
		question.pressed.connect(func(): _send(question.text))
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
	add_child(voice)
	add_child(ai)
	ai.answer.connect(_speak)
	ai.failed.connect(_error)
	ai.setup.progress.connect(_progress_changed)
	ai.setup.completed.connect(_installed)
	get_viewport().size_changed.connect(_layout)
	set_process(false)

func _layout():
	var viewport := get_viewport_rect().size
	size = Vector2(minf(478,viewport.x*0.49),minf(440,viewport.y-164))
	position = Vector2(18,(viewport.y-size.y-96)*0.5).round()

func open(view: View):
	skull = view
	dismiss.text = "Close  Esc" if L.english() else "Zamknij  Esc"
	send.text = "Send" if L.english() else "Wyślij"
	entry.placeholder_text = "Ask Kostek…" if L.english() else "Zapytaj Kostka…"
	var examples := ["Where am I?","What now?","Who are you?"] if L.english() else ["Gdzie jestem?","Co dalej?","Kim jesteś?"]
	for i in examples.size(): prompts.get_child(i).text = examples[i]
	show()
	_layout()
	_update_controls()
	if input_row.visible and ai.history.is_empty():
		_speak("Go on, I'm all ears. Well, I used to be." if L.english() else "Pytaj śmiało. Zamieniam się w słuch. Uszy już dawno odpadły.")

func _update_controls():
	var ready := ai.setup.is_installed()
	input_row.visible = ready
	prompts.visible = ready
	download.visible = not ready and ai.setup.can_install()
	download.text = ("Cancel download" if L.english() else "Anuluj pobieranie") if ai.setup.is_installing() else (
		"Download AI · 1.73 GB" if L.english() else "Pobierz AI · 1,73 GB")
	_history()
	if ready:
		_hint()
		entry.grab_focus()
		entry.caret_column = entry.text.length()
	else:
		transcript.add_text("Kostek")
		transcript.newline()
		transcript.add_text("Lend me a brain, will you? I've got plenty of room." if L.english() else "Pożyczysz mi trochę rozumu? Miejsca w środku mam aż nadto.")
		transcript.newline()
		transcript.newline()
		if ai.setup.can_install():
			transcript.add_text("Download Bielik and llama.cpp once. Replies are generated on your computer. You can keep playing while the files download." if L.english() else "Pobierz raz model Bielik i silnik llama.cpp. Odpowiedzi powstają na Twoim komputerze. Podczas pobierania możesz zamknąć okno i grać dalej.")
			status.text = _progress
		else:
			status.text = "Place Bielik and llama-server in ai/ next to the game." if L.english() else "Umieść model Bielik i llama-server w katalogu ai/ przy grze. Automatyczne pobieranie wymaga Windows x64."

func _install_pressed():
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
	_progress = message
	if not visible: return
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
	send.disabled = waiting
	for button in prompts.get_children(): button.disabled = waiting
	skull.set_thinking(waiting)

func _send(value: String):
	var text := value.strip_edges()
	if not visible or not input_row.visible or ai.busy or text.is_empty(): return
	_finish_speaking()
	_history()
	_speaker(true)
	transcript.add_text(text)
	_pending = text
	if entry.text.strip_edges() == text: entry.clear()
	_set_busy(true)
	status.text = "Kostek is thinking…" if L.english() else "Kostek zbiera myśli…"
	entry.grab_focus()
	ai.ask(text,Context.describe(get_parent()))

func _speak(text: String):
	if not visible: return
	_pending = ""
	_speaker(false)
	_reply = text
	_cursor = 0.0
	_revealed = 0
	_pause = 0.0
	status.text = "Kostek is speaking…" if L.english() else "Kostek mówi…"
	_set_busy(false)
	skull.set_talking(true)
	set_process(true)

func _process(delta: float):
	if _pause > 0.0:
		_pause -= delta
		if _pause > 0.0: return
		skull.set_talking(true)
	_cursor += 37.0*delta
	var count := mini(_reply.length(),int(_cursor))
	if count <= _revealed: return
	var segment := _reply.substr(_revealed,count-_revealed)
	transcript.add_text(segment)
	if "." in segment or "?" in segment or "!" in segment or "…" in segment:
		_pause = 0.17
		skull.set_talking(false)
	for index in range(_revealed,count): voice.say_syllable(_reply,index)
	_revealed = count
	if count >= _reply.length(): _finish_speaking()

func _finish_speaking():
	set_process(false)
	skull.set_talking(false)
	_reply = ""
	_hint()

func _hint():
	status.text = "Local AI  ·  Enter to send  ·  The world keeps moving" if L.english() else "Lokalne AI  ·  Enter wysyła  ·  Gra trwa podczas rozmowy"

func _error(message: String):
	_set_busy(false)
	_history()
	if entry.text.is_empty(): entry.text = _pending
	_pending = ""
	entry.caret_column = entry.text.length()
	status.text = message

func close():
	if not visible: return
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
	transcript.clear()
	entry.clear()
