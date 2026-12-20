extends VBoxContainer

const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")

func _init():
	custom_minimum_size.x = 656
	add_theme_constant_override("separation",4)
	row("journal","Akt I  ·  Zepsucie","Zacznij u Dobromira przy stojaku z bronią [E]. [K] pokazuje szlak na 6 sekund, [M] otwiera mapę. W dzienniku [J] wybierz ukończony etap, by przeczytać rozmowę.")
	row("skull","Gadająca czaszka","Po trzecim zadaniu wyjmij czaszkę [5]. Na arenie możesz to zrobić od razu. Naciśnij [E] lub LPM i zapytaj o trop albo sprzęt. [Esc] kończy rozmowę, [5] chowa czaszkę.")
	row("bag","Walka i mikstury","Poza osadą wybierz broń [%s] lub kulę ognia [%s]. Kliknij LPM, aby zaatakować, lub przytrzymaj, by wzmocnić atak. Broń się PPM. Zdolność klasy [3]  ·  Mikstura [Q].")
	row("talents","Rozwój postaci","Porównaj przedmioty w ekwipunku [I]. Na karcie postaci [C] trenuj statystyki. Od 2. poziomu rozwijaj talenty [T]. W azylu możesz odzyskać punkty.")
	row("arena","Arena testowa","Na arenie masz osobne postacie i 60 punktów talentów od startu. Weź broń ze skrzyni, podejdź do kamienia i przywołaj przeciwników [E].")

func row(icon: String, title: String, content: String):
	var surface := PanelContainer.new()
	surface.add_theme_stylebox_override("panel",Style.surface(Color("#17151ae8"),Style.BORDER,6))
	add_child(surface)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",8)
	surface.add_child(line)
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
	heading.custom_minimum_size.x = 130
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",15)
	line.add_child(heading)
	var description := Label.new()
	description.size_flags_horizontal = SIZE_EXPAND_FILL
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size",13)
	description.text = L.t(content)
	if icon == "bag": description.text = description.text % [L.Bindings.keycap("weapon"),L.Bindings.keycap("fireball")]
	line.add_child(description)
