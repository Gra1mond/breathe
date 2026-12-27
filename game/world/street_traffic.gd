extends Node3D

const CAR := preload("res://game/models/cartoon_car.glb")
const GLOW := preload("res://game/world/street_glow.gdshader")
const SPEED := 7.0
const END_X := 48.0
const SPAN := 2.0 * END_X
const LANE_OFFSET := 1.35
const FORWARD_COUNT := 8
const REVERSE_COUNT := 7
const REVERSE_PHASE := 3.2
const HEADLIGHT_X := 1.08
const HEADLIGHT_Y := 0.92
const HEADLIGHT_Z := 0.52
const TRANSFORM_STRIDE := 12

static var _car_mesh: Mesh
static var _headlight_mesh: ArrayMesh

var phase_offset: float = 0.0
var road_lighting: ShaderMaterial

var _distance := 0.0
var _multimesh: MultiMesh
var _headlights: MultiMesh
var _transforms := PackedFloat32Array()


func _ready() -> void:
	if _car_mesh == null:
		_load_car_meshes()
	_multimesh = _add_batch("Cars", _car_mesh,
		AABB(Vector3(-49.2, -0.01, -2.3), Vector3(98.4, 2.4, 4.6)))
	_headlights = _add_batch("Headlights", _headlight_mesh,
		AABB(Vector3(-49.6, 0.90, -2.3), Vector3(99.2, 0.05, 4.6)))
	_transforms.resize(_multimesh.instance_count * TRANSFORM_STRIDE)
	# Three rows of four floats: basis on the diagonal and translation in the last column.
	for index in _multimesh.instance_count:
		var slot := index * TRANSFORM_STRIDE
		var direction := 1.0 if index < FORWARD_COUNT else -1.0
		_transforms[slot] = direction
		_transforms[slot + 5] = 1.0
		_transforms[slot + 10] = direction
		_transforms[slot + 11] = direction * LANE_OFFSET
	road_lighting.set_shader_parameter(&"lanes", Vector4(LANE_OFFSET, SPAN / FORWARD_COUNT, SPAN / REVERSE_COUNT, REVERSE_PHASE))
	road_lighting.set_shader_parameter(&"headlight_origin", Vector3(HEADLIGHT_X, HEADLIGHT_Z, END_X))
	_update_cars()


func _add_batch(title: String, mesh: Mesh, bounds: AABB) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = FORWARD_COUNT + REVERSE_COUNT
	batch.custom_aabb = bounds
	var model := MultiMeshInstance3D.new()
	model.name = title
	model.multimesh = batch
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	return batch


func _process(delta: float) -> void:
	_distance = fposmod(_distance + SPEED * delta, SPAN)
	_update_cars()


func _update_cars() -> void:
	var phase := _distance + phase_offset
	for index in FORWARD_COUNT:
		_transforms[index * TRANSFORM_STRIDE + 3] = fposmod(phase + SPAN * index / FORWARD_COUNT, SPAN) - END_X
	for index in REVERSE_COUNT:
		_transforms[(FORWARD_COUNT + index) * TRANSFORM_STRIDE + 3] = END_X - fposmod(phase + REVERSE_PHASE + SPAN * index / REVERSE_COUNT, SPAN)
	_multimesh.buffer = _transforms
	_headlights.buffer = _transforms
	road_lighting.set_shader_parameter(&"travel", phase)


static func _load_car_meshes() -> void:
	var car := CAR.instantiate()
	var model := car as MeshInstance3D
	if model == null:
		model = car.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_car_mesh = model.mesh
	car.free()
	# Keep the transparent lenses in their own draw, using the exact same transform buffer.
	var lens := PlaneMesh.new()
	lens.size = Vector2(0.85, 0.85)
	var glow := ShaderMaterial.new()
	glow.shader = GLOW
	var lenses := SurfaceTool.new()
	lenses.begin(Mesh.PRIMITIVE_TRIANGLES)
	lenses.set_material(glow)
	for side in [-1.0, 1.0]:
		lenses.append_from(lens, 0, Transform3D(Basis.IDENTITY, Vector3(HEADLIGHT_X, HEADLIGHT_Y, side * HEADLIGHT_Z)))
	_headlight_mesh = lenses.commit()
