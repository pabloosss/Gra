extends RefCounted

# A common lighting palette for the inventory and the merchant. Rasterize each
# silhouette once at the largest UI size, independently of the loot sprites.
static var icons := {}

const PALETTES := {
	"steel":["fff9ed","b5d4e4","7389a0","323548","b9dbe8"],
	"gold":["fff9d1","ffda79","d08a31","723311","ffbc59"],
	"bronze":["ffefc2","ffb778","b86333","532519","e69a54"],
	"shade":["736578","3d3947","242538","141220","53435a"],
	"glass":["ecffff","9edcef","5783a2","233044","81c9e6"],
	"ruby":["ffb38b","ff453f","ca0c26","66051c","ff3e21"],
	"violet":["e8c1ff","bd88f2","775399","352252","9572b2"],
	"leaf":["c1de8a","72aa68","3b7052","19352f","51966d"],
	"hide":["f0b37a","be7646","875338","432323","b9764e"],
	"ice":["f4ffff","77fffa","04c9cf","085295","4ccfea"]
}

static func texture(id: String) -> Texture2D:
	if icons.has(id): return icons[id]
	var shape := ""
	match id:
		"potion": shape = potion()
		"helm": shape = helm()
		"seer_mask": shape = mask()
		"leather_armor","iron_armor": shape = cuirass(id == "iron_armor")
		"leather_gloves","mage_gloves": shape = glove(id == "mage_gloves")
		"pants","runner_legs": shape = leggings(id == "runner_legs")
		"ember_ring","iron_ring","well_ring","seam_signet","slag_ring": shape = ring(id)
		"power","magic","bellheart","miners_knot": shape = pendant(id)
		_: return null
	var defs := ""
	for metal in PALETTES:
		if not shape.contains("url(#"+metal+")"): continue
		var stops := ""
		for i in 5:
			stops += '<stop offset="%s" stop-color="#%s"/>' % [i*0.25,PALETTES[metal][i]]
		defs += '<linearGradient id="%s" x1="0" y1="0" x2="1" y2="0.55">%s</linearGradient>' % [metal,stops]
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="160" height="160" viewBox="0 0 100 100"><defs>%s</defs><g stroke-linejoin="round" stroke-linecap="round">%s</g></svg>' % [defs,shape]
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK: return null
	image.generate_mipmaps()
	icons[id] = ImageTexture.create_from_image(image)
	return icons[id]

static func path(d: String, fill: String, stroke := "#17121d", width := 1.8) -> String:
	var paint := "url(#"+fill+")" if PALETTES.has(fill) else fill
	return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % [d,paint,stroke,width]

static func line(d: String, color: String, width := 1.7) -> String:
	return path(d,"none",color,width)

static func spark(x: int, y: int, radius: int) -> String:
	return '<g transform="translate(%d %d) scale(%s)">' % [x,y,radius*0.1] + path("M0 -10 L2 -2 9 0 2 2 0 10 -2 2 -9 0 -2 -2Z","#fffcdc","none") + '</g>'

static func potion() -> String:
	return (
		path("M37 5 Q50 2 63 5 L60 23 H40Z","hide") +
		path("M37 17 H63 V35 C63 42 86 43 86 64 Q86 95 50 96 Q14 95 14 64 C14 43 37 42 37 35Z","glass","#c8ecfb",1.3) +
		path("M22 56 C35 61 53 49 78 54 C87 76 72 92 50 92 C26 92 12 74 22 56Z","ruby","#6f1426") +
		path("M21 56 Q47 46 79 54 Q51 62 21 56Z","#ff8b79","#ff4646",1.3) +
		line("M25 67 Q28 78 38 81 M45 21 V34 L34 42","#f9f8ef",4) +
		line("M72 71 Q70 83 52 87","#ff7561",2) +
		path("M32 14 H68 L69 22 H31Z M34 30 H66 V38 H34Z","gold") +
		path("M50 27 L57 34 50 42 43 34Z","ruby","#ffd272") + spark(29,53,8)
	)

static func helm() -> String:
	return (
		path("M11 61 Q20 85 50 84 Q82 85 90 61 L83 50 H16Z","shade") +
		path("M12 61 L15 85 33 93 29 66 44 61Z M88 61 L85 85 67 93 71 66 56 61Z","steel") +
		path("M10 62 Q8 12 50 8 Q92 12 90 62 Q50 49 10 62Z","steel") +
		path("M42 8 L50 4 58 8 55 48 45 48Z","steel","#333446",1.4) +
		path("M6 54 L50 44 94 54 94 63 57 57 55 85 50 92 45 85 43 57 6 63Z","steel") +
		line("M7 54 L50 44 93 54 M49 53 V85 M21 41 Q24 24 36 22","#fff7d9",2.3) +
		line("M18 57 l1 0 M32 54 l1 0 M67 54 l1 0 M81 57 l1 0","#cc8338",4.4) +
		path("M50 43 L58 50 50 59 42 50Z","gold") + spark(24,33,8)
	)

static func mask() -> String:
	return (
		path("M6 13 L23 23 50 13 77 23 94 13 86 49 78 69 50 94 22 69 14 49Z","violet","#1c1925",2.6) +
		path("M14 36 L45 45 39 61 22 57Z M86 36 L55 45 61 61 78 57Z","#191024") +
		path("M21 44 L40 49 37 55 26 52Z M79 44 L60 49 63 55 74 52Z","#89fffe","#43bbc3",1.4) +
		path("M7 13 L29 28 50 10 71 28 93 13 85 32 68 39 50 27 32 39 15 32Z","gold") +
		path("M50 15 L58 27 50 36 42 27Z","ice","#fff5b0",1.5) +
		path("M50 39 L58 67 50 83 42 67Z","violet","#e3b2fb",1.4) +
		line("M19 54 L25 68 49 89 75 68 81 54","#e8bc78",2.2) + spark(48,24,7)
	)

static func cuirass(iron: bool) -> String:
	var material := "steel" if iron else "hide"
	var highlight := "#fffbe9" if iron else "#efb780"
	var art := (
		path("M33 8 Q50 13 67 8 L88 19 75 54 80 87 50 96 20 87 25 54 12 19Z","shade") +
		path("M24 64 L50 73 76 64 82 85 50 95 18 85Z",material) +
		path("M24 53 L50 62 76 53 79 73 50 84 21 73Z",material) +
		path("M17 25 L34 7 Q37 23 50 26 Q63 23 66 7 L83 25 76 61 50 73 24 61Z",material) +
		line("M24 72 L50 81 76 72 M24 59 L50 70 76 59 M32 9 Q37 26 50 29 Q63 26 68 9",highlight,2) +
		path("M8 16 L27 7 34 8 24 36 4 31Z M92 16 L73 7 66 8 76 36 96 31Z",material) +
		line("M10 17 L27 10 M74 10 L91 17",highlight,3)
	)
	if iron:
		art += (
			path("M4 26 L26 31 24 38 3 32Z M96 26 L74 31 76 38 97 32Z","gold") +
			path("M50 29 L57 53 50 70 43 53Z","steel","#515465",1.3) +
			path("M22 33 L50 47 78 33 76 43 50 60 24 43Z","gold","#603819") +
			line("M24 34 L50 48 76 34 M50 30 V45","#fffacc",2) + spark(29,37,8)
		)
	else:
		art += (
			path("M12 17 L21 10 77 57 73 67Z","hide","#522723") +
			path("M31 31 L40 21 59 37 50 48Z","gold") +
			path("M38 31 L41 27 52 37 49 41Z","#5a3020") +
			line("M13 25 h1 M83 24 h1 M32 54 h1 M66 32 h1 M31 68 h1 M68 68 h1","#ffd681",5.2) + spark(40,25,6)
		)
	return art

static func glove(magic: bool) -> String:
	var material := "violet" if magic else "hide"
	var highlight := "#ebc7ff" if magic else "#f9c48e"
	var art := (
		path("M28 66 L8 44 Q5 33 15 34 L25 41 22 17 Q22 7 33 10 L38 32 39 7 Q46 -1 52 7 L53 31 58 10 Q68 6 70 15 L66 35 L74 21 Q84 17 85 28 L76 53 69 68Z",material) +
		line("M11 39 L23 50 M27 17 L30 31 M44 10 L44 28 M62 15 L59 28 M78 26 L74 33",highlight,2.4) +
		path("M29 36 L47 32 73 39 67 57 49 67 31 56Z",material,"#2b1825") +
		path("M27 58 Q47 70 70 60 L76 90 49 96 20 90Z",material) +
		path("M26 56 Q47 65 71 57 L72 66 Q48 74 25 65Z M21 82 L49 88 75 82 76 91 49 96 20 91Z","gold" if magic else "bronze")
	)
	if magic:
		art += (
			path("M50 31 L68 48 50 71 32 48Z","gold") +
			'<g transform="translate(7 28) scale(0.86)">' + gem("ice") + '</g>' +
			line("M30 72 L48 82 68 72","#ffd979",3)
		)
	else:
		art += (
			line("M34 41 h1 M45 39 h1 M56 40 h1 M66 43 h1 M31 75 h1 M66 75 h1","#ffd477",5.3) +
			line("M37 49 l1 5 M48 48 v9 M60 49 l-2 5",highlight,2.2) +
			path("M40 69 H58 V84 H40Z","gold") + path("M45 73 H53 V80 H45Z","#552e1e") + spark(41,72,6)
		)
	return '<g transform="rotate(18 50 50)">' + art + '</g>'

static func leggings(runner: bool) -> String:
	var cloth := "leaf" if runner else "hide"
	var piping := "#b3db79" if runner else "#efbe8f"
	var art := (
		path("M18 9 L82 9 89 50 83 94 57 94 50 49 43 94 17 94 11 50Z",cloth) +
		path("M17 25 H83 L75 40 56 32 52 46 44 32 25 40Z","#204232" if runner else "#67351b","none") +
		line("M25 29 L19 48 22 83 M75 29 L81 48 78 83",piping,2.4) +
		path("M15 8 H85 V25 H15Z M15 82 H45 L44 94 H17Z M55 82 H85 L83 94 H56Z","hide") +
		path("M38 6 H62 V27 H38Z","gold") + path("M44 12 H56 V21 H44Z","#4d2b1f") +
		line("M22 15 h2 M30 15 h2 M68 15 h2 M76 15 h2","#ffdc87",3.3) +
		line("M19 87 H40 M60 87 H81","#d9944c",1.8)
	)
	if runner:
		art += path("M16 40 L43 58 41 65 15 50Z M84 40 L57 58 59 65 85 50Z M16 57 L42 72 41 78 17 68Z M84 57 L58 72 59 78 83 68Z","gold","#554028",1.3)
	else:
		art += path("M24 50 L42 54 39 72 25 73Z M76 50 L58 54 61 72 75 73Z","hide","#66371c",1.4)
		art += line("M28 52 l-1 4 M34 53 l-1 4 M72 52 l1 4 M66 53 l1 4",piping,1.9)
	return art

static func gem(paint: String) -> String:
	return (
		path("M50 8 L66 24 50 43 34 24Z",paint,"#ffdf93",2.5) +
		path("M36 24 L50 10 46 24Z","#fff6b8","none") +
		path("M46 24 L64 24 50 41Z",paint,"none") +
		line("M42 23 L50 16 58 23 50 33Z","#ffefd6",1.2) + spark(43,19,6)
	)

static func ring(id: String) -> String:
	var metal := "steel" if id in ["iron_ring","seam_signet","slag_ring"] else "gold"
	var art := (
		path("M24 55 C24 20 76 20 76 55 L66 57 Q66 39 50 39 Q34 39 34 57Z","shade") +
		path("M17 48 L28 26 41 31 30 55 C24 94 76 94 70 55 L59 31 72 26 83 48 C93 109 7 109 17 48Z",metal) +
		path("M19 39 L30 27 39 37 32 52Z M81 39 L70 27 61 37 68 52Z",metal) +
		line("M21 56 Q18 81 43 89","#fff7d5",2.5)
	)
	match id:
		"iron_ring":
			art += path("M28 16 L42 7 70 13 72 34 53 47 28 36Z","bronze")
			art += path("M34 19 L44 13 64 18 65 31 52 39 34 32Z","bronze","#ffd8a9")
			art += line("M42 22 h16 M50 23 v10","#66341a",3.2)
		"well_ring": art += gem("ice")
		"seam_signet":
			art += path("M11 26 L34 31 33 12 50 21 67 12 66 31 89 26 75 45 50 51 25 45Z","steel","#ffe4a3")
			art += gem("violet")
		"ember_ring","slag_ring":
			var fire := "gold" if id == "ember_ring" else "ruby"
			art += path("M50 47 C20 47 27 19 39 14 Q37 23 43 25 Q55 16 50 3 C63 7 65 23 60 29 Q65 29 71 20 Q79 45 50 47Z",fire,"#ffad38")
			art += path("M50 44 Q36 40 49 28 L53 20 Q59 36 58 36 L63 33 Q61 43 50 44Z","#fff6aa","none")
			if id == "slag_ring":
				art += line("M20 53 L27 60 21 65 30 72 M79 53 L73 60 79 65 70 72","#ff7128",3)
	return art + spark(28,37,8)

static func pendant(id: String) -> String:
	var metal := "steel" if id == "magic" else "bronze" if id == "power" else "gold"
	var art := path("M8 9 Q19 35 50 45 Q81 35 92 9","none","#2e1821",8)
	art += line("M8 9 Q19 35 50 45 Q81 35 92 9","#adcdea" if id == "magic" else "#eaaa56",5)
	for side in [1,-1]:
		for i in 4:
			var x: int = 50+side*[12,21,30,37][i]
			var y: int = [40,35,28,19][i]
			art += path("M%d %d l4 -5 5 5 -5 5Z" % [x-4,y],metal,"#452823",1.2)
	art += path("M43 32 H57 L59 50 H41Z",metal)
	match id:
		"bellheart":
			art += path("M42 81 Q41 98 50 98 Q59 98 58 81Z","ruby","#ffb046")
			art += path("M16 85 Q30 74 30 54 C30 33 70 33 70 54 Q70 74 84 85Z","gold")
			art += path("M17 78 Q50 71 83 78 L87 87 H13Z","gold")
			art += line("M36 65 Q36 49 44 46 M21 79 Q50 74 79 79","#ffefac",3.8) + spark(36,52,7)
		"miners_knot":
			art += path("M50 30 L82 64 50 97 18 64Z M50 45 L35 64 50 82 65 64Z","gold")
			art += path("M21 42 L71 88 77 82 29 37Z M79 42 L29 88 23 82 71 37Z","gold")
			art += '<g transform="translate(0 38)">' + gem("ruby") + '</g>'
		_:
			art += path("M22 62 L50 35 78 62 50 96Z M36 62 L50 80 64 62 50 49Z",metal)
			art += path("M19 58 L28 54 37 62 29 71 19 68Z M81 58 L72 54 63 62 71 71 81 68Z",metal)
			art += '<g transform="translate(0 18)">' + gem("ice" if id == "power" else "violet") + '</g>'
	return art + spark(22,28,8)
