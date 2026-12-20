extends RefCounted

const L := preload("res://language.gd")

const Cave := preload("res://cave.gd")
const OATHS := {
	"spring": ["Źródło", "Mikstura odnawia dodatkowe 2 życia."],
	"iron": ["Żelazo", "Broń biała i łuki zadają dodatkowy 1 punkt obrażeń."],
	"ember": ["Żar", "Kula ognia i broń magiczna zadają dodatkowy 1 punkt obrażeń."]
}
const THRESHOLDS := [0,8,24,48,80,125,190,285,420,600]
const BELL_REACH := 2.4
const REWARD_TEXT := "15 złota · amulet Głos Popiołu (+2 do obrażeń fizycznych i magicznych)"
const QUEST := [
	"Kaplica Popiołu · pokonaj Dzwonnika na podejściu do kaplicy.",
	"Kaplica Popiołu · pociągnij za linę przed kaplicą [E].",
	"Wróć do Warty przy bramie osady po amulet i zapłatę."
]

static func level(xp: int) -> int:
	var result := 1
	while result < THRESHOLDS.size() and xp >= THRESHOLDS[result]:
		result += 1
	return result

static func progress(xp: int) -> String:
	var rank := level(xp)
	if rank == THRESHOLDS.size(): return L.t("Poziom %d") % rank
	return L.t("Poziom %d   ·   %d / %d PD") % [rank,xp,THRESHOLDS[rank]]

# Bars reset when a level is earned. Keep lifetime XP in progress() for the roster.
static func level_xp(xp: int) -> Vector2i:
	var rank := level(xp)
	if rank == THRESHOLDS.size(): return Vector2i.ZERO
	var floor_xp: int = THRESHOLDS[rank-1]
	return Vector2i(xp-floor_xp,THRESHOLDS[rank]-floor_xp)

static func level_progress(xp: int) -> String:
	var score := level_xp(xp)
	if score.y == 0: return progress(xp)
	return L.t("Poziom %d   ·   %d / %d PD") % [level(xp),score.x,score.y]

static func gain_xp(p: Dictionary, amount: int):
	var before := level(p.xp)
	p.xp = mini(p.xp + amount,THRESHOLDS.back())
	var gained := level(p.xp) - before
	p.max_hp += gained
	p.max_mana += gained
	p.hp += gained
	p.mana += gained

static func region(pos: Vector2) -> String:
	if pos.x < -100.0: return "Piwnica Spalonego Młyna"
	if Cave.inside(pos): return Cave.TITLE
	if pos.y <= -91: return "Kaplica Popiołu"
	if pos.y <= -55: return "Cmentarz przy rozstajach" if pos.x < 0 else "Wypalona wieś"
	if pos.y < -18: return "Spalony Młyn"
	return "Osada pod Dzwonnicą" if pos.y >= 1 else "Trakt pielgrzymów"
