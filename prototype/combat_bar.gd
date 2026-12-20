extends Control

# Two fixed slots keep both actions in place as cooldowns and stacks change.
const L := preload("res://language.gd")
const Style := preload("res://crypt_theme.gd")
const Combat := preload("res://combat_style.gd")
const HEIGHT := 28
const WIDTH := 340
const GOLD := Color("#ffda8f")
const LOW := Color("#ff8676")
const EDGE := Color("#896b49")
var frame := Style.surface(Color("#19171af2"),EDGE,0)
var cap := Style.surface(Color("#302526"),Color("#987648"),0)
var power := ""
var defense := ""
var accent := Color.WHITE
var stacks := -1
var counter := 0.0
var guarding := false
var wait := ""
var power_warning := 0
var defense_warning := 0
var charge := 0.0

func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

func show_actions(id: String, p: Dictionary, amount: float, block: float, color: Color, spark: bool, weapon_cost: int):
	var remaining: int = p.get("combat_ticks",0)
	var cooldown: int = p.get("defense_ticks",0)
	var riposte := clampf(float(p.get("riposte_ticks",0))/Combat.COUNTER,0,1)
	var braced: bool = block > 0.1 or p.get("guarding",false)
	var engaged := riposte > 0 or braced or cooldown > 0 or amount > 0
	visible = engaged or remaining > 0
	if not visible: return
	self_modulate.a = 1.0 if engaged else minf(1.0,remaining/8.0)
	var attack := Combat.power_name(id)
	if spark: attack = "Spark" if L.english() else "Iskra"
	elif riposte > 0: attack = "Counter" if L.english() else "Kontra"
	var guard := Combat.defense_name(id)
	var count: int = clampi(p.get("momentum",0),0,2) if id in ["mage","barbarian"] else -1
	# A counter can use a quick tap. The fallback spark can never be charged.
	var cost := weapon_cost + (0 if riposte > 0 and amount <= 0 else Combat.POWER_COST)
	if spark: cost = Combat.SPARK_COST
	var stamina: float = p.get("stamina",0)
	var low_power := cost if stamina < cost else 0
	var low_defense := Combat.defense_cost(id)
	if braced or stamina >= low_defense: low_defense = 0
	var clock := ""
	if cooldown > 0:
		clock = "%.1f" % (ceilf(cooldown*0.5)/10.0)
		if not L.english(): clock = clock.replace(".",",")
	if (power == attack and defense == guard and wait == clock and counter == riposte
		and stacks == count and guarding == braced and accent == color and charge == amount
		and power_warning == low_power and defense_warning == low_defense): return
	power = attack
	defense = guard
	power_warning = low_power
	defense_warning = low_defense
	counter = riposte
	stacks = count
	guarding = braced
	accent = color
	charge = amount
	wait = clock
	queue_redraw()

func _draw():
	var font := get_theme_default_font()
	var mid := floorf(size.x*0.5)
	var key_left := "LMB" if L.english() else "LPM"
	var key_right := "RMB" if L.english() else "PPM"
	var ready := charge >= 1.0 or counter > 0
	var left := GOLD if ready else accent if charge > 0 else Style.PAPER
	var right := accent if guarding else Style.PAPER if wait.is_empty() else Style.MUTED
	if power_warning: left = LOW
	if defense_warning: right = LOW
	draw_style_box(frame,Rect2(Vector2.ZERO,size))
	draw_key(font,5,key_left,left if charge > 0 or counter > 0 else Style.GOLD)
	draw_key(font,mid+14,key_right,right if guarding else Style.GOLD)
	var left_room := mid-56
	if power_warning:
		draw_cost(font,mid-13,power_warning)
		left_room -= 24
	draw_string(font,Vector2(42,19),power,HORIZONTAL_ALIGNMENT_LEFT,left_room,11 if left_room < 80 else 12,left)
	var room := size.x-mid-60
	if not wait.is_empty():
		draw_string(font,Vector2(size.x-34,19),wait,HORIZONTAL_ALIGNMENT_RIGHT,27,12,Style.EMBER)
		room -= 28
	elif defense_warning:
		draw_cost(font,size.x-7,defense_warning)
		room -= 24
	draw_string(font,Vector2(mid+51,19),defense,HORIZONTAL_ALIGNMENT_LEFT,room,12,right)
	if ready or charge > 0:
		draw_rect(Rect2(4,HEIGHT-3,(mid-17)*(counter if counter > 0 else charge),2),left)
	if guarding:
		draw_rect(Rect2(mid+13,HEIGHT-3,mid-17,2),accent)
	# Two gems are usable charges. Other classes have a single brass divider.
	if stacks < 0:
		gem(Vector2(mid,14),accent)
	else:
		gem(Vector2(mid-5,14),accent if stacks >= 1 else Style.INK)
		gem(Vector2(mid+5,14),accent if stacks >= 2 else Style.INK)

func draw_cost(font: Font, end: float, cost: int):
	draw_texture_rect(Style.Emblems.icon("stamina"),Rect2(end-23,7,14,14),false)
	draw_string(font,Vector2(end-9,19),str(cost),HORIZONTAL_ALIGNMENT_RIGHT,9,12,LOW)

func draw_key(font: Font, x: float, key: String, tint: Color):
	draw_style_box(cap,Rect2(x,4,32,20))
	draw_string(font,Vector2(x,18),key,HORIZONTAL_ALIGNMENT_CENTER,32,11,tint)

func gem(at: Vector2, color: Color):
	draw_set_transform(at,PI*0.25)
	draw_rect(Rect2(-3.2,-3.2,6.4,6.4),EDGE)
	draw_rect(Rect2(-2.2,-2.2,4.4,4.4),color)
	draw_set_transform(Vector2.ZERO)
