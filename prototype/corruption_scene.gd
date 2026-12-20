extends PanelContainer
## Authored conversations work with no local model and muted audio.
signal finished(step: int, confirmed: bool)
const Story := preload("res://corruption_script.gd")
const Style := preload("res://crypt_theme.gd")
const L := preload("res://language.gd")
var evidence := preload("res://evidence_board.gd").new()
var speaker := Label.new()
var words := Label.new()
var next := Button.new()
var back := Button.new()
var page := Label.new()
var voice := preload("res://skull_voice.gd").new()
var step := -1
var lines := []
var index := 0
var relic: Node
var age := 0.0
var forced := false
var field_title := ""

func _ready():
	hide()
	theme = Style.new()
	z_index = 6
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	grow_vertical = GROW_DIRECTION_BEGIN
	add_theme_stylebox_override("panel",Style.surface(Color("#100f14f9"),Style.BORDER,16))
	var box := VBoxContainer.new()
	add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	speaker.add_theme_font_override("font",Style.heading_font())
	speaker.add_theme_font_size_override("font_size",22)
	speaker.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(speaker)
	page.add_theme_color_override("font_color",Style.MUTED)
	row.add_child(page)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_font_size_override("font_size",17)
	words.add_theme_color_override("font_color",Style.PAPER)
	words.custom_minimum_size.y = 56
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(words)
	box.add_child(evidence)
	evidence.examined.connect(_finding)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(buttons)
	buttons.add_child(back)
	back.pressed.connect(cancel)
	buttons.add_child(next)
	Style.primary(next)
	next.pressed.connect(advance)
	add_child(voice)
	set_process(false)
	get_viewport().size_changed.connect(layout)

func layout():
	var half := minf(339,get_viewport_rect().size.x*0.46)
	offset_left = -half
	offset_right = half
	offset_bottom = -18
	offset_top = -19

# Field notes are public scenery. They never confirm a campaign action.
func read_record(id: String, checkpoint: int):
	const Records := preload("res://valley_records.gd")
	field_title = Records.Yards.title(id)
	step = -1
	relic = null
	evidence.hide()
	lines = Records.pages(id,checkpoint)
	index = 0
	show()
	_line()
	next.grab_focus()

func start(code: int, actor: Node, volume: float):
	field_title = ""
	step = code
	lines = Story.scene(code)
	index = 0
	relic = actor
	voice.set_volume(volume)
	show()
	layout()
	evidence.open(code)
	if evidence.visible: _finding()
	else: _line()
	next.grab_focus()

func _finding():
	speaker.text = Story.title(step)
	speaker.add_theme_color_override("font_color",Style.GOLD)
	page.text = evidence.progress()
	words.text = evidence.finding
	back.text = "Leave  Esc" if L.english() else "Odejdź  Esc"
	back.show()
	if evidence.seen.size() < 3:
		match step:
			32: next.text = "Count next stack" if L.english() else "Policz kolejny stos"
			52: next.text = "Next step" if L.english() else "Następny krok"
			_: next.text = "Examine next" if L.english() else "Zbadaj kolejny trop"
	elif step == 2: next.text = "Follow the tracks" if L.english() else "Idź za śladami"
	elif step == 32: next.text = "Compare receipt" if L.english() else "Porównaj z kwitem"
	else: next.text = "Look closer" if L.english() else "Przyjrzyj się"
	layout()

func _line():
	_stop_voice()
	if not field_title.is_empty():
		speaker.text = field_title
		speaker.add_theme_color_override("font_color",Style.GOLD)
		page.text = "%d / %d" % [index+1,lines.size()]
		words.text = str(lines[index][0]) + "\n" + str(lines[index][1])
		back.text = "Leave  Esc" if L.english() else "Odejdź  Esc"
		back.show()
		next.text = "Continue" if L.english() else "Dalej"
		if index+1 == lines.size(): next.text = "Close" if L.english() else "Zamknij"
		layout()
		return
	var nameplate: String = lines[index][0]
	forced = nameplate in ["Głos z postumentu","Voice from the pedestal","Voice from the plinth","Martwy Król","Dead King","The Dead King"]
	var skull_line := nameplate in ["Kostek","???"] or forced
	speaker.text = nameplate
	speaker.add_theme_color_override("font_color",Color("#ff9373") if forced else Color("#92e5cc") if skull_line else Style.GOLD)
	words.text = lines[index][1]
	page.text = "%s     ·     %d / %d" % [Story.title(step),index+1,lines.size()]
	back.text = "Leave  Esc" if L.english() else "Odejdź  Esc"
	back.visible = step not in [13,20,30] and (index == 0 or step not in [60,76])
	var last := index == lines.size()-1
	next.text = Story.action(step) if last else ("Continue" if L.english() else "Dalej")
	if last and step in [13,20,30]: next.text = "Continue" if L.english() else "Dalej"
	if step in [60,76]:
		if index == 0: next.text = Story.action(step)
		elif last: next.text = ("To the gate!" if L.english() else "Do kraty!") if step == 60 else ("End conversation" if L.english() else "Zakończ rozmowę")
	if skull_line:
		voice.whisper()
		voice.pitch_scale = 0.76 if forced else 1.0
		if is_instance_valid(relic):
			relic.set_talking(true)
			relic.react("royal" if forced else "warm" if step == 24 else "curious")
			age = 0
			set_process(true)
	layout()

func _process(delta: float):
	if not is_instance_valid(relic):
		set_process(false)
		return
	var before := int(age*28)
	age += delta
	var stop := int(age*28)
	if stop > before: relic.articulate(words.text.substr(before,stop-before))
	if stop >= words.text.length():
		relic.set_talking(false)
		set_process(false)

func _stop_voice():
	set_process(false)
	voice.stop()
	if is_instance_valid(relic): relic.set_talking(false)

func advance():
	if not visible: return
	if evidence.visible:
		if evidence.seen.size() < 3:
			evidence.inspect_next()
			return
		evidence.hide()
		if step == 2:
			end(true)
			return
		# The die's impression was just shown. Start with the memory itself.
		index = 1 if step == 52 else 0
		_line()
		return
	if index+1 == lines.size(): end(true)
	else:
		index += 1
		_line()

func cancel():
	if visible and back.visible: end(false)

func end(accept: bool):
	if not visible: return
	var code := step
	_stop_voice()
	relic = null
	evidence.hide()
	hide()
	step = -1
	var confirm_action := accept and field_title.is_empty()
	field_title = ""
	finished.emit(code,confirm_action)
