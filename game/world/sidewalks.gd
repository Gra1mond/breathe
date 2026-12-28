extends Node3D
## Street furniture and pedestrian silhouettes viewed from the rooftop.

const SURFACE_SHADER := preload("res://game/world/sidewalk_surface.gdshader")
const WALKER_SHADER := preload("res://game/world/sidewalk_walker.gdshader")
const LAMP_GLOW := preload("res://game/world/street_glow.gdshader")

const STREET_ZS := [-41.5, -18.5, 14.5]
const PAVEMENT_SPANS := [Vector2(-32.8, 11.3), Vector2(16.7, 32.8)]
const ROAD_HALF_WIDTH := 2.7
const WALK_WIDTH := 1.65
const WALK_TOP := 0.145
const CROSSING_X := 14.0
const LAMP_LAYOUT := Vector3(30.0, 12.0, 1.65)

const STONE := Color("92877f")
const CURB := Color("bba99b")
const METAL := Color("343f47")
const COLLAR := Color("596873")
const GLASS := Color("ffce91")
const SOIL := Color("66594d")
const BARK := Color("715744")
const LEAVES := [Color("395f40"), Color("4d7945"), Color("659447")]


class Walker:
	var origin: Vector3
	var span: Vector2
	var speed: float
	var distance: float
	var size: float


class Batch:
	var mesh: Mesh
	var material: ShaderMaterial
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []


var _paint := ShaderMaterial.new()
var _glass := ShaderMaterial.new()
var _people_paint := ShaderMaterial.new()
var beam_mesh := CylinderMesh.new()
var _beam := ShaderMaterial.new()
var _glow := ShaderMaterial.new()
var _box := BoxMesh.new()
var _pipe := CylinderMesh.new()
var _shoe := CylinderMesh.new()
var _halo := PlaneMesh.new()
var _shade := PlaneMesh.new()
var _shadow := ShaderMaterial.new()
var _crown := SphereMesh.new()
var _batches: Dictionary[StringName, Batch] = {}
var _walkers: Array[Walker] = []
var _crowd: MultiMesh
var _poses := PackedFloat32Array()


func _init() -> void:
	_beam.render_priority = 1
	_beam.shader = preload("res://game/world/lamp_beam.gdshader")
	beam_mesh.top_radius = 0.21
	beam_mesh.bottom_radius = 1.65
	beam_mesh.height = 3.66
	beam_mesh.radial_segments = 20
	beam_mesh.rings = 0
	beam_mesh.material = _beam


func build(streets: Node3D, surface: float) -> void:
	name = "Sidewalks"
	streets.get_parent().add_child(self)
	transform = streets.transform.translated_local(Vector3.UP * surface)
	_paint.shader = SURFACE_SHADER
	_glass.shader = SURFACE_SHADER
	_glass.set_shader_parameter("lamp_glass", true)
	_people_paint.shader = WALKER_SHADER
	_people_paint.render_priority = 1
	_shadow.shader = preload("res://game/world/tree_contact.gdshader")
	_shade.size = Vector2.ONE
	_glow.shader = LAMP_GLOW
	_halo.size = Vector2(1.05, 0.86)
	set_lighting(0.0, 0.0)

	_pipe.radial_segments = 8
	_pipe.rings = 0
	_pipe.top_radius = 0.5
	_pipe.bottom_radius = 0.5
	_pipe.height = 1.0
	_shoe.radial_segments = 8
	_shoe.rings = 0
	_shoe.top_radius = 0.37
	_shoe.bottom_radius = 0.5
	_shoe.height = 1.0
	_crown.radial_segments = 8
	_crown.rings = 4

	var rng := RandomNumberGenerator.new()
	rng.seed = 87014
	for street_z: float in STREET_ZS:
		for side: float in [-1.0, 1.0]:
			for span: Vector2 in PAVEMENT_SPANS:
				_build_paving(span, street_z, side)
				_add_walkers(span, street_z, side, rng)
				_add_trees(span, street_z, side, rng)
			_build_lamps(street_z, side)
	_flush_batches()
	_build_crowd()
	_process(0.0)


func set_lighting(night: float, air_loss: float, fog_color := Color("cbd4df")) -> void:
	_paint.set_shader_parameter("fog_color", fog_color)
	_glass.set_shader_parameter("fog_color", fog_color)
	for material in [_paint, _glass, _people_paint]:
		material.set_shader_parameter("night", night)
		material.set_shader_parameter("air_loss", air_loss)
	_beam.set_shader_parameter("night", night)
	_glow.set_shader_parameter("tint", GLASS * lerpf(0.28, 0.78, night))


func _build_paving(span: Vector2, street_z: float, side: float) -> void:
	var center := (span.x + span.y) * 0.5
	var length_x := span.y - span.x
	var at := Vector3(center, WALK_TOP * 0.5, street_z + side * (ROAD_HALF_WIDTH + WALK_WIDTH * 0.5))
	_shape(&"Paving", _box, at, Vector3(length_x, WALK_TOP, WALK_WIDTH), STONE)
	at.z = street_z + side * (ROAD_HALF_WIDTH + 0.102)
	at.y = 0.091
	_shape(&"Curb", _box, at, Vector3(length_x, 0.18, 0.204), CURB)
	at.z = street_z + side * (ROAD_HALF_WIDTH + WALK_WIDTH - 0.085)
	at.y = 0.081
	_shape(&"RearEdging", _box, at, Vector3(length_x, 0.17, 0.17), STONE.lightened(0.12))

	var count := roundi(length_x / 1.98)
	var pitch := length_x / count
	for tile in count:
		var x := span.x + (tile + 0.5) * pitch
		var variation := posmod(tile * 11 + roundi(street_z), 7) * 0.012
		var main := STONE.lightened(0.17 + variation)
		var border := STONE.lightened(0.045 + variation)
		_shape(&"PavingFlags", _box, Vector3(x, WALK_TOP, street_z + side * 3.40),
			Vector3(pitch - 0.036, 0.014, 0.96), main)
		_shape(&"PavingFlags", _box, Vector3(x + 0.012, WALK_TOP, street_z + side * 4.03),
			Vector3(pitch - 0.066, 0.014, 0.27), border)

	var corner_x := span.y - 0.42 if span.x < CROSSING_X else span.x + 0.42
	_shape(&"CornerPaving", _shoe, Vector3(corner_x, WALK_TOP + 0.014, street_z + side * 3.39),
		Vector3(0.77, 0.020, 0.62), Color("bca283"))


func _add_trees(span: Vector2, street_z: float, side: float, rng: RandomNumberGenerator) -> void:
	var count := 4 if span.x < CROSSING_X else 1
	for tree in count:
		var x := lerpf(span.x + 3.8, span.y - 4.2, (tree + 0.5) / count)
		x += rng.randf_range(-0.74, 0.74)
		# Keep crowns clear of every fixture on this side of the road.
		var first_lamp := -LAMP_LAYOUT.x + (LAMP_LAYOUT.y * 0.5 if side < 0.0 else 0.0)
		var gap := fposmod(x - first_lamp + LAMP_LAYOUT.y * 0.5, LAMP_LAYOUT.y) - LAMP_LAYOUT.y * 0.5
		if absf(gap) < 2.6:
			x += 2.6 - gap
		var at := Vector3(x, WALK_TOP, street_z + side * 4.12)
		var height := rng.randf_range(0.82, 1.13)
		var size := rng.randf_range(1.04, 1.34)
		var lean := rng.randf_range(-0.17, 0.17)
		_shape(&"TreePits", _box, at + Vector3(0.0, 0.026, side * 0.03),
			Vector3(1.05, 0.052, 0.60), CURB.darkened(0.17))
		_shape(&"TreePits", _box, at + Vector3(0.0, 0.06, side * 0.03),
			Vector3(0.91, 0.02, 0.49), SOIL)
		_shape(&"TreeShadows", _shade, at + Vector3(0.16,0.082,-0.05),
			Vector3(3.1*size,1.0,2.4*size), Color.WHITE, Basis.IDENTITY, _shadow)
		var trunk_tip := at + Vector3(lean, height + 0.65, 0.10)
		_tube(&"TreeTrunks", at, trunk_tip, 0.21 * size, BARK)
		_tube(&"TreeTrunks", at + Vector3.UP * height * 0.72,
			trunk_tip + Vector3(-0.43, -0.07, 0.10), 0.085 * size, BARK)
		_leaf(trunk_tip + Vector3(-0.42, 0.27, 0.11), Vector3(1.21, 1.17, 1.02) * size, LEAVES[0], 0.28)
		_leaf(trunk_tip + Vector3(0.37, 0.22, -0.11), Vector3(1.16, 1.06, 0.94) * size, LEAVES[1], -0.49)
		_leaf(trunk_tip + Vector3(0.03, 0.76, 0.05), Vector3(1.42, 1.46, 1.25) * size, LEAVES[2], lean * 3.0)
		if lean > -0.02:
			_leaf(trunk_tip + Vector3(0.27, 0.52, 0.43), Vector3(0.87, 0.92, 0.81) * size, LEAVES[1], 0.21)


func _leaf(at: Vector3, size: Vector3, color: Color, yaw: float) -> void:
	_shape(&"TreeCrowns", _crown, at, size, color, Basis(Vector3.UP, yaw))


func _build_lamps(street_z: float, side: float) -> void:
	var reach := LAMP_LAYOUT.x - (LAMP_LAYOUT.y * 0.5 if side < 0.0 else 0.0)
	for index in roundi(2.0 * reach / LAMP_LAYOUT.y) + 1:
		var lamp_x := -reach + index * LAMP_LAYOUT.y
		var support_x := lamp_x
		if support_x > PAVEMENT_SPANS[0].y and support_x < CROSSING_X:
			support_x = PAVEMENT_SPANS[0].y - 0.31
		var post := Vector3(support_x, WALK_TOP, street_z + side * 2.99)
		var head := Vector3(lamp_x, 3.80, street_z + side * LAMP_LAYOUT.z)
		_shape(&"LampFeet", _shoe, post + Vector3.UP * 0.075, Vector3(0.47, 0.15, 0.47), COLLAR)
		_shape(&"LampFeet", _shoe, post + Vector3.UP * 0.245, Vector3(0.31, 0.23, 0.31), METAL)
		_shape(&"LampRings", _pipe, post + Vector3.UP * 0.39, Vector3(0.225, 0.075, 0.225), COLLAR)
		var begin := Vector3(post.x, 3.01, post.z)
		_tube(&"LampPoles", post + Vector3.UP * 0.41, begin, 0.145, METAL)
		_tube(&"LampAccent", post + Vector3.UP * 0.44 + Vector3(0.074, 0.0, 0.0),
			begin + Vector3(0.074, -0.05, 0.0), 0.024, COLLAR)
		var end := head + Vector3(0.0, 0.035, side * 0.24)
		var bend := begin + Vector3(0.0, 0.82, 0.0)
		var previous := begin
		for step in range(1, 7):
			var ratio := step / 6.0
			var at := begin.lerp(bend, ratio).lerp(bend.lerp(end, ratio), ratio)
			_tube(&"LampPoles", previous, at, 0.122, METAL)
			_shape(&"LampJoints", _crown, at, Vector3.ONE * 0.128, METAL)
			previous = at
		_shape(&"LampHoods", _shoe, head, Vector3(0.56, 0.18, 0.80), METAL)
		_shape(&"LampRims", _pipe, head - Vector3.UP * 0.081, Vector3(0.49, 0.055, 0.70), COLLAR)
		_shape(&"LampGlass", _shoe, head - Vector3.UP * 0.101, Vector3(0.42, 0.05, 0.61), GLASS,
			Basis(Vector3.FORWARD, PI), _glass)
		_shape(&"LampCaps", _shoe, head + Vector3.UP * 0.065, Vector3(0.33, 0.09, 0.54), COLLAR)
		_shape(&"LampGlass", _shoe, head + Vector3.UP * 0.107, Vector3(0.11, 0.027, 0.28), GLASS,
			Basis.IDENTITY, _glass)
		_shape(&"LampBeams", beam_mesh, head - Vector3.UP * 1.95, Vector3.ONE, Color.WHITE,
			Basis.IDENTITY, _beam)
		_shape(&"LampHalos", _halo, head + Vector3.UP * 0.136, Vector3.ONE, Color.WHITE,
			Basis.IDENTITY, _glow)


func _add_walkers(span: Vector2, street_z: float, side: float, rng: RandomNumberGenerator) -> void:
	var count := 3 if span.x < CROSSING_X else 1
	for index in count:
		var walker := Walker.new()
		walker.origin = Vector3(0, WALK_TOP + 0.02, street_z + side * (3.29 + index * 0.22))
		walker.span = Vector2(span.x + 0.85, span.y - 0.85)
		walker.speed = rng.randf_range(1.28, 2.12)
		walker.size = rng.randf_range(0.85, 1.0)
		var distance := (walker.span.y - walker.span.x) * (index + rng.randf_range(0.23, 0.77)) / count
		walker.distance = distance if index % 2 == 0 else 2.0 * (walker.span.y - walker.span.x) - distance
		_walkers.append(walker)


func _build_crowd() -> void:
	# One shared mesh, tilted partway toward the roof to keep its silhouette at steep angles.
	var head := SphereMesh.new()
	head.radius = 0.39
	head.height = 0.78
	head.radial_segments = 16
	head.rings = 9
	var cloak := CylinderMesh.new()
	cloak.top_radius = 0.245
	cloak.bottom_radius = 0.448
	cloak.height = 0.985
	cloak.radial_segments = 20
	cloak.rings = 1
	var parts := SurfaceTool.new()
	parts.begin(Mesh.PRIMITIVE_TRIANGLES)
	parts.append_from(cloak, 0, Transform3D(Basis.IDENTITY, Vector3.UP * 0.50))
	parts.append_from(head, 0, Transform3D(Basis.IDENTITY, Vector3.UP * 1.24))
	var crowd_node := MultiMeshInstance3D.new()
	crowd_node.name = "Pedestrians"
	crowd_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crowd_node.material_override = _people_paint
	_crowd = MultiMesh.new()
	_crowd.mesh = parts.commit()
	_crowd.transform_format = MultiMesh.TRANSFORM_3D
	_crowd.instance_count = _walkers.size()
	_poses.resize(12 * _walkers.size())
	for i in _walkers.size():
		for diagonal in [0,5,10]:
			_poses[i * 12 + diagonal] = _walkers[i].size
	# Cover the full motion, including the hover at either end of the pavement.
	_crowd.custom_aabb = AABB(Vector3(-34.0, -0.2, -48.0), Vector3(68.0, 3.0, 69.0))
	crowd_node.multimesh = _crowd
	add_child(crowd_node)


func _process(delta: float) -> void:
	if _crowd == null:
		return
	for index in _walkers.size():
		var walker := _walkers[index]
		var length_x := walker.span.y - walker.span.x
		walker.distance = fposmod(walker.distance + delta * walker.speed, 2.0 * length_x)
		var x := walker.span.x + pingpong(walker.distance, length_x)
		var lift := 0.19 + 0.11 * sin(walker.distance * 0.94 + index)
		var at := walker.origin + Vector3(x, lift, 0)
		_poses[index * 12 + 3] = at.x
		_poses[index * 12 + 7] = at.y
		_poses[index * 12 + 11] = at.z
	_crowd.buffer = _poses


func _tube(key: StringName, from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var direction := to - from
	var basis := Basis(Quaternion(Vector3.UP, direction.normalized()))
	_shape(key, _pipe, (from + to) * 0.5, Vector3(width, direction.length() + 0.015, width), color, basis)


func _shape(key: StringName, mesh: Mesh, position_in_walk: Vector3, size: Vector3, color: Color,
		basis := Basis.IDENTITY, material: ShaderMaterial = null) -> void:
	if not _batches.has(key):
		var batch := Batch.new()
		batch.mesh = mesh
		batch.material = material if material != null else _paint
		_batches[key] = batch
	var current := _batches[key]
	current.transforms.append(Transform3D(basis * Basis.from_scale(size), position_in_walk))
	current.colors.append(color)


func _flush_batches() -> void:
	for key in _batches:
		var batch := _batches[key]
		var renderer := MultiMeshInstance3D.new()
		renderer.name = key
		renderer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		renderer.material_override = batch.material
		var instances := MultiMesh.new()
		instances.mesh = batch.mesh
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.use_colors = true
		instances.instance_count = batch.transforms.size()
		for index in instances.instance_count:
			instances.set_instance_transform(index, batch.transforms[index])
			instances.set_instance_color(index, batch.colors[index])
		renderer.multimesh = instances
		add_child(renderer)
	_batches.clear()
