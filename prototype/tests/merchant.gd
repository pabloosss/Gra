extends SceneTree

const Menu := preload("res://crypt_menu.gd")
const Economy := preload("res://economy.gd")
const Gear := preload("res://gear.gd")
var failures := PackedStringArray()
var requests: Array[String] = []
var menu := Menu.new()
var p := {
	"name":"Ewa","xp":0,"gold":500,"hp":5,"p":Economy.SHOP,"expedition":{"clears":0},
	"strength":2,"spell_power":2,"oath":"spring","head":"","legs":"","charm":"","ring":"",
	"melee_weapon":"","offhand":"","chest_claimed":[],"owned":["bellheart"],
	"bag":{"bag3":"potion","bag5":"bellheart"},"potions":2
}

func _initialize(): run.call_deferred()

func check(ok: bool, message: String):
	if not ok: failures.append(message)

func choose(picker: OptionButton, index: int):
	picker.select(index)
	picker.item_selected.emit(index)

func category(title: String):
	var picker: OptionButton = menu.merchant.category_picker
	for i in picker.item_count:
		if picker.get_item_text(i) == title:
			choose(picker,i)
			return
	failures.append("Brak kategorii " + title)

func search(value: String):
	menu.merchant.search.text = value
	menu.merchant.search.text_changed.emit(value)

func fighting_style(style: String):
	var picker := menu.merchant.style_picker
	for i in picker.item_count:
		if picker.get_item_metadata(i) == style:
			choose(picker,i)
			return
	failures.append("Brak stylu walki " + style)

func shown() -> Array:
	return menu.offers.keys().filter(func(id): return menu.offers[id].is_visible_in_tree())

func hover(control: Control):
	var motion := InputEventMouseMotion.new()
	motion.position = control.get_global_rect().get_center()
	root.push_input(motion,true)

func click(button: Control):
	var event := InputEventMouseButton.new()
	event.position = button.get_global_rect().get_center()
	event.button_index = MOUSE_BUTTON_LEFT
	for down in [true,false]:
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event,true)

func switch_tab(title: String):
	for button: Button in menu.merchant.find_children("*","Button",true,false):
		if not button.toggle_mode or button.text != title: continue
		click(button)
		menu.update_inventory(p)
		for i in 4: await process_frame
		return
	failures.append("Brak zakładki „%s”." % title)

# Apply the exact request emitted by the UI and refresh it from the resulting state.
func trade(expected: String, training := false):
	check(requests == [expected],"Jeden wybór wysyła jedno polecenie " + expected)
	if requests == [expected]:
		check(Economy.trade(p,requests.front(),training),"Akceptacja transakcji " + expected)
	requests.clear()
	menu.update_inventory(p)

func check_catalog():
	menu.inventory(true)
	menu.update_inventory(p)
	var shop := menu.merchant
	category("Zwoje")
	check(shown() == ["portal_scroll"] and shop.entries.portal_scroll.subtitle.text.ends_with("0"),"Filtr zwojów i stan stosu w plecaku.")
	category("Zbroje")
	check(shown().size() == 3 and "iron_armor" in shown() and "leather_armor" in shown() and "arcanist_robe" in shown(),
		"Zbroje obejmują pancerze oraz szatę zaklinacza.")
	for style in ["melee","caster","agility"]:
		fighting_style(style)
		var expected: String = {"melee":"iron_armor","caster":"arcanist_robe","agility":"leather_armor"}[style]
		check(shown() == [expected] and shop.selected == expected,"Połączenie typu ze stylem walki · "+style)
		var tags := shop.detail.get_child(0).find_children("*","Label",true,false)
		check(tags.any(func(tag): return tag.text == Gear.style_label(expected) and tag.get_theme_color("font_color") == Gear.style_color(expected)),
			"Karta przedmiotu pokazuje odpowiedni styl · "+style)
	choose(shop.category_picker,0)
	check("war_bow" in shown() and "leather_gloves" in shown() and "potion" in shown() and "ember_staff" not in shown(),
		"Przy zręczności widać łuki, premie fizyczne oraz zaopatrzenie.")
	fighting_style("universal")
	check("potion" in shown() and "war_bow" not in shown(),"Osobny widok przedmiotów uniwersalnych.")
	shop.clear_filters()
	check(shop.style_picker.selected == 0 and shown().size() == menu.offers.size(),"Reset usuwa także filtr stylu.")
	category("Rękawice")
	check(shown().size() == 2 and "leather_gloves" in shown() and "mage_gloves" in shown(),"Filtr rękawic pomija zbroje.")
	choose(shop.category_picker,0)
	search("zrecznosc")
	var agile := shown()
	check(agile.size() == 4 and agile.has("war_bow") and agile.has("hunting_bow")
		and agile.has("scout_dagger") and agile.has("hooked_dagger"),
		"Wyszukiwanie według cechy obejmuje łuki i oba sztylety.")
	search("")
	var tiers := ["Zwykłe","Rzadkie","Epickie","Legendarne"]
	for i in tiers.size():
		check(shop.rarity_picker.get_item_text(i+1) == tiers[i],"Filtr " + tiers[i])
		choose(shop.rarity_picker,i+1)
		var expected := menu.offers.keys().filter(func(id): return Gear.tier(id) == i)
		check(not expected.is_empty() and shown() == expected,"Prawidłowa zawartość filtra „%s”." % tiers[i])
	check(menu.offers.miners_knot.disabled and "miners_knot" in shown(),"Węzeł Głębi w katalogu wymaga postępu.")
	p.expedition.clears = 4
	menu.update_inventory(p)
	check(not menu.offers.miners_knot.disabled and shop.rarity_picker.selected == 4,"Odblokowanie zakupu zachowuje filtr.")
	choose(shop.rarity_picker,0)
	choose(shop.sort_picker,2)
	var tier := Gear.Rarity.LEGENDARY
	for row in shop.rows.get_children():
		check(row.tier <= tier,"Sortowanie od najrzadszych przedmiotów.")
		tier = row.tier
	choose(shop.rarity_picker,3)
	category("Łuki")
	search("MYŚLIWSKI")
	check(shown().is_empty(),"Niepasująca nazwa wyklucza nawet przedmiot o wybranym typie i rzadkości.")
	search("ŁUK WOJENNY")
	check(shown() == ["war_bow"] and shop.selected == "war_bow","Rzadkość, typ i nazwa działają razem, także z polskimi literami.")
	choose(shop.rarity_picker,2)
	check(shown().is_empty() and shop.empty.is_visible_in_tree() and shop.selected.is_empty()
		and shop.detail.get_child_count() == 0,"Brak wyników usuwa poprzedni podgląd.")
	search("")
	choose(shop.rarity_picker,0)
	choose(shop.sort_picker,1)
	for scale in [0.8,1.0,1.2]:
		root.content_scale_factor = scale
		for i in 4: await process_frame
		var screen := root.get_visible_rect()
		check(screen.encloses(menu.card.get_global_rect()),"Okno sklepu mieści się na ekranie przy %.0f%%." % (100*scale))
		check(menu.offers.war_bow.global_position.y < menu.offers.hunting_bow.global_position.y,"Droższy łuk jest pierwszy.")
	hover(menu.offers.hunting_bow)
	check(shop.selected == "hunting_bow","Przycisk zakupu uruchamia podgląd po najechaniu.")
	hover(menu.offers.war_bow.get_meta("offer_row"))
	check(shop.selected == "war_bow" and requests.is_empty(),"Najechanie pokazuje przedmiot bez zakupu.")
	click(menu.offers.war_bow)
	trade("buy/war_bow")
	check(menu.offers.war_bow.disabled and p.gold == 500-Economy.PRICES.war_bow,"Zakup odświeża dostępność łuku.")
	hover(menu.offers.hunting_bow.get_meta("price_label"))
	check(shop.selected == "hunting_bow","Cena uruchamia podgląd po najechaniu.")
	hover(menu.offers.war_bow)
	check(shop.selected == "war_bow","Podgląd działa również nad nieaktywnym przyciskiem.")

func check_sales():
	await switch_tab("Mistrzowskie")
	check(menu.offers.size() == Gear.MASTERWORKS.size() and menu.offers.has_all(Gear.MASTERWORKS.keys()),"Zakładka mistrzowska pokazuje tylko zamówienia.")
	await switch_tab("Sprzedaj")
	check(menu.offers.has_all(p.bag.values()) and menu.offers.size() == p.bag.size(),"Zakładka sprzedaży pokazuje zawartość plecaka.")
	if not menu.offers.has("bellheart"): return
	var shop := menu.merchant
	check(menu.offers.bellheart.disabled,"Relikwia osobista nie podlega sprzedaży.")
	choose(shop.rarity_picker,1)
	check(shown() == ["potion"],"Sprzedaż uwzględnia rzadkość przedmiotów w plecaku.")
	var gold: int = p.gold
	for remaining in [1,0]:
		for i in 4: await process_frame
		check(shop.entries.potion.subtitle.text.ends_with(str(remaining+1)),"Liczba mikstur w ofercie odpowiada zawartości stosu.")
		click(menu.offers.potion)
		trade("sell/bag3/potion")
		check(p.potions == remaining and p.gold == gold + (2-remaining)*Economy.sell_price("potion"),"Sprzedaż po jednej miksturze.")
		check(menu.offers.has("potion") == (remaining > 0),"Oferta znika po sprzedaży ostatniej sztuki.")
	check(shop.empty.is_visible_in_tree() and shop.selected.is_empty() and shop.detail.get_child_count() == 0,"Pusty wynik po sprzedaży nie wskazuje sprzedanego przedmiotu.")
	await switch_tab("Kup")
	check(menu.offers.has_all(Economy.STORE_ITEMS) and not menu.offers.potion.disabled,"Powrót do zakładki zakupów przywraca katalog.")

func check_new_controls():
	var shop := menu.merchant
	click(shop.reset)
	for i in 4: await process_frame
	check(shop.rows.columns > 1 and shown().size() == menu.offers.size(),"Widok kafelków po wyczyszczeniu filtrów.")
	var old_gold: int = p.gold
	p.gold = 6
	menu.update_inventory(p)
	click(shop.available)
	check(not shown().is_empty() and shown().all(func(id): return not menu.offers[id].disabled),
		"Tylko dostępne ukrywa za drogie i posiadane rzeczy.")
	p.gold = old_gold
	menu.update_inventory(p)
	check("war_bow" not in shown() and "helm" in shown(),"Filtr reaguje na zmianę zawartości sakiewki.")
	for i in 4: await process_frame
	click(shop.layout)
	for i in 4: await process_frame
	check(shop.rows.columns == 1,"Zwarta lista towarów.")
	fighting_style("melee")
	search("ZELAZNY HELM")
	for i in 4: await process_frame
	check(shown() == ["helm"],"Wyszukiwanie działa bez polskich znaków.")
	var product: Control = shop.entries.helm.product
	hover(product)
	check(shop.equip.disabled and requests.is_empty(),"Samo najechanie nie odblokowuje zakupu z założeniem.")
	click(product)
	for i in 3: await process_frame
	check(shop.pinned == "helm" and not shop.equip.disabled and requests.is_empty(),"Kliknięcie nazwy przypina podgląd bez zakupu.")
	hover(shop.equip)
	click(shop.equip)
	trade("buy_equip/helm")
	check(p.head == "helm" and p.gold == old_gold-Economy.PRICES.helm and shown().is_empty(),
		"Jedna transakcja zakłada hełm i odświeża filtr.")
	await switch_tab("Sprzedaj")
	await switch_tab("Kup")
	shop = menu.merchant
	check(shop.layout.button_pressed and shop.search.text == "ZELAZNY HELM" and shop.available.button_pressed
		and shop.style_picker.get_item_metadata(shop.style_picker.selected) == "melee",
		"Filtry i układ każdej zakładki wracają po przełączeniu.")
	click(shop.reset)
	for i in 4: await process_frame
	check(shop.entries.helm.button.text == "Na postaci","Etykieta pokazuje wyposażenie postaci.")
	search("Topór")
	for i in 4: await process_frame
	var first = shop.rows.get_child(0)
	var other = shop.rows.get_child(1)
	click(first.product)
	hover(other.product)
	check(shop.selected == other.item and shop.pinned == first.item,"Podgląd sąsiedniego przedmiotu zachowuje wybór.")
	hover(shop.detail)
	check(shop.selected == first.item and not shop.equip.disabled,"Po wyjściu z katalogu wraca przypięty przedmiot.")

func check_protected_sales():
	var marked := "iron_ring~edge"
	p.bag.bag6 = marked
	p.owned.append(marked)
	menu.update_inventory(p)
	menu.inventory()
	for i in 5: await process_frame
	click(menu.cells.bag6)
	for i in 3: await process_frame
	click(menu.loadout.sell)
	for i in 5: await process_frame
	var shop := menu.merchant
	check(shop != null and shop.pinned == marked and requests.is_empty(),"Do skupu wybiera konkretną rzecz bez jej sprzedaży.")
	if not shop: return
	click(menu.offers[marked])
	for i in 4: await process_frame
	check(requests.is_empty() and shop.confirm_bar.visible and shop.pending == marked,"Przedmiot z rytem wymaga potwierdzenia.")
	hover(menu.offers.war_bow)
	check(shop.selected == marked and shop.pending == marked,"W trakcie potwierdzania nie można podmienić przedmiotu.")
	click(shop.cancel)
	check(requests.is_empty() and not shop.confirm_bar.visible and p.bag.bag6 == marked,"Anulowanie nie sprzedaje przedmiotu.")
	click(menu.offers.war_bow)
	for i in 4: await process_frame
	check(shop.pending == "war_bow" and requests.is_empty(),"Epicki łuk wymaga potwierdzenia.")
	click(shop.accept)
	trade("sell/bag0/war_bow")
	for i in 4: await process_frame
	click(menu.offers[marked])
	p.bag.erase("bag6")
	p.bag.bag7 = marked
	menu.update_inventory(p)
	check(not shop.confirm_bar.visible and requests.is_empty(),"Zmiana położenia przedmiotu unieważnia oczekującą sprzedaż.")

func check_chest():
	p.p = Economy.CHEST
	menu.inventory(true,false,true)
	menu.update_inventory(p)
	category("Pierścienie")
	choose(menu.merchant.rarity_picker,3)
	var item := "iron_ring~edge~herb"
	check(item in shown() and "iron_ring" not in shown(),"Skrzynia filtruje przedmioty z rytami według typu i rzadkości.")
	check(not menu.offers[item].has_meta("price_label"),"Darmowy odbiór nie ma ceny.")
	menu.offers[item].pressed.emit()
	trade("take/"+item,true)
	check(menu.offers[item].disabled,"Odebranego przedmiotu nie można pobrać ponownie.")

func run():
	root.disable_3d = true
	root.size = Vector2i(1920,1080)
	root.add_child(menu)
	menu.setup(LineEdit.new(),LineEdit.new(),Label.new(),func(): pass)
	menu.in_session = true
	menu.home()
	menu.item_requested.connect(func(value: String): requests.append(value))
	check(Economy.sell_price("war_bow") == 9 and Economy.sell_price("iron_ring") == 9
		and Economy.sell_price("iron_ring~edge") == 11 and Economy.sell_price("iron_ring~edge~herb") == 14,
		"Premię przy skupie dają tylko ryty, niezależnie od koloru sprzętu.")
	await check_catalog()
	await check_sales()
	await check_new_controls()
	await check_protected_sales()
	check_chest()
	menu.queue_free()
	await process_frame
	for message in failures: printerr(message)
	if failures.is_empty(): print("OK · Rzadkości, filtry, zakup, sprzedaż i skrzynia treningowa")
	quit(0 if failures.is_empty() else 1)
