extends VBoxContainer

const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")

func _init():
	custom_minimum_size.x = 656
	add_theme_constant_override("separation",7)
	row("journal","Pierwsze zlecenie","Zacznij u Dobromira przy broni [E]. W dzienniku [J] wybierz zadanie do śledzenia. [K] pokaże lub ukryje szlak na ziemi, [M] otworzy mapę. Nagroda odblokuje następny akt.")
	row("bag","Walka i mikstury","Outside the village, select your weapon [%s] or fireball [%s]. Click LMB to strike, hold to charge, and use RMB to defend. Class ability [3]  ·  Healing potion [Q]."
		if L.english() else "Poza osadą wybierz broń [%s] lub kulę ognia [%s]. Kliknij LPM, aby zaatakować, lub przytrzymaj, by wzmocnić atak. Broń się PPM. Zdolność klasy [3]  ·  Mikstura [Q].")
	row("talents","Rozwój postaci","Porównaj przedmioty w ekwipunku [I]. Na karcie postaci [C] trenuj statystyki. Od 2. poziomu rozwijaj talenty [T]. W azylu możesz odzyskać punkty.")
	row("arena","Arena testowa","Na arenie masz osobne postacie i 60 punktów talentów od startu. Weź broń ze skrzyni, podejdź do kamienia i przywołaj przeciwników [E].")

func row(icon: String, title: String, content: String):
	var surface := PanelContainer.new()
	surface.add_theme_stylebox_override("panel",Style.surface(Color("#17151ae8"),Style.BORDER,8))
	add_child(surface)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",2)
	surface.add_child(column)
	var line := HBoxContainer.new()
	column.add_child(line)
	var glyph := TextureRect.new()
	glyph.texture = Style.Emblems.icon(icon)
	glyph.custom_minimum_size = Vector2(21,21)
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	line.add_child(glyph)
	var heading := Label.new()
	heading.text = L.t(title)
	heading.add_theme_color_override("font_color",Style.GOLD)
	heading.add_theme_font_override("font",Style.heading_font())
	heading.add_theme_font_size_override("font_size",16)
	line.add_child(heading)
	var description := Label.new()
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size",13)
	description.text = L.t(content)
	if icon == "bag": description.text = description.text % [L.Bindings.keycap("weapon"),L.Bindings.keycap("fireball")]
	column.add_child(description)
