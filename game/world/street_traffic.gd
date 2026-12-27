extends Node3D

const CAR := preload("res://game/models/cartoon_car.glb")
const OFFSETS := [2.0, 14.0, 8.0, 20.0]
const PERIOD := 24.0
const SPEED := 7.0
const END_X := 41.0
const TRAVEL_TIME := 2.0 * END_X / SPEED
const LANE_OFFSET := 1.35

var _elapsed := 0.0
var _cars: Array[Node3D] = []


func _ready() -> void:
	for index in OFFSETS.size():
		var car := CAR.instantiate() as Node3D
		car.position.z = LANE_OFFSET if index < 2 else -LANE_OFFSET
		car.rotation.y = 0.0 if index < 2 else PI
		for model: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
			model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(car)
		_cars.append(car)
	_update_cars()


func _process(delta: float) -> void:
	_elapsed = fposmod(_elapsed + delta, PERIOD)
	_update_cars()


func _update_cars() -> void:
	for index in _cars.size():
		var car := _cars[index]
		var phase := fposmod(_elapsed + OFFSETS[index], PERIOD)
		if phase < TRAVEL_TIME:
			var direction := 1.0 if index < 2 else -1.0
			car.position.x = direction * (-END_X + SPEED * phase)
			car.show()
		else:
			car.hide()
