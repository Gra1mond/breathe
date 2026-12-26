extends Panel

const FULL_OUTLINE := [
	Vector2(11, 5), Vector2(21, 7), Vector2(20, 12), Vector2(26, 15),
	Vector2(29, 21), Vector2(28, 27), Vector2(24, 32), Vector2(15, 33),
	Vector2(7, 31), Vector2(3, 26), Vector2(3, 20), Vector2(6, 15),
	Vector2(11, 12),
]

@export var selected_frame: StyleBoxFlat

@onready var _idle_frame := get_theme_stylebox("panel")
@onready var _number: Label = $Number
@onready var _bag: Control = $Bag
@onready var _fill: ProgressBar = $Fill
@onready var _body: Polygon2D = $Bag/Body
@onready var _outline: Line2D = $Bag/Outline
@onready var _glint: Line2D = $Bag/Glint
@onready var _empty_outline := _outline.points

var _shown_volume := 0.0


func present(volume: float, selected: bool) -> void:
	var frame := selected_frame if selected else _idle_frame
	if get_theme_stylebox("panel") != frame:
		add_theme_stylebox_override("panel", frame)
		_number.add_theme_color_override("font_color", Color("b9ffe3") if selected else Color("e5e0d7"))
	_bag.visible = volume >= 0.0
	_fill.visible = selected and _bag.visible
	if _fill.visible:
		_fill.value = volume
	if _bag.visible and volume != _shown_volume:
		_shown_volume = volume
		var points := PackedVector2Array()
		points.resize(FULL_OUTLINE.size())
		for index in points.size():
			points[index] = _empty_outline[index].lerp(FULL_OUTLINE[index], volume)
		_outline.points = points
		_body.polygon = points
		_glint.position.x = -4.0 * volume
		_glint.scale.y = 1.0 + 0.12 * volume
