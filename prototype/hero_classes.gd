extends RefCounted

const L := preload("res://language.gd")
# The roster holds a permanent profession. Appearance is only a cosmetic override.
const IDS := ["barbarian","knight","mage","ranger","rogue","necromancer"]
const NAMES := ["Barbarzyńca","Rycerz","Mag","Tropiciel","Łotrzyk","Nekromanta"]
const FIRST := 18
const INFO := {
	"barbarian":["Topory · Siła","[3] Krwawy wir rani wrogów dookoła i wywołuje krwawienie.","wood_axe"],
	"knight":["Miecz i tarcza · Siła","[3] Święta tarcza przerywa ataki i chroni przed ciosami.","buckler"],
	"mage":["Kostury · Moc zaklęć","[3] Łańcuch błyskawic przeskakuje między wrogami.","ash_staff"],
	"ranger":["Łuki · Zręczność","[3] Grad strzał przygważdża wrogów kolejnymi salwami.","hunting_bow"],
	"rogue":["Sztylety · Zręczność","[3] Skok cienia skraca dystans i zatruwa ofiarę.","scout_dagger"],
	"necromancer":["Różdżki · Moc zaklęć","[3] Straż umarłych przyzywa od 2 do 5 szkieletów.","spark_wand"],
}

static func id(entry: Dictionary) -> String:
	var key: String = entry.get("class_id","")
	if INFO.has(key): return key
	var i := int(entry.get("model",entry.get("cloak",0))) - FIRST
	return IDS[i] if i >= 0 and i < IDS.size() else "knight"

static func title(entry: Dictionary) -> String:
	return L.t(NAMES[IDS.find(id(entry))])

static func specialty(entry: Dictionary) -> String:
	return L.t(INFO[id(entry)][0])

static func stat(entry: Dictionary) -> String:
	match id(entry):
		"ranger","rogue": return "dexterity"
		"mage","necromancer": return "spell_power"
		_: return "strength"

static func description(entry: Dictionary) -> String:
	return L.t(INFO[id(entry)][1])

# Only unversioned roster rows used model 23 for the hooded rogue. Never
# reinterpret a new necromancer, or a cosmetic change made after migration.
static func upgrade(entry: Dictionary):
	if INFO.has(entry.get("class_id","")): return
	if entry.get("model",-1) == 23: entry.model = 22
	if entry.get("cloak",-1) == 23: entry.cloak = 22
	if entry.get("appearance",-1) == 23: entry.appearance = 22
	entry.class_id = id(entry)
