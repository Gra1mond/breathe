extends Node3D

const BAG := preload("res://game/hands/bag_art.gd")
const ARM := preload("res://game/hands/arm_art.gd")

var _fill := 0.0
var _display_fill := 0.0
var _wind_time := 0.0

@onready var _art: Node2D = $Overlay/Artwork
@onready var _bag: BAG = $Overlay/Artwork/Bag
@onready var _left: ARM = $Overlay/Artwork/LeftArm
@onready var _right: ARM = $Overlay/Artwork/RightArm


## Selected slot: -1 means no bag; 0..1 is the actual contained volume.
func set_fill(value: float) -> void:
	if value == _fill:
		return
	var switched_presence := (_fill < 0.0) != (value < 0.0)
	_fill = value
	if not is_node_ready() or switched_presence:
		_display_fill = maxf(value, 0.0)
		if is_node_ready():
			_update_pose()


var _light := Color.WHITE
var _air_tint := Color.WHITE


func set_light(tint: Color) -> void:
	_light = tint
	_art.modulate = _light * _air_tint


func set_collecting(active: bool) -> void:
	_bag.drawing_air = active


func set_air(percent: float) -> void:
	var loss := clampf((100.0 - percent) / 90.0, 0.0, 1.0)
	_air_tint = Color.WHITE.lerp(Color(0.82, 0.88, 0.97), loss)
	_art.modulate = _light * _air_tint


func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	_layout()
	_update_pose()


func _process(delta: float) -> void:
	_wind_time += delta
	var next_fill := move_toward(_display_fill, _fill, delta * 6.0)
	var width := _grip_width(next_fill)
	if next_fill != _display_fill:
		_display_fill = next_fill
		_position_grips(Vector2(width, 0.0))
	_update_bag(width)


func _layout() -> void:
	var frame := get_viewport().get_visible_rect().size
	_art.position = frame * Vector2(0.5, 0.658)
	_art.scale = Vector2.ONE * (minf(frame.x, frame.y) / 720.0)


func _update_pose() -> void:
	var relaxed := _fill < 0.0
	var size_factor := 0.85 if relaxed else 1.0
	var width := _grip_width(_display_fill)
	_position_grips(Vector2(164.0, 18.0) if relaxed else Vector2(width, 0.0))
	_left.transform = Transform2D(PI + (0.16 if relaxed else 0.0),
		Vector2(size_factor, -size_factor), 0.0, _left.position)
	_right.transform = Transform2D(-0.16 if relaxed else 0.0,
		Vector2.ONE * size_factor, 0.0, _right.position)
	_left._relax(relaxed)
	_right._relax(relaxed)
	_bag.visible = not relaxed
	set_process(not relaxed)
	if not relaxed:
		_update_bag(width)


func _position_grips(grip: Vector2) -> void:
	_left.position = Vector2(-grip.x, grip.y)
	_right.position = grip


func _grip_width(fill: float) -> float:
	return lerpf(87.0, 110.0, fill)


func _update_bag(width: float) -> void:
	var gust := 0.5 + 0.5 * sin(_wind_time * 1.3)
	var ripple := sin(_wind_time * 5.4) + 0.38 * sin(_wind_time * 9.1)
	_bag._deform(_display_fill, width, ripple * gust * lerpf(6.5, 2.3, _display_fill))
