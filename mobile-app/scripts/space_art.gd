extends RefCounted
## Pixel art of the runner in Space mode: one character per pixel, "." is transparent.

const COLORS := {
	"K": "15100f", "R": "8a6f62", "r": "5c463f", "l": "b49a88",  # outline and rock
	"F": "ff7a2f", "f": "e8452f", "Y": "ffd54a", "o": "f59e0b",  # fire and gold
	"P": "a855f7", "p": "6b21a8", "L": "e9d5ff",  # crystal
	"C": "7de9ff", "S": "d5dbe8", "s": "8893ab", "G": "63f58b",  # glass, metal, lights
	"m": "aab1c0", "c": "5b6275",  # moon rock and its craters
	"W": "ffffff", "O": "fb923c", "d": "c2410c", "B": "d8432f", "b": "a52d1f",
}
const ART := {
	# Obstacles. The moon rock is grey with small craters.
	"moon_rock": [
		".....KKKK.....", "...KKSSSmKK...", "..KSSmmmmmmK..", ".KSSccmmmmmmK.",
		".KScssSmmmmmK.", "KSmmSSmmmccmmK", "KSmmmmmmcssSmK", "KSmmmmmmmSSmsK",
		"KmmccmmmmmmssK", "KmcssSmmmmmssK", ".KmSSmmmmsssK.", "..KKKKKKKKKK..",
	],
	"crystal": [
		"........KK........", ".......KLPK.......", ".......KLPK.......", "......KLPPpK......",
		"..KK..KLPPpK......", ".KLPK.KLPPpK..KK..", ".KLPK.KLPPpK.KLPK.", ".KLPpKKLPPpK.KLPK.",
		".KLPpKKLPPpKKLPpK.", "..KLPpKLPPpKKLPpK.", "..KLPpKLPPpKLPpK..", "..KLPpKLPPpKLPpK..",
		"...KLPpKPPpKLPpK..", "...KLPpKPPpKPpK...", "....KPpKPPpKPpK...", "...KKPPpPPppPpKK..",
		"..KPPPPppppppppK..", ".KKKKKKKKKKKKKKKK.",
	],
	"ufo": [
		"......KKKKKK......", ".....KCWCCCCK.....", "....KCWCCCCCCK....", "....KCCCCCCCCK....",
		"..KKKKKKKKKKKKKK..", ".KSSSSSSSSSSSSSSK.", "KSYSSGSSYSSGSSYSSK", ".KssssssssssssssK.",
		"..KKKssssssssKKK..", ".....KKKKKKKK.....",
	],
	"ufo_blink": [
		"......KKKKKK......", ".....KCWCCCCK.....", "....KCWCCCCCCK....", "....KCCCCCCCCK....",
		"..KKKKKKKKKKKKKK..", ".KSSSSSSSSSSSSSSK.", "KSGSSYSSGSSYSSGSSK", ".KssssssssssssssK.",
		"..KKKssssssssKKK..", ".....KKKKKKKK.....",
	],
	# Traps of Luna Catch: small flaming meteors.
	"mini_meteor": [
		"....Y.Y...", "...YFfF...", "...FFFfY..", "..KKFfK...",
		".KllRRKK..", "KlRrrRRRK.", "KRRRRlrRK.", "KRrRRRrrK.",
		".KRRrrrK..", "..KKKKK...",
	],
	"mini_meteor_flare": [
		"..Y...Y...", "....fFY...", "..Y.FfFF..", "..KKfFK...",
		".KllRRKK..", "KlRrrRRRK.", "KRRRRlrRK.", "KRrRRRrrK.",
		".KRRrrrK..", "..KKKKK...",
	],
	# Treats, none wider than 14.
	"silver_bone": [
		".KK........KK.", "KWSK......KWSK", "KWSSKKKKKKSSsK", ".KWWSSSSSSSsK.", "KSSsKKKKKKSssK",
		"KSsK......KssK", ".KK........KK.",
	],
	"star": [
		".....K.....", "....KYK....", "....KYK....", "KKKKYWYKKKK", "KYYYWYYYYoK", ".KYYYYYYoK.",
		"..KYYYYoK..", "..KYYoYoK..", ".KYooKooYK.", ".KoK...KoK.", ".KK.....KK.",
	],
	"planet": [
		"....KKKKK.....", "...KOWOOOK....", "..KOWOOOOOK.YY", "..KOOOOOOOYYY.", "..KdddOYYYdK..",
		"..KOOYYYOOOK..", ".YYYYOOOOOdK..", "YY..KdddddK...", ".....KKKKK....",
	],
	"capsule": [
		"...KKKKKKKK...", "..KCWWCCCCCK..", ".KSCCCCBBBCKSK", "KSKCCBBBBbCKSK", "KSKCBBBBbCCKSK",
		"KSKCBbbbCCCKSK", ".KSCCCCCCCCKSK", "..KCCCCCCCCK..", "...KKKKKKKK...",
	],
}


static func texture(name: String) -> ImageTexture:
	var rows: Array = ART[name]
	var image := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if key != ".":
				image.set_pixel(x, y, Color(COLORS[key]))
	return ImageTexture.create_from_image(image)
