extends CharacterBody3D

signal collecting_changed(active: bool)
signal focus_changed(target: StringName)
signal aimed_at(body: Object, camera: Camera3D)

const JUMP_SPEED := 3.85
const WALK_SPEED := 3.5
const COLLECT_SPEED := 1.8
const SPRINT_SPEED := 5.8
const LOOK_RADIANS_PER_PIXEL := 0.0025
const PITCH_LIMIT := PI * 85.0 / 180.0
const SLOT_ACTIONS := [&"slot_1", &"slot_2", &"slot_3", &"slot_4", &"slot_5"]

var focus: StringName = &""

var _state: RefCounted
var _collecting := false
var _filling := false
var _press_direction := Vector3.ZERO
var _jump_requested := false
var _pending_slot := -1
var _mouse_captured := false

@onready var _camera: Camera3D = $Camera
@onready var _ray: RayCast3D = $Camera/InteractionRay


func _ready() -> void:
	_ray.add_exception(self)


func bind(state: RefCounted) -> void:
	_state = state
	if _state.bridge_open:
		_finish()
	else:
		_set_mouse_capture(true)


func _exit_tree() -> void:
	if _mouse_captured:
		_set_mouse_capture(false)


func _input(event: InputEvent) -> void:
	if _state == null or _state.bridge_open:
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
		_set_mouse_capture(false)
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT and not _mouse_captured:
		_set_mouse_capture(true)
	elif event is InputEventMouseMotion and _mouse_captured:
		var look: Vector2 = event.screen_relative * LOOK_RADIANS_PER_PIXEL
		# Inherit interpolated walking from the body, but apply mouse rotation immediately.
		_camera.rotation.y = wrapf(_camera.rotation.y - look.x, -PI, PI)
		_camera.rotation.x = clampf(_camera.rotation.x - look.y, -PITCH_LIMIT, PITCH_LIMIT)
	elif event.is_action_pressed(&"jump"):
		_jump_requested = is_on_floor()
	elif event.is_action_pressed(&"interact"):
		# Сохраняем направление до следующих событий мыши. Луч проверяем в физике.
		_press_direction = -_camera.global_basis.z
	elif event is InputEventKey and event.pressed and not event.echo:
		for i in SLOT_ACTIONS.size():
			if event.is_action_pressed(SLOT_ACTIONS[i]):
				_pending_slot = i
				break
	elif event.is_action_pressed(&"slot_next") or event.is_action_pressed(&"slot_prev"):
		var step := 1 if event.is_action_pressed(&"slot_next") else -1
		var current: int = _state.selected if _pending_slot < 0 else _pending_slot
		_pending_slot = posmod(current + step, SLOT_ACTIONS.size())


func _physics_process(delta: float) -> void:
	if _state == null:
		return
	if _state.bridge_open:
		_finish()
		return
	if _pending_slot >= 0:
		_state.select_slot(_pending_slot)
		_pending_slot = -1
	_look_over_rail(delta)
	var body := _aimed_body()
	_set_focus(_interaction(body))
	aimed_at.emit(body, _camera)
	var sprinting := Input.is_action_pressed(&"sprint")
	var filling := _interact(delta, sprinting)
	if filling != _filling:
		_filling = filling
		collecting_changed.emit(filling)
	if _state.bridge_open:
		_finish()
		return
	var speed := SPRINT_SPEED if sprinting else (COLLECT_SPEED if filling else WALK_SPEED)
	_move(delta, speed)


func _finish() -> void:
	velocity = Vector3.ZERO
	aimed_at.emit(null, _camera)
	_set_focus(&"")
	_set_mouse_capture(false)
	set_process_input(false)
	set_physics_process(false)


func _set_mouse_capture(captured: bool) -> void:
	_mouse_captured = captured
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE


func _interact(delta: float, sprinting: bool) -> bool:
	if _press_direction != Vector3.ZERO:
		var target := focus
		if not _press_direction.is_equal_approx(-_camera.global_basis.z):
			var forward := _ray.target_position
			_ray.target_position = _ray.global_basis.inverse() * _press_direction * forward.length()
			target = _interaction(_aimed_body())
			_ray.target_position = forward
		_press_direction = Vector3.ZERO
		_collecting = target == &""
		match target:
			&"blower":
				_state.use_blower()
			&"sell":
				_state.sell()
			&"bridge":
				_state.buy_bridge()
	if sprinting or not Input.is_action_pressed(&"interact"):
		_collecting = false
	return _collecting and _state.collect(delta)


func _move(delta: float, speed: float) -> void:
	var axes := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var direction := global_basis * Vector3(axes.x, 0.0, axes.y).rotated(Vector3.UP, _camera.rotation.y)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if _jump_requested and is_on_floor():
		velocity.y = JUMP_SPEED
	elif not is_on_floor():
		velocity += get_gravity() * delta
	_jump_requested = false
	move_and_slide()


func _aimed_body() -> StaticBody3D:
	_ray.force_raycast_update()
	var body := _ray.get_collider() as StaticBody3D
	if body != null and body.has_meta(&"aim_test"):
		var test: Callable = body.get_meta(&"aim_test")
		if not test.call(_ray.global_position, _ray.global_basis * _ray.target_position):
			return null
	return body


func _interaction(body: StaticBody3D) -> StringName:
	var target: StringName = &""
	if body != null:
		match body.get_meta(&"interaction", &""):
			"blower":
				target = &"blower"
			"sell":
				target = &"sell"
			"bridge":
				target = &"bridge"
	return target


func _set_focus(target: StringName) -> void:
	if target != focus:
		focus = target
		focus_changed.emit(focus)


func _look_over_rail(delta: float) -> void:
	# Leave the kiosk and bridge sides clear for the interaction ray.
	var forward := -_camera.basis.z
	var lean := smoothstep(0.52, 0.83, -forward.y)
	var outward := Vector2(smoothstep(6.7, 7.45, position.x), smoothstep(4.3, 5.04, position.z))
	var view := Vector2(forward.x, forward.z).normalized()
	var offset := outward * Vector2(maxf(view.x, 0), maxf(view.y, 0)) * lean * 0.28
	_camera.position = _camera.position.lerp(Vector3(offset.x, 1.65, offset.y), 1.0 - exp(-12.0 * delta))
