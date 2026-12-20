extends VBoxContainer

const Bindings := preload("res://bindings.gd")
const Style := preload("res://crypt_theme.gd")
const L := preload("res://language.gd")
const LABELS := {
	"forward":"Do przodu", "backward":"Do tyłu", "left":"W lewo", "right":"W prawo", "sprint":"Sprint", "route":"Szlak do celu",
	"weapon":"Broń główna", "fireball":"Kula ognia", "skill":"Zdolność klasowa", "interact":"Interakcja", "potion":"Mikstura leczenia", "skull":"Gadająca czaszka",
}

var settings: ConfigFile
var commit: Callable
var buttons := {}
var pending := ""
var hint := Label.new()
var restore := Button.new()

static func binding(prefs: ConfigFile, action: String) -> Key:
	return Bindings.layout(prefs).get(action,KEY_NONE)

static func reset(prefs: ConfigFile):
	if prefs.has_section("bindings"): prefs.erase_section("bindings")
	Bindings.apply(prefs)

func setup(prefs: ConfigFile, on_change: Callable):
	settings = prefs
	commit = on_change
	Bindings.apply(settings)
	size_flags_horizontal = SIZE_EXPAND_FILL
	add_theme_constant_override("separation",6)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",10)
	add_child(columns)
	group(columns,"Ruch",["forward","backward","left","right","sprint","route"])
	group(columns,"Walka i interakcje",["weapon","fireball","skill","interact","potion","skull"])
	var line := HBoxContainer.new()
	add_child(line)
	hint.size_flags_horizontal = SIZE_EXPAND_FILL
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hint.add_theme_font_size_override("font_size",13)
	line.add_child(hint)
	restore.text = L.t("Domyślne klawisze")
	restore.add_theme_font_size_override("font_size",13)
	restore.pressed.connect(reset_keys)
	line.add_child(restore)
	visibility_changed.connect(func():
		if not is_visible_in_tree(): finish())
	finish()

func group(columns: HBoxContainer, title: String, actions: Array):
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",Style.surface(Color("#121116ce"),Style.BORDER,8))
	columns.add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",1)
	panel.add_child(rows)
	var heading := Label.new()
	heading.text = L.t(title)
	heading.add_theme_font_override("font",Style.heading_font())
	heading.add_theme_font_size_override("font_size",17)
	heading.add_theme_color_override("font_color",Style.GOLD)
	rows.add_child(heading)
	var divider := HSeparator.new()
	divider.add_theme_constant_override("separation",1)
	rows.add_child(divider)
	for action in actions:
		var line := HBoxContainer.new()
		rows.add_child(line)
		var caption := Label.new()
		caption.text = L.t(LABELS[action])
		caption.add_theme_font_size_override("font_size",14)
		caption.size_flags_horizontal = SIZE_EXPAND_FILL
		line.add_child(caption)
		var button := Button.new()
		button.custom_minimum_size = Vector2(84,23)
		button.add_theme_font_size_override("font_size",13)
		button.pressed.connect(begin.bind(action))
		button.focus_exited.connect(cancel.bind(action))
		if action == "skull":
			caption.mouse_filter = MOUSE_FILTER_STOP
			caption.tooltip_text = L.t("Wyjmij lub schowaj czaszkę. Dostępna po trzecim zadaniu, na arenie od razu.")
			button.tooltip_text = caption.tooltip_text
		line.add_child(button)
		for state in ["normal","hover","pressed","disabled","focus"]:
			var skin := button.get_theme_stylebox(state).duplicate() as StyleBox
			skin.content_margin_top = 2
			skin.content_margin_bottom = 2
			button.add_theme_stylebox_override(state,skin)
		buttons[action] = button

func begin(action: String):
	finish()
	pending = action
	var button: Button = buttons[pending]
	button.grab_focus()
	button.text = "…"
	hint.text = L.t("Naciśnij klawisz lub Esc, aby anulować.")
	hint.modulate = Style.GOLD
	set_process_input(true)

func cancel(action: String):
	if pending == action: finish()

func finish():
	set_process_input(false)
	pending = ""
	for action in buttons:
		var key: int = Bindings.active[action]
		if key == KEY_SPACE: buttons[action].text = L.t("Spacja")
		elif key == KEY_SHIFT: buttons[action].text = "Shift"
		else: buttons[action].text = Bindings.keycap(action)
	hint.text = L.t("Wybierz przycisk, a potem naciśnij nowy klawisz.")
	hint.modulate = Style.MUTED
	restore.disabled = Bindings.active == Bindings.DEFAULTS

func reset_keys():
	reset(settings)
	finish()
	commit.call()

# As a child of the menu this runs before the gameplay input handler.
# Escape and reserved shortcuts go only to the active editor.
func _input(event: InputEvent):
	if pending.is_empty() or not is_visible_in_tree() or not event is InputEventKey: return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo: return
	var key: Key = event.keycode
	if key == KEY_ESCAPE or key == Bindings.active[pending]:
		finish()
		return
	hint.modulate = Style.EMBER
	if not Bindings.accepted(key) or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		hint.text = L.t("Zarezerwowany klawisz. Wybierz inny lub naciśnij Esc.")
		return
	var other: Variant = Bindings.active.find_key(key)
	if other != null:
		hint.text = L.t("Klawisz %s jest zajęty (%s).") % [buttons[other].text,L.t(LABELS[other])]
		return
	var saved := Bindings.active.duplicate()
	saved[pending] = key
	# Persist the whole validated set so a corrupted old key cannot reappear.
	reset(settings)
	for action in saved:
		if saved[action] != Bindings.DEFAULTS[action]:
			settings.set_value("bindings",action,saved[action])
	Bindings.apply(settings)
	finish()
	commit.call()
