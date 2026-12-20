extends RefCounted

# A 48-unit drawing grid keeps the engraved cuts legible down to 18 px.
# The same mipmapped texture is shared by all buttons and character sheets.
const TrinketArt := preload("res://trinket_art.gd")
const GOLD := ["#fff1c0","#edbd71","#b47439"]
const PAINT := {
	"strength":["#fff4cd","#ffbc78","#cd6034"],
	"dexterity":["#dbffde","#71ebc1","#27956e"],
	"spell_power":["#f0ceff","#bf82ff","#7138b6"],
	"max_hp":["#ff9883","#ed454c","#a60e39"],
	"max_mana":["#b3efff","#4999ff","#284fc4"],
	"stamina":["#ddffa9","#89d78c","#31906b"],
	"defense":["#c0f5ef","#5dbfb9","#296681"],
	"skill_barbarian":["#ffe1bd","#ff7062","#cd1944"],
	"skill_knight":["#fff4c2","#ffcd65","#b57525"],
	"skill_mage":["#edfeff","#79dcff","#3479ff"],
	"skill_ranger":["#f0ffd6","#b2f891","#43ad7c"],
	"skill_rogue":["#fce5ff","#d691ff","#7b47e7"],
	"skill_necromancer":["#d0fff2","#40e3bb","#118674"],
	"skull":["#fffce7","#e8dab7","#a78b66"],
	"fireball":["#ffd06b","#ff872d","#df3523"]
}
static var textures := {}

static func tint(key: String) -> Color:
	if key.begins_with("skill_") and PAINT.has(key): return Color(PAINT[key][1]).lightened(0.25)
	match key:
		"strength": return Color("#ffc586")
		"dexterity": return Color("#86e8be")
		"spell_power": return Color("#d7adff")
		"max_hp": return Color("#ff9290")
		"max_mana": return Color("#89caff")
		"max_stamina": return Color("#a9e49b")
	return Color(GOLD[0])

static func icon(key: String) -> Texture2D:
	if key == "summon": key = "skill_necromancer"
	if key == "max_stamina": key = "stamina"
	if key == "potion": return TrinketArt.texture(key)
	if textures.has(key): return textures[key]
	var drawing := emblem(key)
	if drawing.is_empty(): return null
	var colors: Array = PAINT.get(key,GOLD)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 48 48">'
	svg += '<defs><linearGradient id="t" x1="0" y1="0" x2="0.45" y2="1">'
	svg += '<stop stop-color="%s"/><stop offset="0.48" stop-color="%s"/><stop offset="1" stop-color="%s"/>' % colors
	svg += '</linearGradient></defs><g stroke-linejoin="round" stroke-linecap="round">' + drawing + '</g></svg>'
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK: return null
	image.generate_mipmaps()
	textures[key] = ImageTexture.create_from_image(image)
	return textures[key]

static func fill(d: String, paint := "url(#t)", edge := "none", width := 1.5) -> String:
	return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % [d,paint,edge,width]

static func line(d: String, paint: String, width := 2.0) -> String:
	return fill(d,"none",paint,width)

static func emblem(key: String) -> String:
	match key:
		"skull":
			return (
				fill("M6 22Q4 4 24 3Q44 4 42 22L39 26L40 32L34 34L32 42L24 45L16 42L14 34L8 32L9 26Z","url(#t)","#241810",2) +
				fill("M10 19L22 22Q22 32 13 29L10 25Z M38 19L26 22Q26 32 35 29L38 25Z M24 28L27 34H21Z","#221c22") +
				line("M14 24L18 25M34 24L30 25","#5cffe6",3) +
				line("M16 37H32M20 36V40M24 36V41M28 36V40","#5b4431",1.6) +
				fill("M7 12L19 13L24 7L29 13L41 12L28 16L24 19L20 16Z","#b6742d","#ffdf8c") +
				fill("M24 10L27 14L24 17L21 14Z","#74ffe7")
			)
		"arena":
			var sword := (fill("M3 2 L13 5 35 29 30 34 6 13Z","url(#t)","#241810",2)
				+ line("M7 6 L31 31","#fff3cc",1.6)
				+ line("M32 32 L43 43","#a77143",5)
				+ fill("M24 37 L37 24 40 27 27 40Z M39 43 43 39 47 43 43 47Z","url(#t)","#271911",1.4))
			return sword + '<g transform="translate(48 0) scale(-1 1)">' + sword + '</g>'
		"coin":
			return '<circle cx="24" cy="24" r="22.5" stroke="#29170c" stroke-width="2.5" fill="url(#t)"/><circle cx="24" cy="24" r="15" fill="#af641d" stroke="#ffdf91" stroke-width="1.5"/>' + fill("M24 12L36 24L24 36L12 24Z","#ffe39d")
		"strength":
			return (
				fill("M12 30 L33 5 46 2 43 15 18 36Z","url(#t)","#ffd8a1") +
				fill("M13 30 L33 5 46 2 18 31Z","#fff1cf") +
				line("M19 29 L39 9","#bd6027",2.5) +
				fill("M3 40 L15 28 20 33 8 45Z","#e28a50","#5f3024") +
				fill("M3 25 L9 23 25 39 23 45 18 37 11 30Z M2 40 L8 39 9 45 3 46Z","#ffcb71","#ffe4a0") +
				fill("M10 32 L16 27 21 32 16 38Z","#76301b","#ffb65c") +
				fill("M13 32 L16 29 19 32 16 35Z","#ffe49f")
			)
		"dexterity":
			return (
				line("M3 5 L11 37 43 45","#b7e7d4",2.4) +
				fill("M2 3 Q7 7 12 6 Q26 5 31 16 L32 17 Q43 22 42 36 Q41 41 45 46 Q38 45 37 37 Q36 24 27 21 Q24 12 11 11 Q3 10 2 3Z","url(#t)","#b6ffe3") +
				line("M8 40 L40 8","#164f49",5.5) +
				line("M8 40 L40 8","#efffe8",3) +
				fill("M2 45 L4 35 12 28 11 37 20 36 13 44Z","url(#t)","#a9ffce") +
				fill("M46 2 L41 18 37 11 30 7Z","#85f9c5","#e2fff0") +
				fill("M46 2 L37 11 30 7Z","#f8fff4")
			)
		"spell_power":
			return (
				fill("M23 45 Q-3 39 9 14 Q9 23 14 24 Q13 17 20 10 Q24 6 22 1 Q36 9 32 23 Q37 20 38 14 Q53 35 28 45 Q39 34 29 26 Q31 30 26 33 Q27 23 22 18 Q23 25 18 29 Q12 36 23 45Z","url(#t)","#cf9eff",1) +
				fill("M24 24 L28 33 34 35 28 37 24 46 20 37 14 35 20 33Z","#faf0ff") +
				fill("M35 2 L37 7 42 9 37 11 35 16 33 11 28 9 33 7Z","#e7c2ff")
			)
		"max_hp":
			return (
				fill("M24 44 L7 28 Q-2 17 6 9 Q14 1 24 12 Q34 1 42 9 Q50 17 41 28Z","url(#t)","#ff9887",1.8) +
				fill("M5 18 L14 11 24 17 35 11 43 18 33 19 24 39 15 19Z","#ff6456") +
				fill("M15 19 H33 L24 39Z","#dc2247") +
				fill("M24 39 L33 19 43 18Z","#a91734") +
				line("M8 16 Q10 9 16 11","#fff1d2",3.5)
			)
		"max_mana":
			return (
				fill("M24 2 Q28 10 38 21 C48 34 36 45 24 45 C11 45 0 34 10 21 Q20 10 24 2Z","url(#t)","#a9dcff",1.8) +
				fill("M24 4 L24 39 12 27Z","#6ecaff") +
				fill("M24 4 L37 27 24 39Z","#3f7de8") +
				fill("M24 13 L30 26 24 35 18 26Z","#cef5ff") +
				line("M11 30 Q12 37 19 39","#edfaff",3)
			)
		"stamina":
			return (
				fill("M9 34 Q7 27 13 19 L14 25 17 13 Q24 4 46 2 L40 17 31 21 38 21 32 29 23 30 28 33 Q20 37 12 36Z","url(#t)","#b6edac",1.5) +
				fill("M10 35 Q17 22 44 4 L32 23 24 24 27 27Z","#489f72") +
				line("M3 45 Q14 28 38 10","#dafcb8",3.3)
			)
		"defense":
			return (
				fill("M24 2 L43 9 V21 Q42 36 24 46 Q6 36 5 21 V9Z","url(#t)","#c5e1e9",2.0) +
				fill("M24 8 L38 13 V21 Q37 32 24 40 Q11 32 10 21 V13Z","#225265","#132534",2) +
				fill("M24 8 L10 13 Q9 31 24 40Z","#67bfbd") +
				fill("M24 10 L28 20 36 22 28 25 24 38 20 25 12 22 20 20Z","#e0fffc")
			)
		"skill_barbarian":
			return (
				fill("M5 33 C-1 16 15 1 32 6 L27 1 Q50 8 45 30 Q44 18 32 13 C18 7 6 19 5 33Z","url(#t)","#ff8774",1) +
				fill("M43 15 C49 32 33 47 16 42 L21 47 Q-2 40 3 18 Q4 30 16 35 C30 41 42 29 43 15Z","#eb2840","#ff8067",1) +
				fill("M14 30 Q9 15 26 13 Q13 20 14 30Z M34 18 Q39 33 22 35 Q35 28 34 18Z","#ff6951") +
				fill("M26 13 Q25 16 30 23 Q34 32 24 33 Q14 32 18 23Z","url(#t)","#ffdbb0",1) +
				line("M21 25 Q20 28 23 29","#fff1d2",2)
			)
		"skill_knight":
			return (
				fill("M1 12 L14 16 V31 L6 26 12 26 3 20 11 21Z M47 12 L34 16 V31 L42 26 36 26 45 20 37 21Z","url(#t)","#ffd079",1) +
				fill("M24 5 L39 11 37 26 Q36 35 24 44 Q12 35 11 26 L9 11Z","url(#t)","#ffefbf",1.3) +
				fill("M24 9 L35 14 33 26 Q32 32 24 39 Q16 32 15 26 L13 14Z","#773823") +
				fill("M24 9 L35 14 33 26 Q32 32 24 39Z","#4d2430") +
				fill("M24 11 L27 18 33 21 27 23 24 36 21 23 15 21 21 18Z","#fff7c0") +
				line("M13 3 L15 6 M35 3 L33 6 M24 1 V3","#ffe4a0",2.4)
			)
		"skill_mage":
			return (
				line("M12 14 L4 29 13 27 8 37 M34 6 L43 4 38 14 46 13 35 34","#368fff",2.5) +
				fill("M25 3 L39 2 26 19 39 16 9 46 18 27 9 30Z","url(#t)","#97e7ff",1.8) +
				fill("M33 5 L21 21 33 19 13 41 23 24 14 26Z","#f0ffff") +
				fill("M40 25 L42 32 47 35 42 37 39 44 38 37 32 35 38 32Z","#a7faff")
			)
		"skill_ranger":
			return (
				line("M20 5 L5 32 M31 2 L10 42 M42 7 L24 42","url(#t)",3.6) +
				fill("M2 36 L3 22 7 27 14 28Z M24 44 L25 30 29 35 36 36Z","url(#t)","#b6ffc1",1) +
				fill("M8 46 L10 29 14 36 23 36Z","#f1ffd0","#b1ffbe",1.2) +
				fill("M13 13 L14 5 20 2 24 4 23 11 16 15Z M35 15 L36 7 42 3 46 5 45 13 38 17Z","url(#t)") +
				line("M28 8 L15 34","#f7ffe6",2)
			)
		"skill_rogue":
			return (
				fill("M2 20 L26 14 22 20Z M1 29 L19 24 16 29Z M12 35 L24 33 20 38Z","url(#t)") +
				fill("M46 2 L40 19 22 34 15 27 30 9Z","url(#t)","#edcfff") +
				fill("M46 2 L18 30 15 27 30 9Z","#fff1fb") +
				line("M18 30 L6 42","#6b3bb4",6) +
				line("M18 30 L6 42","#dfb8ff",2.3) +
				fill("M7 23 L16 22 26 32 25 41 18 31Z M2 40 L7 38 11 42 7 46 2 45Z","url(#t)","#ead6ff",1.4) +
				fill("M34 28 L36 34 43 37 36 39 34 46 32 39 26 37 32 34Z","#e4caff")
			)
		"skill_necromancer":
			return (
				fill("M15 42 Q1 35 4 20 L10 26 Q6 13 19 5 L17 13 Q25 9 26 1 Q37 7 36 21 L43 13 Q50 33 33 42Z","url(#t)","#5affd3",1) +
				fill("M13 34 Q2 14 23 10 Q44 12 35 34 L31 36 30 42 24 45 18 42 17 36Z","#fff2cf","#183639",2) +
				fill("M24 13 Q40 17 34 31 L29 34 29 41 24 43Z","#d2c19f") +
				fill("M12 23 L22 26 Q21 34 14 31Z M36 23 L26 26 Q27 34 34 31Z M24 30 L27 35 21 35Z","#103035") +
				line("M16 27 L19 28 M32 27 L29 28","#53fbd1",2.5) +
				line("M21 39 L21 43 M27 39 L27 43","#183639",1.8) +
				fill("M24 12 L27 17 24 22 21 17Z","#217567") +
				fill("M24 14 L25 17 24 20 23 17Z","#88ffe2")
			)
		"fireball":
			return (
				fill("M3 31 Q5 20 17 15 L12 14 Q22 7 34 7 L27 11 46 2 38 22 44 15 Q39 31 27 41 Q17 49 8 42 Q2 38 3 31Z","url(#t)","#ffa34c") +
				fill("M8 26 Q12 20 24 19 L22 22 38 10 28 26 32 24 26 34 Q23 43 14 41 Q4 39 8 26Z","#ffcf50") +
				fill("M10 32 A7 7 0 1 0 24 32 A7 7 0 1 0 10 32Z","#fff6c1")
			)
		"stats":
			return (
				fill("M4 23 Q6 5 24 5 Q42 5 44 23 L38 29 38 39 28 45 29 31 36 24 26 27 26 40 24 44 22 40 22 27 12 24 19 31 20 45 10 39 10 29Z") +
				fill("M20 5 L24 2 28 5 26 18 24 21 22 18Z","#fff0bc","#6d4325") +
				line("M8 21 L17 20 24 24 31 20 40 21","#6d4325",2.5) +
				fill("M24 18 L28 22 24 26 20 22Z","#fff2c5")
			)
		"map":
			return (
				line("M7 24 A17 17 0 1 0 41 24 A17 17 0 1 0 7 24Z","url(#t)",3.8) +
				fill("M24 1 L28 12 24 10 20 12Z M24 47 L20 36 24 38 28 36Z M1 24 L12 20 10 24 12 28Z M47 24 L36 28 38 24 36 20Z") +
				fill("M9 39 L19 19 39 9 29 29Z","url(#t)","#362329",2) +
				fill("M9 39 L19 19 39 9Z","#fff0ba") +
				fill("M20 24 L24 20 28 24 24 28Z","#613619")
			)
		"journal":
			return (
				fill("M3 8 Q15 5 24 12 Q33 5 45 8 V40 Q35 36 24 43 Q13 36 3 40Z") +
				fill("M7 12 Q16 10 22 15 V36 Q16 32 7 34Z M41 12 Q32 10 26 15 V36 Q32 32 41 34Z","#5e3826") +
				line("M10 17 Q14 16 18 19 M10 23 Q14 22 18 25 M10 29 Q14 28 18 30 M30 19 Q34 16 38 17 M30 25 Q34 22 38 23","#ffdc90",2.6) +
				fill("M30 7 L36 5 V19 L33 16 30 20Z","#ffefbf")
			)
		"talents":
			return (
				line("M24 41 V11 M24 33 L9 23 V15 M24 33 L39 23 V15 M15 44 L24 38 33 44","#daa561",3.8) +
				fill("M24 1 L32 10 24 20 16 10Z M9 7 L16 15 9 23 2 15Z M39 7 L46 15 39 23 32 15Z M24 24 L31 31 24 38 17 31Z") +
				fill("M24 6 L28 10 24 15 20 10Z M9 12 L12 15 9 18 6 15Z M39 12 L42 15 39 18 36 15Z","#754123")
			)
		"bag":
			return (
				line("M15 13 V9 Q15 3 24 3 Q33 3 33 9 V13","#f7d497",4.0) +
				fill("M6 11 H42 L45 18 43 40 38 44 H10 L5 40 3 18Z") +
				fill("M8 17 H40 L39 37 35 39 H13 L9 37Z","#694329") +
				fill("M4 14 H44 L40 23 24 30 8 23Z","url(#t)","#38221e",2.5) +
				fill("M18 22 H30 V33 H18Z","#fff0c1","#56351d",2.0) +
				fill("M21 25 H27 V29 H21Z","#60371b")
			)
	return ""
