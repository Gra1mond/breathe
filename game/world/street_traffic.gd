extends Node3D

const CAR := preload("res://game/models/city_coupe.glb")
const GLOW := preload("res://game/world/street_glow.gdshader")
const END_X := 48.0
const SPAN := 2.0 * END_X
const LANE_OFFSET := 1.35
const FORWARD_COUNT := 8
const REVERSE_COUNT := 7
const FLEET_SIZE := FORWARD_COUNT + REVERSE_COUNT
const REVERSE_PHASE := 3.2
const HEADLIGHT_X := 1.015
const HEADLIGHT_Y := 0.78
const HEADLIGHT_Z := 0.61
const TRANSFORM_STRIDE := 12

const JUNCTION := 14.0
const STOP_OFFSET := 5.0
const GAP := 3.25
const ACCELERATION := 2.4
const BRAKING := 4.1
const APPROACH_BRAKING := 3.2
const RADIUS := 2.45
const ARC := PI * RADIUS * 0.5
const CORNER := RADIUS + LANE_OFFSET
const TURN_SPEED := 4.4
const LANE_CHANGE := 5.5
const CYCLE := 14.0
const SIGNAL_HUES := [Color("31ffc1"), Color("ffbf43"), Color("ff4035")]

enum Segment { STREET, ENTERING, AVENUE, EXITING }
enum LightPhase { GREEN, AMBER, RED }

class Vehicle:
	var model: int
	var road: int
	var direction: float
	var distance: float
	var speed: float
	var cruise: float
	var segment := Segment.STREET
	var destination: int
	var wants_turn: bool
	var clears_amber := false
	var merge_reserved := false
	var pass_start := 0.0
	var pass_length := 0.0

static var _car_mesh: Mesh
static var _headlight_mesh: ArrayMesh

var phase_offset: float = 0.0
var road_lighting: ShaderMaterial

var _clock := 0.0
var _vehicles: Array[Vehicle] = []
var _streets: Array[Node3D] = []
var _street_z := PackedFloat32Array()
var _avenue_lighting: ShaderMaterial
var _multimesh: MultiMesh
var _headlights: MultiMesh
var _transforms := PackedFloat32Array()
var _signal_index := -1
var _signal_lenses: Array[StandardMaterial3D] = []
var _signal_halo := ShaderMaterial.new()


func _ready() -> void:
	if _car_mesh == null:
		_load_car_meshes()
	var bounds := AABB(Vector3(-50, -0.02, -62), Vector3(100, 2.5, 124))
	_multimesh = _add_batch("Cars", _car_mesh, bounds)
	_headlights = _add_batch("Headlights", _headlight_mesh, bounds)
	_transforms.resize(FLEET_SIZE * TRANSFORM_STRIDE)
	_build_signals()
	road_lighting.set_shader_parameter("junction", JUNCTION)


func _add_batch(title: String, mesh: Mesh, bounds: AABB) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = FLEET_SIZE
	batch.custom_aabb = bounds
	var instances := MultiMeshInstance3D.new()
	instances.name = title
	instances.multimesh = batch
	instances.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instances)
	return batch


func _initialize_traffic() -> void:
	var streets := get_parent().get_parent()
	for street: Node3D in streets.get_children():
		var fleet := street.get_node("Traffic") as Node3D
		_street_z.append(street.position.z)
		_streets.append(fleet)
		for index in FLEET_SIZE:
			var car := Vehicle.new()
			car.model = _vehicles.size()
			car.road = _streets.size() - 1
			car.direction = 1.0 if index < FORWARD_COUNT else -1.0
			var phase := SPAN * index / FORWARD_COUNT
			if car.direction < 0:
				phase = REVERSE_PHASE + SPAN * (index - FORWARD_COUNT) / REVERSE_COUNT
			car.distance = fposmod(phase + fleet.phase_offset, SPAN) - END_X
			car.cruise = 5.45 + float((car.model * 7) % 17) * 0.16
			car.speed = minf(car.cruise, 6.0)
			# A gap behind the westbound platoon makes room for one early overtake.
			if car.road == 0:
				if index < FORWARD_COUNT:
					car.distance = [-28.0, -22.5, 1.0, 9.0, 17.0, 25.0, 33.0, 41.0][index]
				else:
					car.distance = -24.0 - (index - FORWARD_COUNT) * 3.65
				if index == 0:
					car.cruise = 8.0
					car.speed = 7.5
				elif index == 1:
					car.cruise = 3.0
					car.speed = 3.0
			car.wants_turn = car.model % 5 == 0
			_vehicles.append(car)
	var surface := streets.get_parent().find_child("Avenue", false, false)
	if surface:
		var meshes := surface.find_children("*", "MeshInstance3D", true, false)
		for model: MeshInstance3D in meshes:
			if model.mesh is PlaneMesh and model.mesh.material is ShaderMaterial and model.mesh.material.shader == road_lighting.shader:
				_avenue_lighting = model.mesh.material
				break


func _process(delta: float) -> void:
	# A single step shares all lane occupancy across the three junctions.
	if get_parent().get_index() != 0:
		set_process(false)
		return
	if _vehicles.is_empty():
		_initialize_traffic()
	var remaining := delta
	while remaining > 0.00001:
		var step := minf(remaining, 1.0 / 60.0)
		_clock = fposmod(_clock + step, CYCLE)
		for car in _vehicles:
			_advance(car, step)
		remaining -= step
	_publish()


func _phase(road: int) -> LightPhase:
	var time := fposmod(_clock + road * 1.1, CYCLE)
	if time >= 9.0 and time < 13.0:
		return LightPhase.RED
	if time >= 7.6 and time < 9.0:
		return LightPhase.AMBER
	return LightPhase.GREEN


func _advance(car: Vehicle, delta: float) -> void:
	match car.segment:
		Segment.STREET:
			_advance_street(car, delta)
		Segment.ENTERING:
			car.distance += _travel(car, TURN_SPEED, INF, delta)
			if car.distance >= ARC:
				car.segment = Segment.AVENUE
				car.distance = (_street_z[car.road] + car.direction * CORNER) * car.direction + car.distance - ARC
		Segment.AVENUE:
			_advance_avenue(car, delta)
		Segment.EXITING:
			car.distance += _travel(car, TURN_SPEED, INF, delta)
			if car.distance >= ARC:
				car.segment = Segment.STREET
				car.road = car.destination
				car.direction = -car.direction
				car.distance = JUNCTION * car.direction + CORNER + car.distance - ARC
				car.wants_turn = false
				car.merge_reserved = false


func _advance_street(car: Vehicle, delta: float) -> void:
	var line := JUNCTION * car.direction - STOP_OFFSET
	var entry := JUNCTION * car.direction - CORNER
	var target_road := car.road + int(car.direction)
	var can_turn := car.wants_turn and target_road >= 0 and target_road < _street_z.size()
	var room := INF
	var target_speed := car.cruise
	var phase := _phase(car.road)
	if phase == LightPhase.GREEN or car.distance > line:
		car.clears_amber = false
	elif not car.clears_amber:
		var line_gap := line - car.distance
		if phase == LightPhase.AMBER and car.speed * car.speed > 2.0 * BRAKING * line_gap:
			car.clears_amber = true
		else:
			room = line_gap
			target_speed = _limit_speed(target_speed, room)
	if can_turn and car.distance <= entry:
		target_speed = minf(target_speed, sqrt(TURN_SPEED * TURN_SPEED + 2.0 * BRAKING * (entry - car.distance)))

	var lead: Vehicle
	var lead_gap := INF
	for other in _vehicles:
		if other == car:
			continue
		var other_distance := _street_obstacle(car, other)
		if other_distance == INF:
			continue
		var gap := fposmod(other_distance - car.distance, SPAN)
		if gap < lead_gap:
			lead_gap = gap
			lead = other
	if car.pass_length == 0.0 and lead != null:
		_try_pass(car, lead, lead_gap)
	if lead != null and (car.pass_length == 0.0 or absf(_pass_offset(car)) < 2.1):
		var following_room := maxf(0.0, lead_gap - GAP)
		room = minf(room, following_room)
		var headway := following_room - car.speed * 0.74
		target_speed = minf(target_speed, maxf(0.0, lead.speed + headway * 1.1))

	car.distance += _travel(car, target_speed, room, delta)
	if can_turn and car.distance >= entry and car.distance - entry < car.speed * delta + 0.001 and _entrance_clear(car):
		car.segment = Segment.ENTERING
		car.destination = target_road
		car.distance -= entry
		car.pass_length = 0.0
	elif car.distance >= END_X:
		car.distance -= SPAN
		car.pass_length = 0.0
		car.wants_turn = car.model % 5 == 0
	elif car.pass_length > 0.0 and car.distance >= car.pass_start + car.pass_length:
		car.pass_length = 0.0


func _street_obstacle(car: Vehicle, other: Vehicle) -> float:
	if other.segment == Segment.STREET and car.road == other.road and car.direction == other.direction:
		if absf(_pass_offset(other)) < 2.1:
			return other.distance
	if other.segment == Segment.ENTERING and car.road == other.road and car.direction == other.direction:
		return JUNCTION * car.direction - CORNER + RADIUS * sin(other.distance / RADIUS)
	if other.merge_reserved and car.road == other.destination and car.direction == -other.direction:
		# Yield to a car that has committed to the merge.
		return JUNCTION * car.direction + LANE_OFFSET
	return INF


func _entrance_clear(car: Vehicle) -> bool:
	for other in _vehicles:
		if other == car or other.direction != car.direction or other.segment == Segment.STREET:
			continue
		# Adjacent routes in the same avenue lane cannot occupy their common junction.
		if other.road == car.road or other.destination == car.road:
			return false
	return true


func _advance_avenue(car: Vehicle, delta: float) -> void:
	var exit := _street_z[car.destination] * car.direction - CORNER
	var room := exit - car.distance
	if not car.merge_reserved and room < 4.0:
		car.merge_reserved = _exit_clear(car)
	var target_speed := TURN_SPEED if car.merge_reserved else _limit_speed(TURN_SPEED, room)
	var travel := _travel(car, target_speed, INF if car.merge_reserved else room, delta)
	car.distance += travel
	if car.merge_reserved and car.distance >= exit:
		car.distance -= exit
		car.segment = Segment.EXITING


func _exit_clear(car: Vehicle) -> bool:
	var destination_direction := -car.direction
	var merge := JUNCTION * destination_direction + CORNER
	for other in _vehicles:
		if other.segment == Segment.STREET and other.road == car.destination:
			if other.direction == destination_direction:
				var gap := other.distance - merge
				if gap > -(7.0 + other.speed) and gap < GAP + 0.6:
					return false
			elif other.pass_length > 0 and absf(other.distance - JUNCTION * other.direction) < 14.0:
				return false
		if other.segment == Segment.EXITING and other.destination == car.destination and other.direction == car.direction:
			return false
	return true


func _try_pass(car: Vehicle, lead: Vehicle, gap: float) -> void:
	if lead.segment != Segment.STREET or gap > 8.0 or gap < 4.0 or lead.speed > car.cruise - 1.35:
		return
	var passing_speed := minf(car.cruise, maxf(4.0, car.speed))
	if passing_speed <= lead.cruise + 1.1:
		return
	var gain := gap + GAP + 0.7
	var pass_distance := maxf(2.0 * LANE_CHANGE, gain * passing_speed / (passing_speed - lead.cruise) + LANE_CHANGE)
	var end := car.distance + pass_distance
	var junction := JUNCTION * car.direction
	if end > END_X - 1.5 or (car.distance < junction + 8.0 and end > junction - 9.0):
		return
	for other in _vehicles:
		if other == car or other == lead or other.road != car.road or other.segment != Segment.STREET:
			continue
		var other_distance := other.distance * other.direction * car.direction
		var front := fposmod(other_distance - car.distance, SPAN)
		var behind := fposmod(car.distance - other_distance, SPAN)
		if other.direction != car.direction:
			var approach := maxf(other.speed, other.cruise) * pass_distance / passing_speed
			if front < pass_distance + approach + GAP or behind < GAP:
				return
		elif front < pass_distance + GAP or (other.pass_length > 0.0 and behind < pass_distance):
			return
	car.pass_start = car.distance
	car.pass_length = pass_distance


func _pass_offset(car: Vehicle, lookahead := 0.0) -> float:
	if car.pass_length == 0.0:
		return 0.0
	var distance := car.distance + lookahead - car.pass_start
	return -2.0 * LANE_OFFSET * smoothstep(0.0, LANE_CHANGE, distance) * smoothstep(0.0, LANE_CHANGE, car.pass_length - distance)


func _limit_speed(speed: float, room: float) -> float:
	return minf(speed, sqrt(2.0 * APPROACH_BRAKING * maxf(0.0, room)))


func _travel(car: Vehicle, target: float, room: float, delta: float) -> float:
	var old_speed := car.speed
	car.speed = move_toward(car.speed, target, delta * (ACCELERATION if target > car.speed else BRAKING))
	return minf(room, (old_speed + car.speed) * 0.5 * delta)


func _pose(car: Vehicle) -> Vector4:
	var direction := car.direction
	var source_z := _street_z[car.road]
	match car.segment:
		Segment.STREET:
			var z := _pass_offset(car)
			var tangent := 0.0
			if car.pass_length > 0.0:
				tangent = (_pass_offset(car, 0.02) - z) / 0.02
			var forward := Vector2(1.0, tangent).normalized() * direction
			return Vector4(car.distance * direction, source_z + direction * (LANE_OFFSET + z), forward.x, forward.y)
		Segment.ENTERING:
			var turn := car.distance / RADIUS
			return Vector4(JUNCTION + direction * (-CORNER + RADIUS * sin(turn)),
				source_z + direction * (CORNER - RADIUS * cos(turn)), direction * cos(turn), direction * sin(turn))
		Segment.AVENUE:
			return Vector4(JUNCTION - direction * LANE_OFFSET, car.distance * direction, 0, direction)
		_:
			var turn := car.distance / RADIUS
			return Vector4(JUNCTION - direction * (CORNER - RADIUS * cos(turn)),
				_street_z[car.destination] + direction * (-CORNER + RADIUS * sin(turn)),
				-direction * sin(turn), direction * cos(turn))


func _publish() -> void:
	var road_cars: Array[PackedVector4Array] = []
	for road in _streets.size():
		road_cars.append(PackedVector4Array())
	var avenue_cars := PackedVector4Array()
	for car in _vehicles:
		var pose := _pose(car)
		var owner := car.model / FLEET_SIZE
		_streets[owner]._write_pose(car.model % FLEET_SIZE, pose, _street_z[owner])
		for road in _streets.size():
			if absf(pose.y - _street_z[road]) < 8.0:
				road_cars[road].append(Vector4(pose.x, pose.y - _street_z[road], pose.z, pose.w))
		if absf(pose.x - JUNCTION) < 8.0:
			avenue_cars.append(pose)
	for road in _streets.size():
		var fleet := _streets[road]
		fleet._multimesh.buffer = fleet._transforms
		fleet._headlights.buffer = fleet._transforms
		fleet._set_signal(_phase(road))
		_set_light_poses(fleet.road_lighting, road_cars[road])
	if _avenue_lighting:
		_set_light_poses(_avenue_lighting, avenue_cars)


func _set_light_poses(material: ShaderMaterial, poses: PackedVector4Array) -> void:
	const LIGHT_SLOTS := 30
	material.set_shader_parameter("car_count", mini(poses.size(), LIGHT_SLOTS))
	poses.resize(LIGHT_SLOTS)
	material.set_shader_parameter("cars", poses)


func _write_pose(index: int, pose: Vector4, street_z: float) -> void:
	var slot := index * TRANSFORM_STRIDE
	_transforms[slot] = pose.z
	_transforms[slot + 2] = -pose.w
	_transforms[slot + 3] = pose.x
	_transforms[slot + 5] = 1.0
	_transforms[slot + 8] = pose.w
	_transforms[slot + 10] = pose.z
	_transforms[slot + 11] = pose.y - street_z


func _build_signals() -> void:
	var metal := _paint(Color("454e54"), 0.62)
	var shell := _paint(Color("bc842e"), 0.41)
	var trim := _paint(Color("252c32"), 0.8)
	for hue: Color in SIGNAL_HUES:
		var lens := _paint(hue.darkened(0.68), 0.25)
		lens.emission_enabled = true
		lens.emission = hue
		lens.emission_energy_multiplier = 0.0
		_signal_lenses.append(lens)
	_signal_halo.shader = GLOW
	for side: float in [-1.0, 1.0]:
		var post := Node3D.new()
		post.name = "SignalEast" if side > 0.0 else "SignalWest"
		post.position = Vector3(JUNCTION + side * 3.38, 0, side * 3.35)
		post.rotation.y = -side * PI / 2.0
		add_child(post)
		_signal_cylinder(post, Vector3(0, 0.08, 0), 0.24, 0.16, metal)
		_signal_cylinder(post, Vector3(0, 0.24, 0), 0.15, 0.32, metal)
		_signal_cylinder(post, Vector3(0, 1.91, 0), 0.079, 3.45, metal)
		_signal_box(post, Vector3(-0.49, 3.45, 0), Vector3(1.06, 0.13, 0.14), metal)
		var head := Node3D.new()
		head.position = Vector3(-0.87, 3.36, 0)
		post.add_child(head)
		_signal_box(head, Vector3.ZERO, Vector3(0.44, 1.16, 0.33), shell)
		_signal_box(head, Vector3(0, 0, -0.18), Vector3(0.38, 1.08, 0.07), trim)
		for lamp in SIGNAL_HUES.size():
			var y := (lamp - 1) * 0.34
			var bezel := _signal_cylinder(head, Vector3(0, y, -0.23), 0.15, 0.09, trim)
			bezel.rotation.x = PI * 0.5
			var lens := _signal_cylinder(head, Vector3(0, y, -0.282), 0.113, 0.036, _signal_lenses[lamp])
			lens.rotation.x = PI * 0.5
			var hood := _signal_box(head, Vector3(0, y + 0.12, -0.30), Vector3(0.31, 0.056, 0.22), trim)
			hood.rotation.x = -0.15
		var glow := PlaneMesh.new()
		glow.size = Vector2(1.02, 1.02)
		glow.material = _signal_halo
		var halo := _signal_mesh(head, glow, Vector3(0, 0, -0.48))
		halo.name = "Halo"
		halo.rotation.x = -0.38
		post.set_meta("halo", halo)


func _set_signal(index: int) -> void:
	if _signal_index == index:
		return
	_signal_index = index
	var tint: Color = SIGNAL_HUES[index]
	for lamp in _signal_lenses.size():
		_signal_lenses[lamp].emission_energy_multiplier = 1.75 if lamp == index else 0.0
	_signal_halo.set_shader_parameter("tint", tint * 1.3)
	for name in ["SignalEast", "SignalWest"]:
		var halo := get_node(name).get_meta("halo") as Node3D
		halo.position.y = (index - 1) * 0.34
	road_lighting.set_shader_parameter("signal_color", tint)


func _paint(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.disable_fog = true
	return material


func _signal_box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	return _signal_mesh(parent, box, at)


func _signal_cylinder(parent: Node3D, at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = height
	tube.radial_segments = 12
	tube.material = material
	return _signal_mesh(parent, tube, at)


func _signal_mesh(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part



static func _load_car_meshes() -> void:
	var car := CAR.instantiate()
	var model := car as MeshInstance3D
	if model == null:
		model = car.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_car_mesh = model.mesh.duplicate()
	for i in _car_mesh.get_surface_count():
		var material := _car_mesh.surface_get_material(i) as StandardMaterial3D
		if material and material.resource_name == "Coach paint":
			var enamel := ShaderMaterial.new()
			enamel.shader = preload("res://game/world/enamel.gdshader")
			_car_mesh.surface_set_material(i, enamel)
		elif material:
			var paint := material.duplicate() as StandardMaterial3D
			paint.disable_fog = true
			_car_mesh.surface_set_material(i, paint)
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
