extends "res://trakt_chart.gd"
## Keep every stone in view. Only this atlas accepts a destination from a
## server offer. The ordinary atlas and the quest trail have no travel UI.
signal chosen(id: String)
signal preview_changed(description: String)

const SHORT := {
	"KamienOsady":["Osada","Village"], "KamienMlyna":["Młyn","Mill"],
	"KamienRozstajow":["Rozstaje","Crossroads"], "KamienWozu":["Wóz","Cart"],
	"KamienWsi":["Wieś","Hamlet"], "KamienKaplicy":["Kaplica","Chapel"]
}
const DORMANT := Color("#bdb2a3")
var origin := ""
var markers := {}
var link := Control.new()
var arc := PackedVector2Array()
var hovered := ""
var focused := ""
var preview := ""
var phase := 0.0

func offer(source: String, destinations: Array):
	origin = source
	known_waystones = [source]
	pos = waystones[source]
	link.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(link)
	link.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	link.draw.connect(draw_link)
	var blank := StyleBoxEmpty.new()
	for id: String in waystones:
		var button := Button.new()
		button.name = id
		button.accessibility_name = L.t(Town.WAYSTONES[id])
		for state in ["normal","disabled","focus","pressed","hover","hover_pressed"]:
			button.add_theme_stylebox_override(state,blank)
		if id != source and id in destinations:
			known_waystones.append(id)
			button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
			button.pressed.connect(func(): chosen.emit(id))
			button.focus_entered.connect(func(): focused = id; update_preview())
			button.focus_exited.connect(func(): focused = ""; update_preview())
		else:
			button.disabled = true
			button.focus_mode = FOCUS_NONE
		button.mouse_entered.connect(func(): hovered = id; update_preview())
		button.mouse_exited.connect(func(): hovered = ""; update_preview())
		button.draw.connect(draw_marker.bind(id,button))
		markers[id] = button
		add_child(button)
	resized.connect(place_markers)
	place_markers()
	set_process(false)

func can_travel(id: String) -> bool:
	return id != origin and id in known_waystones

func hint() -> String:
	if preview == origin:
		return ("You are here" if L.english() else "Jesteś tutaj") + "  ·  " + L.t(Town.WAYSTONES[origin])
	if not preview.is_empty():
		var place := L.t(Town.WAYSTONES[preview])
		if can_travel(preview):
			return ("Click to travel" if L.english() else "Kliknij, aby podróżować") + "  ·  " + place
		return place + ("  ·  Visit to awaken" if L.english() else "  ·  Odwiedź, by przebudzić")
	if known_waystones.size() == 1:
		return "Visit another stone to awaken it." if L.english() else "Odwiedź kolejny kamień, by go przebudzić."
	return "Click a glowing stone to travel." if L.english() else "Kliknij rozświetlony kamień, aby się przenieść."

func update_preview():
	var next := hovered if not hovered.is_empty() else focused
	if next == preview: return
	if markers.has(preview): markers[preview].queue_redraw()
	preview = next
	if markers.has(preview): markers[preview].queue_redraw()
	phase = 0.0
	set_process(can_travel(preview))
	trace_link()
	preview_changed.emit(hint())

func _process(delta: float):
	phase = fmod(phase+delta*0.68,1.0)
	link.queue_redraw()

# The plate and the symbol share a single native button. Preserve the world
# coordinates at all window sizes, shortening labels before shrinking targets.
func marker_title(id: String) -> String:
	return SHORT[id][int(L.english())] if size.x < 625 else L.t(Town.WAYSTONES[id])

func place_markers():
	if size.x < 120 or size.y < 90: return
	var height := clampf((size.y-KEY_HEIGHT-32)*0.131,28,44)
	for id: String in markers:
		var at := waypoint_position(id)
		var button: Button = markers[id]
		var width := ceilf(CryptTheme.heading_font().get_string_size(marker_title(id),HORIZONTAL_ALIGNMENT_LEFT,-1,letter_size()).x)
		var left := id in ["KamienWozu","KamienRozstajow"]
		var half := height*0.5
		var span := minf(half+width+18.0,at.x-4 if left else size.x-at.x-4)
		button.size = Vector2(half+span,height)
		button.position = at-Vector2(span if left else half,half)
		button.queue_redraw()
	trace_link()

func letter_size() -> int:
	return 13 if size.x < 625 else 15

func _get_tooltip(_at: Vector2) -> String:
	return ""

func _gui_input(_event: InputEvent):
	# A fixed overview keeps the buttons under their world positions.
	pass

func _draw():
	if not is_instance_valid(cave) or size.x < 120 or size.y < 90: return
	draw_terrain(false)
	draw_landscape(false)
	for id in places:
		ink.landmark(self,to_page(places[id]),0.79,id)
	draw_rect(Rect2(Vector2.ZERO,size-Vector2(0,KEY_HEIGHT)),Color("#060c1740"))
	if size.x > 450: draw_compass()
	draw_legend()
	draw_frame()

func draw_legend():
	var top := size.y-KEY_HEIGHT
	draw_rect(Rect2(0,top,size.x,KEY_HEIGHT),INK)
	draw_line(Vector2(1,top),Vector2(size.x-1,top),FADED)
	var labels := ["You are here","Available","Dormant"] if L.english() else ["Jesteś tutaj","Dostępny","Uśpiony"]
	var font := get_theme_default_font()
	var gap := clampf(size.x*0.07,12,52)
	var width := gap*2
	for label: String in labels: width += font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+24
	var at := Vector2((size.x-width)*0.5+9,top+KEY_HEIGHT*0.5)
	for i in 3:
		draw_seal(self,at,0.51,i,false)
		draw_string(font,at+Vector2(14,4),labels[i],HORIZONTAL_ALIGNMENT_LEFT,-1,12,PAPER)
		at.x += font.get_string_size(labels[i],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x+24+gap

func draw_marker(id: String, button: Button):
	var at := waypoint_position(id)-button.position
	var kind := 0 if id == origin else 1 if can_travel(id) else 2
	var hot := id == preview and kind == 1
	var tint: Color = [GOLD,JADE,DORMANT][kind]
	var left := at.x > button.size.x*0.5
	var h := minf(14,button.size.y*0.5-1)
	var end := 1.0 if left else button.size.x-1.0
	var inset := 6.0 if left else -6.0
	var top := at.y-h
	var bottom := at.y+h
	var edge := PackedVector2Array([Vector2(at.x,top),Vector2(end+inset,top),Vector2(end,at.y),
		Vector2(end+inset,bottom),Vector2(at.x,bottom),Vector2(at.x,top)])
	button.draw_colored_polygon(edge,Color("#174442") if hot else Color("#10161af5"))
	button.draw_polyline(edge,INK,3.8,true)
	button.draw_polyline(edge,Color(tint,1.0 if hot or kind == 0 else 0.58),1.2,true)
	var radius := minf(17,at.y-2)
	var start := 9.0 if left else at.x + radius + 5.0
	var span := absf(at.x-end)-radius-12.0
	button.draw_string(CryptTheme.heading_font(),Vector2(start,at.y+5),marker_title(id),
		HORIZONTAL_ALIGNMENT_CENTER,span,letter_size(),Color.WHITE if hot else tint)
	draw_seal(button,at,radius/17.0,kind,hot)

# Gold compass needle at the source, a luminous rune on open stones and
# a closed padlock on undiscovered stones. Shape also communicates state.
func draw_seal(canvas: Control, at: Vector2, factor: float, kind: int, hot: bool):
	var tint: Color = [GOLD,JADE,DORMANT][kind]
	canvas.draw_set_transform(at,0,Vector2.ONE*factor)
	if hot:
		canvas.draw_circle(Vector2.ZERO,23,Color(JADE,0.2),true,-1,true)
		canvas.draw_arc(Vector2.ZERO,20,0,TAU,48,JADE,1.2,true)
	canvas.draw_circle(Vector2.ZERO,18,INK,true,-1,true)
	canvas.draw_circle(Vector2.ZERO,15,[Color("#583719"),Color("#0c4545"),Color("#2b292a")][kind],true,-1,true)
	canvas.draw_arc(Vector2.ZERO,15.7,0,TAU,48,tint,1.5,true)
	canvas.draw_arc(Vector2.ZERO,12.7,0,TAU,44,Color(tint,0.44),0.8,true)
	if kind == 0:
		canvas.draw_colored_polygon([Vector2(0,-10),Vector2(7,7),Vector2(0,4),Vector2(-7,7)],tint)
		canvas.draw_colored_polygon([Vector2(0,-10),Vector2(0,4),Vector2(-7,7)],PAPER)
	elif kind == 1:
		for i in 4:
			var p := Vector2.UP.rotated(i*PI*0.5)*15.8
			canvas.draw_circle(p,1.7,PAPER,true,-1,true)
		canvas.draw_polyline([Vector2(-6,7),Vector2(-5,-5),Vector2(0,-9),Vector2(5,-5),
			Vector2(6,7),Vector2(-6,7)],tint,1.6,true)
		canvas.draw_colored_polygon([Vector2(0,-5),Vector2(2.6,0),Vector2(0,5),Vector2(-2.6,0)],Color.WHITE)
	else:
		canvas.draw_arc(Vector2(0,-2),4,PI,TAU,15,tint,2.1,true)
		canvas.draw_rect(Rect2(-6,-2,12,9),tint)
		canvas.draw_circle(Vector2(0,1.5),1.6,INK)
		canvas.draw_line(Vector2(0,1),Vector2(0,5),INK,1.5)
	canvas.draw_set_transform(Vector2.ZERO)

# Pick the side of the arc that passes behind the fewest labels. Geometry
# changes only on a new selection or resize, never on a server tick.
func trace_link():
	arc.clear()
	link.queue_redraw()
	if not can_travel(preview): return
	var a := waypoint_position(origin)
	var b := waypoint_position(preview)
	var normal := a.direction_to(b).orthogonal()*minf(96,a.distance_to(b)*0.4)
	var fewest := 1000
	for side: float in [1.0,-1.0,1.8,-1.8]:
		var bend := a.lerp(b,0.5)+normal*side
		var curve := PackedVector2Array()
		var covered := 0
		for i in 41:
			var t := i/40.0
			var p := a.lerp(bend,t).lerp(bend.lerp(b,t),t)
			curve.append(p)
			if p.y < 3 or p.y > size.y-KEY_HEIGHT-3: covered += 10
			for key in markers:
				if key != origin and key != preview and markers[key].get_rect().has_point(p):
					covered += 1
		if covered < fewest:
			arc = curve
			fewest = covered
		if covered == 0: break

func draw_link():
	if arc.is_empty(): return
	link.draw_polyline(arc,Color("#07161ebf"),6,true)
	link.draw_polyline(arc,Color("#38e7e65e"),4,true)
	link.draw_polyline(arc,JADE,1.3,true)
	for i in 3:
		var t := fmod(phase+i/3.0,1.0)*(arc.size()-1)
		var segment := mini(floori(t),arc.size()-2)
		var spark := arc[segment].lerp(arc[segment+1],t-segment)
		link.draw_circle(spark,5,Color(JADE,0.3),true,-1,true)
		link.draw_circle(spark,2.2,Color.WHITE,true,-1,true)
