extends RefCounted

# The roster holds a permanent profession. Appearance is only a cosmetic override.
const IDS := ["barbarian","knight","mage","ranger","rogue","necromancer"]
const NAMES := ["Barbarzyńca","Rycerz","Mag","Tropiciel","Łotrzyk","Nekromanta"]
const FIRST := 18
const INFO := {
	"barbarian":["Topory · Siła","Rozkręca serię ciosów i dobija rannych.","wood_axe"],
	"knight":["Miecz i tarcza · Siła","Blokuje ciosy tarczą i odpowiada kontrą.","buckler"],
	"mage":["Kostury · Moc zaklęć","Rozdziela kule ognia i zamraża grupy wrogów.","ash_staff"],
	"ranger":["Łuki · Zręczność","Wypuszcza salwy i unieruchamia cele.","hunting_bow"],
	"rogue":["Sztylety · Zręczność","Atakuje z zasadzki i zatruwa ostrza.","scout_dagger"],
	"necromancer":["Różdżki · Moc zaklęć","Przyzywa dwa szkielety [3] i przeklina wrogów.","spark_wand"],
}

static func id(entry: Dictionary) -> String:
	var key: String = entry.get("class_id","")
	if INFO.has(key): return key
	var i := int(entry.get("model",entry.get("cloak",0))) - FIRST
	return IDS[i] if i >= 0 and i < IDS.size() else "knight"

static func title(entry: Dictionary) -> String:
	return NAMES[IDS.find(id(entry))]

static func specialty(entry: Dictionary) -> String:
	return INFO[id(entry)][0]

static func stat(entry: Dictionary) -> String:
	match id(entry):
		"ranger","rogue": return "dexterity"
		"mage","necromancer": return "spell_power"
		_: return "strength"

static func description(entry: Dictionary) -> String:
	return INFO[id(entry)][1]

# Only unversioned roster rows used model 23 for the hooded rogue. Never
# reinterpret a new necromancer, or a cosmetic change made after migration.
static func upgrade(entry: Dictionary):
	if INFO.has(entry.get("class_id","")): return
	if entry.get("model",-1) == 23: entry.model = 22
	if entry.get("cloak",-1) == 23: entry.cloak = 22
	if entry.get("appearance",-1) == 23: entry.appearance = 22
	entry.class_id = id(entry)
