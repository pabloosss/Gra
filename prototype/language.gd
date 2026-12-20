extends RefCounted

# A dedicated server always speaks the original protocol. Install the
# dictionary only in a client, before the loading screen or the first menu.
const Bindings := preload("res://bindings.gd")
const CATALOGS := [
	preload("res://en_items.gd").TEXT, preload("res://en_talents.gd").TEXT,
	preload("res://en_world.gd").TEXT, preload("res://en_hud.gd").TEXT,
	preload("res://en_network.gd").TEXT, preload("res://en_controls.gd").TEXT,
	preload("res://en_menu.gd").TEXT, preload("res://en_campaign.gd").TEXT
]
static var selected := ""
static var translations: Translation
static var lookup := {}
static var templates: Array[Dictionary] = []

static func english() -> bool:
	return selected == "en"

static func apply(code: String):
	var locale := "en" if code == "en" else "pl"
	if selected == locale: return
	selected = locale
	if english():
		if translations == null:
			translations = Translation.new()
			translations.locale = "en"
			for catalog in CATALOGS: lookup.merge(catalog,true)
			for source: String in lookup:
				translations.add_message(source,lookup[source])
			prepare_templates()
		TranslationServer.add_translation(translations)
	elif translations:
		# Godot may otherwise find English by fallback for a Polish label.
		TranslationServer.remove_translation(translations)
	TranslationServer.set_locale(locale)

static func t(source: String) -> String:
	var result: String = lookup.get(source,source) if english() else source
	return Bindings.format(result) if "[" in result else result

# Existing servers send complete Polish notices. Match known templates
# once per notice, never on a frame tick. Only capture explicit fields and
# preserve unknown content, such as a server address, verbatim.
static func prepare_templates():
	var tokens := RegEx.create_from_string("%[sd]")
	for source: String in lookup:
		var fields := tokens.search_all(source)
		if fields.is_empty(): continue
		var text: String = lookup[source]
		var output := tokens.search_all(text)
		if fields.size() != output.size(): continue
		var pattern := "^"
		var pos := 0
		var pieces := PackedStringArray()
		var start := 0
		for i in fields.size():
			var token := fields[i]
			pattern += "\\Q" + source.substr(pos,token.get_start()-pos) + "\\E"
			pattern += "(-?[0-9]+)" if token.get_string() == "%d" else "(.+?)"
			pos = token.get_end()
			pieces.append(text.substr(start,output[i].get_start()-start))
			start = output[i].get_end()
		pattern += "\\Q" + source.substr(pos) + "\\E$"
		pieces.append(text.substr(start))
		# Skip generic UI formats such as "%s · %s".
		var literal := tokens.sub(source,"",true).replace("·","").strip_edges()
		if literal.length() < 3: continue
		templates.append({"regex":RegEx.create_from_string(pattern),"pieces":pieces,"length":literal.length()})
	templates.sort_custom(func(a,b): return a.length > b.length)

static func argument(raw: String) -> String:
	if lookup.has(raw): return t(raw)
	if raw.contains(" · "):
		var parts := raw.split(" · ")
		for i in parts.size(): parts[i] = t(parts[i])
		return " · ".join(parts)
	if "," in raw and raw.replace(",",".").is_valid_float(): return raw.replace(",",".")
	return raw

static func message(source: String) -> String:
	if not english() or lookup.has(source): return t(source)
	for template in templates:
		var result: RegExMatch = template.regex.search(source)
		if not result: continue
		var parts: PackedStringArray = template.pieces
		var text := parts[0]
		for i in result.get_group_count():
			text += argument(result.get_string(i+1)) + parts[i+1]
		return Bindings.format(text) if "[" in text else text
	return argument(source)
