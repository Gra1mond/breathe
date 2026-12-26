extends Node2D

const INK := Color("29364c")
const SUIT := Color("bccad0")
const SUIT_LIGHT := Color("e0e6e6")
const SUIT_SHADE := Color("8ea4b0")
const CUFF := Color("55a8cd")
const CUFF_LIGHT := Color("9bdded")
const SKIN := Color("edaa85")
const SKIN_LIGHT := Color("ffd0a4")
const SKIN_SHADE := Color("cb846c")
const CREASE := Color("a86a5b")

var _thumb: Node2D


func _relax(relaxed: bool) -> void:
	_thumb.rotation = 0.34 if relaxed else 0.0


func _ready() -> void:
	# The right arm is drawn around the pinch at (0, 0); the left mirrors it.
	_patch(INK, [46, 51, 62, 35, 90, 43, 122, 61, 163, 96, 192, 115,
		259, 170, 372, 253, 460, 382, 353, 432, 259, 312, 189, 222,
		148, 176, 121, 137, 96, 113, 73, 98, 48, 76])
	_patch(SUIT, [48, 53, 62, 39, 89, 47, 120, 65, 160, 100, 189, 119,
		256, 174, 369, 257, 455, 380, 355, 427, 263, 309, 193, 219,
		152, 173, 123, 133, 98, 110, 74, 94, 51, 74])
	_patch(SUIT_SHADE, [54, 67, 74, 78, 97, 93, 128, 122, 155, 142, 171, 151,
		193, 175, 262, 237, 344, 305, 389, 394, 355, 427, 263, 309, 193, 219,
		152, 173, 123, 133, 98, 110, 74, 94, 51, 75])
	_patch(SUIT_LIGHT, [72, 48, 88, 50, 116, 67, 148, 95, 189, 122, 253, 176,
		301, 211, 345, 255, 297, 228, 244, 190, 183, 134, 140, 100,
		110, 79, 89, 67, 69, 63])
	_patch(Color("6c8292"), [80, 85, 101, 99, 124, 122, 137, 132, 121, 124, 97, 103])
	_patch(Color("9dafb7"), [97, 77, 112, 84, 131, 102, 155, 126, 144, 123, 122, 105, 107, 93])
	_patch(Color("c6d4d5"), [157, 131, 180, 148, 218, 181, 242, 205, 214, 186, 179, 158])
	_patch(INK, [72, 80, 77, 80, 79, 84, 76, 88, 71, 86, 70, 83])
	_patch(INK, [82, 88, 87, 89, 88, 93, 85, 96, 80, 95, 79, 91])
	_patch(SUIT_LIGHT, [72, 81, 75, 81, 75, 83, 72, 84])
	_patch(SUIT_LIGHT, [82, 89, 85, 90, 84, 92, 81, 92])

	_patch(INK, [38, 57, 51, 32, 61, 33, 69, 41, 62, 62, 51, 77, 42, 72])
	_patch(CUFF, [41, 57, 53, 35, 61, 37, 65, 42, 59, 61, 50, 73, 44, 68])
	_patch(CUFF_LIGHT, [44, 58, 56, 36, 59, 38, 53, 52, 47, 66])
	_patch(Color("337b9e"), [46, 67, 49, 59, 56, 49, 57, 44, 59, 47, 54, 59, 49, 69])

	_patch(INK, [-10, -9, -3, -17, 8, -18, 22, -11, 37, -4, 45, 7, 52, 27,
		58, 37, 51, 55, 44, 64, 29, 56, 18, 49, 8, 48, 0, 42, -5, 34,
		-9, 29, -9, 22, -14, 16, -12, 9, -3, 3, -9, 0])
	_patch(SKIN, [-7, -8, -2, -14, 8, -15, 22, -8, 35, -1, 42, 9, 49, 28,
		55, 38, 48, 54, 43, 60, 29, 53, 18, 46, 8, 45, 3, 41, -2, 33,
		-6, 28, -6, 21, -11, 15, -9, 11, 2, 3, -6, -2])
	_patch(SKIN_SHADE, [-7, 10, 5, 9, 17, 13, 22, 9, 26, 15, 23, 23, 13, 24,
		15, 31, 24, 38, 34, 44, 50, 49, 43, 60, 29, 53, 18, 46, 8, 45,
		3, 41, -2, 33, -6, 27, -6, 21, -11, 15])
	# The thumb opens slightly around its knuckle when there is nothing to grip.
	_thumb = Node2D.new()
	_thumb.position = Vector2(23.0, 8.0)
	add_child(_thumb)
	_patch(SKIN_SHADE, [-9, -9, -3, -16, 8, -16, 20, -10, 29, 1, 27, 10,
		16, 13, 9, 7, 1, 2, -6, -1], _thumb)
	_patch(SKIN_LIGHT, [-6, -8, -1, -13, 8, -12, 18, -7, 26, 1, 23, 9,
		16, 11, 11, 5, 3, 0, -4, -2], _thumb)
	_patch(Color("ffe2be"), [-4, -8, -1, -11, 4, -11, 8, -8, 5, -4, -1, -5], _thumb)
	_patch(SKIN_LIGHT, [-8, 13, 0, 10, 9, 12, 13, 17, 7, 20, 0, 19, -7, 17])
	_patch(SKIN, [-4, 23, 4, 22, 12, 25, 16, 30, 12, 33, 3, 31, -3, 28])
	_patch(SKIN, [3, 34, 10, 35, 18, 39, 20, 44, 13, 44, 7, 41])
	_patch(Color("e19a7b"), [16, 28, 21, 27, 30, 33, 35, 38, 29, 38, 21, 34])
	_patch(Color("ecc09b"), [-5, 14, -1, 12, 4, 13, 5, 16, 0, 17, -4, 16])
	_patch(Color("da9278"), [24, 44, 31, 45, 41, 51, 45, 53, 39, 54, 31, 50])
	_patch(CREASE, [20, 22, 27, 19, 32, 14, 30, 21, 25, 25])
	_patch(SKIN_LIGHT, [33, 5, 39, 10, 45, 25, 42, 26, 37, 18, 33, 13])


func _patch(color: Color, coordinates: Array, part: Node2D = null) -> void:
	var offset := part.position if part != null else Vector2.ZERO
	var corners := PackedVector2Array()
	for i in range(0, coordinates.size(), 2):
		corners.append(Vector2(coordinates[i], coordinates[i + 1]) - offset)
	var outline := PackedVector2Array()
	var count := corners.size()
	for i in count:
		var a := corners[i]
		var b := corners[(i + 1) % count]
		for step in 4:
			outline.append(a.cubic_interpolate(b, corners[posmod(i - 1, count)],
				corners[(i + 2) % count], step / 4.0))
	var patch := Polygon2D.new()
	patch.color = color
	patch.polygon = outline
	patch.antialiased = true
	(part if part != null else self).add_child(patch)
