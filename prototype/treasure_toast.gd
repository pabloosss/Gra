extends Control

const L := preload("res://language.gd")
const HUD := preload("res://field_hud.gd")
const Gear := preload("res://gear.gd")
const Style := preload("res://crypt_theme.gd")
const Socket := preload("res://item_inspector.gd").Socket
const DURATION := 3.8
const HEIGHT := 82
const LEFT := 85
const BRASS := Color("#dcb878")
const AMBER := Color("#ffda8f")

var socket := Socket.new("",false)
var source := ""
var title := ""
var rarity := ""
var coins := ""
var bottles := ""
var duplicate_note := ""
var accent := AMBER
var elapsed := 0.0
var rest_y := 0.0

func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(socket)
	socket.position = Vector2(12,10)
	socket.size = Vector2.ONE*62
	clear()

func _ready():
	set_process(visible)
	var hud := get_parent_control()
	hud.resized.connect(place)
	if hud is HUD:
		hud.location_card.resized.connect(place)
		hud.quest_card.resized.connect(place)
		hud.quest_card.visibility_changed.connect(place)

func reveal(chest_name: String, item: String, gold: int, potions: int, converted: bool):
	source = chest_name.to_upper()
	var has_gear := not item.is_empty()
	socket.quality = Gear.tier(item)
	accent = Gear.COLORS[socket.quality] if has_gear else AMBER
	socket.art = Gear.ui_texture(item) if has_gear else Style.Emblems.icon("coin")
	socket.queue_redraw()
	rarity = L.t(Gear.TIERS[socket.quality]).to_upper() if has_gear else ""
	title = Gear.title(item) if has_gear else "+" + L.t("%d złota") % gold
	coins = "+%d" % gold if has_gear and gold > 0 else ""
	bottles = "+%d" % potions if potions > 0 else ""
	duplicate_note = ("Duplicate sold" if L.english() else "Duplikat sprzedany") if converted else ""
	elapsed = 0.0
	show()
	place()
	set_process(true)
	_process(0.0)

func clear():
	hide()
	set_process(false)

func place():
	if not visible: return
	var hud := get_parent_control()
	var font := get_theme_default_font()
	var width := Style.heading_font().get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var header := font.get_string_size(source+rarity,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
	var footer := font.get_string_size(duplicate_note,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
	for value in [coins,bottles]:
		if not value.is_empty(): footer += 38+font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	size = Vector2(maxf(266,LEFT+18+maxf(width,maxf(header+28,footer))),HEIGHT)
	position.x = floorf((hud.size.x-size.x)*0.5)
	rest_y = 52
	if hud is HUD:
		# Use the gap between the top cards when it fits. On narrower screens
		# move below both cards, keeping a clear line of sight to the lock.
		var left: float = hud.location_card.get_rect().end.x+12
		var right: float = hud.quest_card.position.x-12 if hud.quest_card.visible else hud.size.x-12
		if right-left >= size.x and left-position.x <= 50:
			position.x = roundf(clampf(position.x,left,right-size.x))
		else:
			var limit := hud.size.y*0.5-HEIGHT-24
			var bottom: float = hud.location_card.get_rect().end.y
			if hud.quest_card.visible:
				var quest_bottom: float = hud.quest_card.get_rect().end.y
				if quest_bottom+6 > limit:
					# A long objective may wrap to three lines at 120%.
					position.x = minf(position.x,floorf(right-size.x))
				else:
					bottom = maxf(bottom,quest_bottom)
			rest_y = minf(bottom+14,limit)
	position.y = rest_y
	queue_redraw()

func _process(delta: float):
	elapsed += delta
	if elapsed >= DURATION:
		clear()
		return
	if elapsed-delta >= 0.74 and elapsed < DURATION-0.45: return
	var enter := 1.0-pow(1.0-minf(elapsed/0.23,1.0),3)
	var leave := smoothstep(DURATION-0.45,DURATION,elapsed)
	modulate.a = enter*(1.0-leave)
	position.y = roundf(rest_y+8*(1.0-enter))
	if elapsed-delta < 0.74: queue_redraw()

func _draw():
	var right := size.x-16
	var font := get_theme_default_font()
	var rim := Color("#98764c")
	var body := Rect2(Vector2.ZERO,size)
	draw_rect(body.grow(2),Color("#080609b3"))
	var shadow := Color("#141216f8")
	var warm := shadow.lerp(Color(accent,0.98),0.11)
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)]),
		PackedColorArray([warm,shadow,shadow,Color("#1c191df8")]))
	draw_rect(body.grow(-0.5),rim,false,1)
	draw_rect(body.grow(-3),Color("#eed29a36"),false,1)
	for side in [0.0,size.x]:
		var origin := Vector2(side,HEIGHT*0.5)
		draw_set_transform(origin,PI/4)
		draw_rect(Rect2(-4,-4,8,8),Color("#231c1c"))
		draw_rect(Rect2(-4,-4,8,8),BRASS,false,1)
		draw_rect(Rect2(-2,-2,4,4),accent)
	draw_set_transform(Vector2.ZERO)
	var only_gold := coins.is_empty() and bottles.is_empty() and duplicate_note.is_empty()
	var y := 30 if only_gold else 22
	draw_string(font,Vector2(LEFT,y),source,HORIZONTAL_ALIGNMENT_LEFT,-1,11,BRASS)
	if not rarity.is_empty():
		var length := font.get_string_size(rarity,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
		draw_string(font,Vector2(right-length,y),rarity,HORIZONTAL_ALIGNMENT_LEFT,-1,11,accent)
		var start := LEFT+font.get_string_size(source,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x+9
		draw_line(Vector2(start,y-4),Vector2(right-length-9,y-4),Color(BRASS,0.38))
	draw_string(Style.heading_font(),Vector2(LEFT,y+24),title,HORIZONTAL_ALIGNMENT_LEFT,-1,18,accent)
	var x := float(LEFT)
	for key in ["coin","potion"]:
		var value := coins if key == "coin" else bottles
		if value.is_empty(): continue
		draw_texture_rect(Style.Emblems.icon(key),Rect2(x,52,19,19),false)
		draw_string(font,Vector2(x+22,67),value,HORIZONTAL_ALIGNMENT_LEFT,-1,14,AMBER if key == "coin" else Style.PAPER)
		x += 38+font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	if not duplicate_note.is_empty():
		draw_string(font,Vector2(x,66),duplicate_note,HORIZONTAL_ALIGNMENT_RIGHT,right-x,12,Style.MUTED)
	# A brief moving highlight leaves the item, then the panel stays still.
	if elapsed < 0.74:
		var t := elapsed/0.74
		var point := Vector2(44+(right-44)*t,1)
		var glow := Color(AMBER,sin(t*PI))
		draw_line(point-Vector2(30,0),point+Vector2(12,0),glow,1.5,true)
		draw_line(point-Vector2(0,5),point+Vector2(0,5),glow,1.5,true)
