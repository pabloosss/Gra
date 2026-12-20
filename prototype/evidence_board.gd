extends HBoxContainer
## Short interactive parts of a conversation. They never write a checkpoint
## or grant an item. Only the normal confirmation at the site can do that.
signal examined
const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")
const Book := preload("res://quest_chronicle.gd")

# Art, label and the finding read aloud by the player. Keep unused findings
# out of the running dialogue and Kostek's context.
const CLUES := {
	2: [
		[3,"Dno wozu","Cart bed","Rozcierasz między palcami biały pył. W szparze zostało kilka ziaren żyta.",
			"You rub white dust between your fingers. A few grains of rye are caught in a crack."],
		[19,"Koleiny","Ruts","Koła ledwie drasnęły ziemię. Wóz jechał do młyna pusty.",
			"The wheels barely scratched the ground. The cart was empty on its way to the mill."],
		[7,"Postronki","Traces","Ktoś odciął postronki. Ku strumieniowi prowadzi ślad jednego buta. Obok ciągnie się bruzda.",
			"The traces were cut. There’s a trail of single bootprints towards the stream, with a furrow beside it."]
	],
	32: [
		[3,"Pod ścianą","By the wall","Cztery worki pod ścianą. Na każdym ta sama pieczęć młyna.",
			"Four sacks by the wall. Each one bears the same mill seal."],
		[3,"Po prawej","On the right","Cztery po prawej. Sznurki wciąż mocno zaciśnięte.",
			"Four on the right. The cords are still tied tight."],
		[3,"Pod oknem","By the window","Pod oknem trzy. Na deskach obok został jasny prostokąt i ślad po sznurku.",
			"Three by the window. Beside them, a pale rectangle and the imprint of a cord on the boards."]
	],
	52: [
		[16,"Tłok","Brass die","Dociskasz miękki wosk. Znak pasuje do obręczy Kostka. Stół zaczyna znikać.",
			"You press the soft wax into the die. The mark matches Kostek’s band. The table begins to fade."],
		[22,"Połówki","Fragments","Usuwasz pył z przełomu. Dwie połówki pasują, ale zimny wosk kruszy się w palcach.",
			"You brush dust from the break. The halves fit together, but the cold wax crumbles in your fingers."],
		[25,"Płomień","Flame","Ciepło lampki zasklepia pęknięcie. Wosk przyjmie teraz nowy odcisk.",
			"The lamp’s heat closes the crack. The wax can take an impression now."]
	]
}
const ORDER := [1,2,0]
const SACKS := [4,4,3]
var cards: Array[Button] = []
var step := -1
var seen: Array[int] = []
var finding := ""

func _init():
	hide()
	add_theme_constant_override("separation",8)
	for i in 3:
		var b := Button.new()
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 68
		b.expand_icon = true
		b.clip_text = true
		b.add_theme_constant_override("icon_max_width",46)
		b.add_theme_font_size_override("font_size",15)
		b.add_theme_stylebox_override("normal",Style.surface(Color("#271e1e"),Color("#826043"),6))
		b.add_theme_stylebox_override("hover",Style.surface(Color("#45301f"),Style.GOLD,6))
		b.add_theme_stylebox_override("disabled",Style.surface(Color("#162725"),Color("#488779"),6))
		b.add_theme_color_override("font_disabled_color",Color("#94e8c2"))
		b.pressed.connect(inspect.bind(i))
		add_child(b)
		cards.append(b)

func open(code: int):
	seen.clear()
	step = code
	visible = CLUES.has(step)
	if not visible: return
	for i in cards.size():
		var card := cards[i]
		var item: Array = CLUES[step][i]
		var number: int = item[0]
		var atlas := AtlasTexture.new()
		atlas.atlas = Book.ICONS[number / 12]
		var cell := atlas.atlas.get_size() / Vector2(3,4)
		atlas.region = Rect2(Vector2(number%3,(number%12)/3)*cell,cell).grow(-3)
		atlas.filter_clip = true
		card.icon = atlas
		card.disabled = false
		card.text = "%d · %s" % [i+1,item[1+int(L.english())]]
	match step:
		2: finding = "Examine the cart. Which way did the carter go?" if L.english() else "Obejrzyj wóz. Którędy odszedł woźnica?"
		32: finding = "Twelve tally marks on the receipt. Count the stacks before we tell Dobromir." if L.english() else "Na kwicie jest dwanaście kresek. Sprawdź każdy stos, zanim wrócimy do Dobromira."
		52: finding = "The wax seal broke in two. Mend it before pressing the mark into the wax." if L.english() else "Woskowa pieczęć pękła na pół. Złóż ją i przygotuj wosk do odbicia znaku."

func inspect(i: int):
	if not visible or i not in range(3) or i in seen: return
	if step == 52 and i != ORDER[seen.size()]:
		if seen.is_empty():
			finding = "Loose pieces would crumble. Fit the broken edges together first." if L.english() else "Luźne kawałki się rozsypią. Najpierw dopasuj do siebie pęknięte brzegi."
		else:
			finding = "Cold wax would split again. Warm it over the lamp." if L.english() else "Zimny wosk znów pęknie. Ogrzej go nad lampką."
	else:
		seen.append(i)
		finding = CLUES[step][i][3+int(L.english())]
		var card := cards[i]
		card.disabled = true
		var mark := "+%d" % SACKS[i] if step == 32 else "✓"
		card.text = "%s  %s" % [mark,CLUES[step][i][1+int(L.english())]]
		card.modulate = Color("#d0ffdf")
		card.create_tween().tween_property(card,"modulate",Color.WHITE,0.32)
	examined.emit()

func progress() -> String:
	if step == 32:
		var total := 0
		for i in seen: total += SACKS[i]
		return ("Sacks · %d / 12" if L.english() else "Worki · %d / 12") % total
	return "%d / 3" % seen.size()

func inspect_next():
	for i in (ORDER if step == 52 else [0,1,2]):
		if not i in seen:
			inspect(i)
			return
