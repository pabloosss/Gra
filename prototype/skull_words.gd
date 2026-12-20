extends RefCounted

# A single search alphabet for typed questions and names authored in game data.
static func normalize(value: String) -> String:
	var line := value.to_lower()
	for i in 9:
		line = line.replace("ąćęłńóśźż"[i],"acelnoszz"[i])
	var result := ""
	var space := false
	for c in line:
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			if space and not result.is_empty(): result += " "
			result += c
			space = false
		else:
			space = true
	return result

static func contains_any(q: String, roots: Array) -> bool:
	for stem in roots:
		if stem in q: return true
	return false
