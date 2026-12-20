extends Control

const Trophies := preload("res://trophies.gd")
const Gear := preload("res://gear.gd")
const Style := preload("res://crypt_theme.gd")
const L := preload("res://language.gd")
const TINT := {0:Style.MUTED,3:Style.GOLD,6:Gear.COLORS[1],10:Gear.COLORS[2]}
const NAMES := {3:"Zapasy",6:"Rzadki sprzęt",10:"Epicki sprzęt"}

var amount := 0
var hero := ""
var gain := 0
var pulse := 0.0
var caption := true
var locale := ""
var last_xp := 0
var last_gold := 0
var totals := Vector2i.ZERO
var linger := 0.0

func _init(with_caption := true):
	caption = with_caption
	custom_minimum_size.y = 31 if caption else 22
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	visible = not caption

func refresh(p: Dictionary, safe := true):
	var value := Trophies.count(p)
	var who: String = p.get("character_id","")
	var xp: int = p.get("xp",0)
	var gold: int = p.get("gold",0)
	var same := hero == who and not who.is_empty()
	var rewards := Vector2i(maxi(0,xp-last_xp),maxi(0,gold-last_gold))
	last_xp = xp
	last_gold = gold
	if not same or safe or value < amount:
		if linger > 0.0: queue_redraw()
		totals = Vector2i.ZERO
		linger = 0.0
	elif caption and value > 0 and rewards != Vector2i.ZERO:
		totals += rewards
		linger = 2.0
		set_process(true)
		queue_redraw()
	if value == amount and hero == who and locale == L.selected: return
	gain = value-amount if same else 0
	pulse = 1.0 if caption and gain > 0 else 0.0
	hero = who
	amount = value
	locale = L.selected
	visible = amount > 0 or not caption
	set_process(pulse > 0 or linger > 0)
	queue_redraw()

func reset():
	hero = ""
	linger = 0.0
	totals = Vector2i.ZERO
	set_process(false)

func _process(delta: float):
	if pulse > 0.0:
		pulse = maxf(0,pulse-delta*1.1)
		queue_redraw()
	if linger > 0.0:
		linger = maxf(0,linger-delta)
		if linger == 0.0:
			totals = Vector2i.ZERO
			queue_redraw()
	if pulse <= 0.0 and linger <= 0.0: set_process(false)

func _draw():
	var cost := Trophies.unlocked(amount)
	var color: Color = TINT[cost]
	var y := 8.0 if caption else 11.0
	var span := size.x/Trophies.LIMIT
	var edge := Color("#0c0a0d")
	for i in range(1,Trophies.LIMIT+1):
		var tier := 3 if i <= 3 else 6 if i <= 6 else 10
		var tint: Color = TINT[tier]
		var x := roundf((i-1)*span)
		var bar := Rect2(x+1,y-2,roundf(i*span)-x-2,4)
		var fill := tint if i <= amount else tint.darkened(0.75)
		if i <= amount and i > amount-gain: fill = fill.lerp(Color.WHITE,pulse)
		draw_rect(bar.grow(1),edge)
		draw_rect(bar,fill)
		if i != tier: continue
		var center := Vector2(bar.end.x-6,y)
		draw_set_transform(center,PI/4)
		draw_rect(Rect2(-5,-5,10,10),edge)
		draw_rect(Rect2(-4,-4,8,8),tint if i <= amount else tint.darkened(0.45),false,1,true)
		draw_rect(Rect2(-2,-2,4,4),fill)
		draw_set_transform(Vector2.ZERO)
	if not caption: return
	var font := get_theme_default_font()
	var score := L.t("Trofea %d/10") % amount
	if pulse > 0.0: score += "  +%d" % gain
	draw_string(font,Vector2(0,27),score,HORIZONTAL_ALIGNMENT_LEFT,size.x,12,Style.GOLD.lerp(Color.WHITE,pulse))
	var note := L.t("Zapasy od 3") if cost == 0 else L.t(NAMES[cost])+L.t(" · ognisko")
	if linger > 0.0:
		var parts := PackedStringArray()
		if totals.x: parts.append(L.t("+%d PD") % totals.x)
		if totals.y: parts.append(L.t("+%d złota") % totals.y)
		note = "   ·   ".join(parts)
		color = Color("#b2e9b5")
	draw_string(font,Vector2(0,27),note,HORIZONTAL_ALIGNMENT_RIGHT,size.x,12,color)
