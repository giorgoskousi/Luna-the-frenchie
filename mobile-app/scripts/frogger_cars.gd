extends RefCounted
## The cars of Luna Frogger: bright, with windows and wheels, and no black outline.

# "c" body, "d" its shade, "w" window, "W" glint, "K" tyre, "S" hub, "Y" headlight, "r" tail light.
# Drawn facing right.
const ART := [
	"..........cccccccccc............",
	".........cwwwwccwwwwc...........",
	"........cwWwwwccwWwwwc..........",
	".......cwwwwwwccwwwwwwc.........",
	"..ccccccccccccccccccccccccccc...",
	".cccccccccccccccccccccccccccccc.",
	"rccccccccccccddccccccccccccccccY",
	"rcccccccccccccccccccccccccccccYY",
	"cccccKKKccccccccccccccccKKKccccc",
	"ddddKKSKKddddddddddddddKKSKKdddd",
	"....KKSKK..............KKSKK....",
	".....KKK................KKK.....",
]
# Red, yellow, light blue, green, orange.
const COLORS := ["ef3b4a", "ffd23f", "4cc9f0", "4ccb5f", "ff8c1a"]


## One picture for each colour, facing right or, for the lanes going left, mirrored.
static func textures(mirrored: bool) -> Array[ImageTexture]:
	var result: Array[ImageTexture] = []
	for body: String in COLORS:
		var shades := {
			"c": Color(body), "d": Color(body).darkened(0.25), "w": Color("cdefff"), "W": Color("ffffff"),
			"K": Color("33364a"), "S": Color("d5dae6"), "Y": Color("fff6b0"), "r": Color("a4161a"),
		}
		var image := Image.create_empty(ART[0].length(), ART.size(), false, Image.FORMAT_RGBA8)
		for y in ART.size():
			for x in ART[y].length():
				if ART[y][x] != ".":
					image.set_pixel(x, y, shades[ART[y][x]])
		if mirrored:
			image.flip_x()
		result.append(ImageTexture.create_from_image(image))
	return result
