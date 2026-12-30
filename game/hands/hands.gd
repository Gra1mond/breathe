extends Node3D

const BAG := preload("res://game/hands/bag_art.gd")
const LOWER_TIME := 0.18
const RAISE_TIME := 0.22

var _fill := 0.0
var _display_fill := 0.0
var _lowered := 0.0
var _collecting := false

@onready var _art: Node2D = $Overlay/Artwork
@onready var _stage: SubViewport = $Overlay/Artwork/View/Stage
@onready var _bag: BAG = $Overlay/Artwork/Bag
@onready var _jar: BAG = $Overlay/Artwork/Jar
@onready var _empty: BAG = $Overlay/Artwork/Empty
@onready var _held: BAG = _bag
@onready var _requested: BAG = _bag


func set_fill(value: float, is_jar := false) -> void:
	_fill = value
	_requested = _empty if value < 0.0 else (_jar if is_jar else _bag)
	_held.drawing_air = _collecting and _held == _requested
	if _held != _requested and (_held.empty or _requested.empty):
		_lowered = 0.0
		_equip()
		_layout()


func _equip() -> void:
	_held.drawing_air = false
	_held.hide()
	_held = _requested
	_held.show()
	_stage.get_node("Inventor").pose(_held.is_jar, _held.empty)
	if not _held.empty:
		_display_fill = _fill
		_held.equip(_stage)
		_held.set_volume(_fill)
		_held.drawing_air = _collecting


var _light := Color.WHITE
var _air_tint := Color.WHITE


func set_light(tint: Color) -> void:
	_light = tint
	_art.modulate = _light * _air_tint


func set_collecting(active: bool) -> void:
	_collecting = active
	_held.drawing_air = active and _held == _requested


func set_air(percent: float) -> void:
	var loss := clampf((100.0 - percent) / 90.0, 0.0, 1.0)
	_air_tint = Color.WHITE.lerp(Color(0.82, 0.88, 0.97), loss)
	_art.modulate = _light * _air_tint


func _ready() -> void:
	$Overlay/Artwork/View.texture = _stage.get_texture()
	_bag.mount(_stage)
	_jar.mount(_stage)
	get_viewport().size_changed.connect(_layout)
	_equip()
	_layout()


func _process(delta: float) -> void:
	if _held != _requested:
		_lowered = move_toward(_lowered, 1.0, delta / LOWER_TIME)
		_layout()
		if _lowered == 1.0:
			_equip()
		return
	if _lowered > 0.0:
		_lowered = move_toward(_lowered, 0.0, delta / RAISE_TIME)
		_layout()
	if _held.empty or _display_fill == _fill:
		return
	var speed := 3.2 if _fill < _display_fill else 6.0
	_display_fill = move_toward(_display_fill, _fill, delta * speed)
	_held.set_volume(_display_fill)


func _layout() -> void:
	var frame := get_viewport().get_visible_rect().size
	_art.position = frame * Vector2(0.5, 0.658 + 0.46 * smoothstep(0.0, 1.0, _lowered))
	_art.scale = Vector2.ONE * (minf(frame.x, frame.y) / 720.0)
	var view := $Overlay/Artwork/View as Sprite2D
	_stage.size.x = ceili(frame.x / (_art.scale.x * view.scale.x))
