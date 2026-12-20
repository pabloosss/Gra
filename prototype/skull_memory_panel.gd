extends VBoxContainer

## Presentation only. The client owns the profile and confirms edits through
## present(). A hidden panel keeps neither names nor a copy of the transcript.
signal changed(key: String, value: Variant)

const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")
const Memory := preload("res://skull_memory.gd")
const MINT := Color("#91e6d5")
const STYLES := ["short","normal","detail"]

var tabs := HBoxContainer.new()
var scroll := ScrollContainer.new()
var page := VBoxContainer.new()
var clear := Button.new()
var _profile := {}
var _tab := 0

static func _t(pl: String, en: String) -> String:
	return en if L.english() else pl

static func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.add_theme_font_size_override("font_size",13)
	button.custom_minimum_size.y = 31
	button.pressed.connect(action)
	parent.add_child(button)
	return button

static func _text(parent: Control, copy: String, tint := Style.PAPER, pixels := 14) -> Label:
	var label := Label.new()
	label.text = copy
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",tint)
	parent.add_child(label)
	return label

func _init():
	auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
	size_flags_vertical = SIZE_EXPAND_FILL
	add_child(tabs)
	for i in 3:
		var tab := _button(tabs,"",_select.bind(i))
		tab.toggle_mode = true
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	page.size_flags_horizontal = SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation",7)
	scroll.add_child(page)
	add_child(clear)
	clear.add_theme_color_override("font_color",Style.EMBER)
	clear.add_theme_font_size_override("font_size",13)
	clear.pressed.connect(_confirm)
	visibility_changed.connect(_on_visibility_changed)

func _on_visibility_changed():
	if is_visible_in_tree(): return
	_profile = {}
	_tab = 0
	_empty_page()
	for tab in tabs.get_children(): tab.text = ""

func _empty_page():
	for node in page.get_children():
		page.remove_child(node)
		node.queue_free()

func present(profile: Dictionary):
	var enabled: bool = profile.enabled
	_profile = profile if enabled else {"enabled":false,"saved":profile.saved}
	var titles := [_t("Ustawienia","Settings"),_t("Notatki","Notes"),_t("Historia","History")]
	if enabled:
		titles[1] += " · %d" % profile.notes.size()
		titles[2] += " · %d" % profile.history.size()
	for i in 3:
		var tab: Button = tabs.get_child(i)
		tab.text = titles[i]
		tab.disabled = not enabled and i != 0
	clear.text = _t("Wyczyść pamięć tej postaci","Clear this character’s memory")
	_select(_tab if enabled else 0)

func _select(index: int):
	if _profile.is_empty(): return
	if index != _tab or not clear.visible: scroll.scroll_vertical = 0
	_tab = index
	for i in 3: tabs.get_child(i).set_pressed_no_signal(i == index)
	clear.show()
	_empty_page()
	if not _profile.saved:
		_text(page,_t("Nie udało się zapisać zmian na dysku.","Could not save your changes to disk."),Style.EMBER)
	match index:
		0: _settings()
		1: _notes()
		2: _history()

func _switch(key: String, caption: String):
	var control := CheckButton.new()
	control.text = caption
	control.name = key
	control.add_theme_font_size_override("font_size",14)
	control.button_pressed = _profile[key]
	control.toggled.connect(func(on: bool): changed.emit(key,on))
	page.add_child(control)

func _settings():
	_switch("enabled",_t("Pamięć tej postaci","Remember this character"))
	_text(page,_t("Rozmowy, notatki i ustawienia tej postaci trafiają do jawnego pliku na tym komputerze.",
		"This character’s chats, notes and settings are stored in a plain text file on this computer."),Style.MUTED,13)
	_text(page,_t("Po wyłączeniu Kostek nie zapisuje ani nie odczytuje wspomnień. Plik zostaje na dysku.",
		"When switched off, Kostek stops reading and saving memories. The file stays on disk."),Style.MUTED,13)
	if not _profile.enabled: return
	page.add_child(HSeparator.new())
	_text(page,_t("Jak mam się do ciebie zwracać?","What should I call you?"),Style.GOLD)
	var row := HBoxContainer.new()
	page.add_child(row)
	var nickname := LineEdit.new()
	nickname.max_length = 24
	nickname.size_flags_horizontal = SIZE_EXPAND_FILL
	nickname.placeholder_text = _t("Pseudonim","Nickname")
	nickname.text = _profile.nickname
	row.add_child(nickname)
	var save := _button(row,_t("Zapisz","Save"),func(): _nickname(nickname.text))
	var remove := _button(row,_t("Usuń","Remove"),_nickname.bind(""))
	remove.disabled = _profile.nickname.is_empty()
	var warning := _text(page,_t("Użyj liter, cyfr, spacji, łącznika lub podkreślenia.",
		"Use letters, numbers, spaces, hyphens or underscores."),Style.EMBER,13)
	warning.hide()
	nickname.text_submitted.connect(_nickname)
	nickname.text_changed.connect(func(value: String):
		var trimmed := value.strip_edges()
		warning.visible = not trimmed.is_empty() and Memory.clean_name(trimmed).is_empty()
		save.disabled = warning.visible or trimmed == _profile.nickname)
	save.disabled = true
	_text(page,_t("Podpowiedzi","Hints"),Style.GOLD)
	var options := HBoxContainer.new()
	page.add_child(options)
	var names := [_t("Krótkie","Brief"),_t("Zwykłe","Standard"),_t("Dokładne","Detailed")]
	for i in STYLES.size():
		var button := _button(options,names[i],changed.emit.bind("style",STYLES[i]))
		button.toggle_mode = true
		button.set_pressed_no_signal(_profile.style == STYLES[i])
		button.size_flags_horizontal = SIZE_EXPAND_FILL
	_switch("humor",_t("Żarty Kostka","Kostek’s jokes"))
	_switch("quiet",_t("Mniej komentarzy w drodze","Fewer remarks on the road"))

func _nickname(value: String):
	var cleaned := value.strip_edges()
	if not cleaned.is_empty() and Memory.clean_name(cleaned).is_empty(): return
	if cleaned != _profile.nickname: changed.emit("nickname",cleaned)

func _notes():
	_text(page,_t("Powiedz mi „Zapamiętaj, że lubię łuki”.","Tell me “Remember that I like bows.”"),Style.MUTED)
	if not _profile.notes.is_empty():
		_text(page,_t("Usunięcie notatki nie zmienia historii rozmów.",
			"Removing a note leaves your chat history intact."),Style.MUTED,13)
	for i in _profile.notes.size():
		page.add_child(HSeparator.new())
		var row := HBoxContainer.new()
		page.add_child(row)
		_text(row,_profile.notes[i])
		var forget := _button(row,_t("Zapomnij","Forget"),changed.emit.bind("forget",i))
		forget.size_flags_vertical = SIZE_SHRINK_BEGIN

func _history():
	if _profile.history.is_empty():
		_text(page,_t("Tu pojawią się nasze ostatnie rozmowy.","Our recent conversations will appear here."),Style.MUTED)
	for i in range(_profile.history.size()-1,-1,-1):
		var pair: Dictionary = _profile.history[i]
		if i < _profile.history.size()-1: page.add_child(HSeparator.new())
		_text(page,_t("Ty","You"),Style.GOLD,13)
		_text(page,pair.question)
		_text(page,"Kostek",MINT,13)
		_text(page,pair.reply)

func _confirm():
	if _profile.is_empty(): return
	clear.hide()
	_empty_page()
	scroll.scroll_vertical = 0
	_text(page,_t("Zapomnieć wszystko?","Forget everything?"),Style.GOLD,16)
	_text(page,_t("Usuniesz rozmowy, notatki i preferencje tej postaci. Tego nie da się cofnąć.",
		"This permanently removes this character’s chats, notes and preferences."))
	var row := HBoxContainer.new()
	page.add_child(row)
	var cancel := _button(row,_t("Anuluj","Cancel"),_select.bind(_tab))
	var erase := _button(row,_t("Tak, wyczyść","Yes, clear memory"),changed.emit.bind("clear",true))
	erase.add_theme_color_override("font_color",Style.EMBER)
	cancel.grab_focus()
