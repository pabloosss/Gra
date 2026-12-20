extends RefCounted

# A single validated layout drives both gameplay and hints. Nothing about
# keyboard preferences is stored in the save or sent to other players.
const DEFAULTS := {
	"forward":KEY_W, "backward":KEY_S, "left":KEY_A, "right":KEY_D, "sprint":KEY_SHIFT,
	"weapon":KEY_1, "fireball":KEY_2, "skill":KEY_3, "interact":KEY_E, "potion":KEY_Q, "route":KEY_K, "skull":KEY_5,
}
const RESERVED := [KEY_C,KEY_I,KEY_J,KEY_M,KEY_N,KEY_T]
const SHORT := {KEY_SHIFT:"⇧",KEY_SPACE:"Spc",KEY_UP:"↑",KEY_DOWN:"↓",KEY_LEFT:"←",KEY_RIGHT:"→"}
static var active := DEFAULTS.duplicate()

static func accepted(key: int) -> bool:
	return (key >= KEY_A and key <= KEY_Z and key not in RESERVED) or (key >= KEY_0 and key <= KEY_9) \
		or (key >= KEY_F1 and key <= KEY_F12) or SHORT.has(key)

static func apply(prefs: ConfigFile):
	active = layout(prefs)

static func layout(prefs: ConfigFile) -> Dictionary:
	var keys := DEFAULTS.duplicate()
	for action in keys:
		var candidate: Variant = prefs.get_value("bindings",action,keys[action])
		if candidate is int and accepted(candidate): keys[action] = candidate
	# Keep existing layouts that had already assigned K or 5.
	for action in ["route","skull"]:
		if prefs.has_section_key("bindings",action) or keys.values().count(DEFAULTS[action]) == 1: continue
		for spare in [KEY_L,KEY_G,KEY_R,KEY_H,KEY_B,KEY_V,KEY_Z,KEY_P,KEY_O,KEY_U,KEY_F,KEY_4,KEY_6]:
			if spare not in keys.values():
				keys[action] = spare
				break
	# A malformed file can contain collisions. Reset each conflict to its
	# unique defaults, including any subsequent conflicts caused by the reset.
	var changed := true
	while changed:
		changed = false
		var used := {}
		for action in keys:
			var code: int = keys[action]
			if used.has(code):
				var other: String = used[code]
				keys[action] = DEFAULTS[action]
				keys[other] = DEFAULTS[other]
				changed = true
				break
			used[code] = action
	return keys

static func keycap(action: String) -> String:
	var key: int = active[action]
	if SHORT.has(key): return SHORT[key]
	return OS.get_keycode_string(key)

# Substitute in one pass so switching two keys never remaps a result.
const HINTS := {"[5]":"skull","[K]":"route","[E]":"interact","[Q]":"potion","[3]":"skill"}

static func format(text: String) -> String:
	var index := text.find("[")
	var start := 0
	var result := ""
	while index >= 0:
		var action: String = HINTS.get(text.substr(index,3),"")
		if not action.is_empty() and active[action] != DEFAULTS[action]:
			result += text.substr(start,index-start) + "[" + keycap(action) + "]"
			start = index+3
		index = text.find("[",index+1)
	return text if start == 0 else result + text.substr(start)
