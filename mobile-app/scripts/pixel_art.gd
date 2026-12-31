extends RefCounted
## The website's pixel art (sprites.js, treats.js): one character per pixel, "." is transparent.

const COLORS := {
	"K": "15100f", "D": "453c38", "M": "6b5855", "P": "e0948b", "B": "a87c4f", "W": "ffffff",
	"E": "5a2c17", "T": "f07f8c", "R": "d8432f", "r": "a52d1f", "Y": "f6c945", "O": "f08a2c",
	"G": "2f7d3b", "g": "4fa552", "S": "c3cad9", "s": "8893ab", "n": "6b4a2b", "C": "7de9ff",
}
# Space Invaders has its own shades.
const SPACE_COLORS := {"C": "7de9ff", "S": "aab4c8", "G": "63f58b", "V": "c084fc", "O": "ff8a5b", "Y": "ffd54a"}
const SPACE_ART := ["ship", "alien_violet", "alien_green", "alien_orange", "gold_bone"]
const CAR := [  # "c" is the body colour
	"........KKKKKKKKKK..............", ".......KcWWWKcWWWcK.............", "......KcWWWWKcWWWWcK............",
	".....KcWWWWWKcWWWWWcK...........", ".KKKKKKKKKKKKKKKKKKKKKKKKKKKKK..", "KccccccccccccccccccccccccccccYK.",
	"KRcccccccccKKcccccccccccccccccYK", "KccccccccccccccccccccccccccccccK", "KcccKKKKKcccccccccccccKKKKKccccK",
	".KKKKDDDKKKKKKKKKKKKKKKDDDKKKKK.", "....KDMDK.............KDMDK.....", ".....KKK...............KKK......",
]
const LUNA_BODY := [
	"...............KK.....KK..", "..............KPPK...KPPK.", "..............KPPK...KPPK.",
	"..............KPPDK.KDPPK.", "..............KDPDKKKDPDK.", "..............KDDDBDDDDDK.",
	".............KDDDBBDDDDDDK", ".KK..........KDDDWEDDDWEDK", "KDDK..KKKKKKKKDDDEEDDDEEDK",
	"KDDKKKDDDDDDDDDDDDDMKMDDDK", ".KDDDDDDDDDDDDKDDMMMMMMMDK", "..KDDDDDDDDDDDKDDMMTTTMMDK",
	"..KDDDDDDDDDDDDKKDDDDDDKK.", "..KDDDDDDDDDDDDWWKKKKKK...", "..KDDDDDDDDDDDWWWDK.......",
	"..KDDDDDDDDDDDWWDDK.......", "..KDDDDKKKKKKDDDDDK.......",
]
const ART := {
	"luna_stride": LUNA_BODY + [
		"..KDDKDDK....KDDKDDK......", "..KDK.KDDK...KDK.KDDK.....", "..KKK..KKK...KKK..KKK.....",
	],
	"luna_gather": LUNA_BODY + [
		"...KDDDK......KDDDK.......", "...KDDDK......KDDDK.......", "...KKKKK......KKKKK.......",
	],
	"cone": [
		"....KKKK....", "....KOOK....", "...KOOOOK...", "...KWWWWK...", "...KWWWWK...", "..KOOOOOOK..",
		"..KOOOOOOK..", "..KWWWWWWK..", ".KWWWWWWWWK.", ".KWWWWWWWWK.", ".KOOOOOOOOK.", "KKKKKKKKKKKK",
		"KOOOOOOOOOOK", "KKKKKKKKKKKK",
	],
	"fence": [
		"..KK....KK....KK..", ".KBBK..KBBK..KBBK.", ".KBnK..KBnK..KBnK.", ".KBnK..KBnK..KBnK.",
		"KKBnKKKKBnKKKKBnKK", "BBBnBBBBBnBBBBBnBB", "nnBnnnnnBnnnnnBnnn", "KKBnKKKKBnKKKKBnKK",
		".KBnK..KBnK..KBnK.", ".KBnK..KBnK..KBnK.", "KKBnKKKKBnKKKKBnKK", "BBBnBBBBBnBBBBBnBB",
		"nnBnnnnnBnnnnnBnnn", "KKBnKKKKBnKKKKBnKK", ".KBnK..KBnK..KBnK.", ".KKKK..KKKK..KKKK.",
	],
	# A pigeon flying at Luna, wings up and wings down.
	"bird": [
		"..........KK......", ".........KSSK.....", "....KKK..KSSSK....", "...KSSSK.KSSSK....",
		".OKSKSSSKSSSSKKKK.", ".OKSSSSSSSsssSSSK.", "...KSSSSSssssSSKK.", "....KWWSSSSSSKK...",
		".....KKWWWWKK.....", ".......KKKK.......",
	],
	"bird_flap": [
		"..................", "..................", "....KKK...........", "...KSSSK..........",
		".OKSKSSSKKKKKKKKK.", ".OKSSSSSSSSSSSSSK.", "...KSSSsssssSSSKK.", "....KWWKsssssKK...",
		".....KKWKsssK.....", ".......KKKKK......",
	],
	# Traps of Luna Catch.
	"pepper": [
		".......GG.", "......GG..", "....KKGKK.", "...KRRRRK.",
		"..KRWRRrK.", "..KRRRrrK.", ".KRRRrrK..", ".KRRrrK...",
		"KRrrKK....", "KrKK......", "KK........",
	],
	"lemon": [
		"....KKKK....", "..KKYYYYKK..", ".KYWWYYYYYK.", "KYYWYYYYYYOK",
		"KKYYYYYYYOKK", ".KYYYYYYOOK.", "..KKYOOOKK..", "....KKKK....",
	],
	# Cards of Luna Memory.
	"rocket": [
		".....KK.....", "....KRRK....", "...KRRRRK...", "...KWWWWK...",
		"..KWWCCWWK..", "..KWCCCCWK..", "..KWWCCWWK..", "..KWWWWWWK..",
		".KRKWWWWKRK.", "KRRKWWWWKRRK", "KRKKKKKKKKRK", "KK..KOOK..KK",
		".....KK.....",
	],
	"heart": [
		"..KKK...KKK..", ".KRRRK.KRRRK.", "KRWWRRKRRRRRK", "KRWRRRRRRRRRK",
		"KRRRRRRRRRRrK", ".KRRRRRRRRrK.", "..KRRRRRRrK..", "...KRRRRrK...",
		"....KRRrK....", ".....KrK.....", "......K......",
	],
	"paw": [
		"...KK...KK...", "..KEEK.KEEK..", "..KEEK.KEEK..", ".KK.KK.KK.KK.",
		"KEEK.....KEEK", "KEEK.KKK.KEEK", ".KK.KEEEK.KK.", "...KEEEEEK...",
		"..KEEEEEEEK..", "..KEEEEEEEK..", "...KEEKEEK...", "....KK.KK....",
	],
	"bone": [
		".KK........KK.", "KWWK......KWWK", "KWWWKKKKKKWWWK", ".KWWWWWWWWWWK.", "KWWWKKKKKKWWWK",
		"KWWK......KWWK", ".KK........KK.",
	],
	"luna_front": [
		"..KK........KK..", ".KPPK......KPPK.", ".KPPDK....KDPPK.", ".KDPDKKKKKKDPDK.", ".KDDDDDDDDDDDDK.",
		"KDDWEDDDDDDWEDDK", "KDDEEDDDDDDEEDDK", "KDDDDMMKKMMDDDDK", "KDDDMMMMMMMMDDDK", ".KDDMMKTTKMMDDK.",
		"..KDDDKTTKDDDK..", "..KDDDWWWWDDDK..", ".KDKDDWWWWDDKDK.", ".KDKDDDWWDDDKDK.", ".KKKKDDKKDDKKKK.",
		"....KKK..KKK....",
	],
	"car_red": CAR,
	"car_yellow": CAR,
	"bike": [
		"........KKK.......", ".......KPPPK......", ".......KPPPK......", "........KKK..KK...",
		"......KOOOK.KK....", ".....KOOOOOOK.....", "......KOOKKK......", "...KKKKDDKKRKKKK..",
		"..K.RRRRRRRRR..K..", ".KKKK.KR.KR..KKKK.", "K.K..K.RR...K..K.K", "K.KK.K......K.KK.K",
		"K....K......K....K", ".KKKK........KKKK.",
	],
	"ship": [
		"......CCCCCCCCC......", "....CC.........CC....", "...C..KK.....KK..C...", "...C.KPPK...KPPK.C...",
		"..C..KPBDKKKDDPK..C..", "..C..KDDDDDDDDDK..C..", "..C..KDWEDDDWEDK..C..", "..C..KDEEDDDEEDK..C..",
		"...C.KDDDKKKDDDK.C...", "....C.KDDWWWDDK.C....", "...SSSSSSSSSSSSSSS...", ".SSSCCSSCCSCCSSCCSSS.",
		"SSSSSSSSSSSSSSSSSSSSS", "...SSSSSSSSSSSSSSS...",
	],
	"alien_violet": ["....VVVV....", "..VVVVVVVV..", ".VVKKVVKKVV.", ".VVVVVVVVVV.", "..V.VVVV.V..", ".V..V..V..V."],
	"alien_green": ["..G......G..", "...GGGGGG...", ".GGKGGGGKGG.", "GGGGGGGGGGGG", "G.GGGGGGGG.G", "...GG..GG..."],
	"alien_orange": ["...OOOOOO...", ".OOOOOOOOOO.", "OOKKOOOOKKOO", "OOOOOOOOOOOO", "..OO.OO.OO..", ".OO......OO."],
	"gold_bone": [
		".YY........YY.", "YYYY......YYYY", "YYYYYYYYYYYYYY", ".YYYYYYYYYYYY.", "YYYYYYYYYYYYYY",
		"YYYY......YYYY", ".YY........YY.",
	],
	"biscuit": [
		"..KKKKKK..", ".KBBBBBBK.", "KBEBBBBEBK", "KBBBEEBBBK", "KBBEEEEBBK", "KBBEEEEBBK",
		".KBBBBBBK.", "..KKKKKK..",
	],
	"sausage": [
		"..........KKK.", ".........KPRrK", "........KPRRrK", "......KKPRRrK.", "..KKKKPPRRrK..",
		".KPPPPRRRrK...", ".KRRRRRrrK....", "..KrrrKKK.....", "...KKK........",
	],
	"ball": [
		"...KKKK...", ".KKYYYYKK.", ".KWYYYYYK.", "KYYWYYYYYK", "KYYYWYYYYK", "KYYYWYYYYK",
		"KYYWYYYYOK", ".KWYYYYOK.", ".KKYOOOKK.", "...KKKK...",
	],
}


static func texture(name: String) -> ImageTexture:
	var rows: Array = ART[name]
	var image := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key == ".":
				continue
			if key == "c":
				key = "Y" if name == "car_yellow" else "R"
			var shade: String = SPACE_COLORS[key] if name in SPACE_ART and SPACE_COLORS.has(key) else COLORS[key]
			image.set_pixel(x, y, Color(shade))
	return ImageTexture.create_from_image(image)
