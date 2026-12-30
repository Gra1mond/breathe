extends SceneTree

var _viewport: SubViewport
var _hands: Node3D


func _initialize() -> void:
	await process_frame
	var passed := 0
	var tests: Array[Callable] = [_hands_hidden_in_all_slots, _bag_keeps_shape, _swap_grips,
		_art_leaves_aim_and_hud_clear,
		_switching_slots_restores_fill, _bag_seal, _jar_switch, _art_stays_drawable]
	for test in tests:
		if _mount_hands() and await test.call() == true:
			passed += 1
		else:
			push_error("FAIL: %s" % test.get_method())
		_viewport.free()
		await process_frame
	print("Hands: %d passed, %d failed" % [passed, tests.size() - passed])
	quit(0 if passed == tests.size() else 1)


func _mount_hands() -> bool:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1280, 720)
	root.add_child(_viewport)
	var camera := Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.025
	_viewport.add_child(camera)
	var scene := load("res://game/hands/hands.tscn") as PackedScene
	if scene == null:
		return false
	_hands = scene.instantiate() as Node3D
	camera.add_child(_hands)
	return true


func _swap_grips() -> bool:
	var art := _hands.get_node("Overlay/Artwork") as Node2D
	var rest := art.position.y
	_hands.call("set_fill", 0.0, true)
	await create_timer(0.10).timeout
	if art.position.y <= rest or not art.get_node("Bag").visible:
		return false
	await create_timer(0.4).timeout
	if not art.get_node("Jar").visible or art.position.y != rest:
		return false
	_hands.call("set_fill", 0.6)
	await create_timer(0.08).timeout
	_hands.call("set_fill", 0.4, true)
	await create_timer(0.5).timeout
	return art.get_node("Jar").visible and art.position.y == rest


func _hands_hidden_in_all_slots() -> bool:
	var hero := _hands.get_node("Overlay/Artwork/View/Stage/Inventor") as Node3D
	for slot in [0, 1, 2]:
		_hands.call("set_fill", -1.0 if slot == 2 else 0.5, slot == 1)
		await create_timer(0.5).timeout
		if hero.is_visible_in_tree() or _model("Bag").visible != (slot == 0) or _model("Jar").visible != (slot == 1):
			return false
	return true


func _model(group: String) -> Node3D:
	return _hands.find_child(group, true, false).get("model")


func _bag_keeps_shape() -> bool:
	var bag := _model("Bag")
	var initial := bag.transform
	var skeleton := _hands.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var hand := skeleton.find_bone("mixamorig_LeftHand")
	var grip := skeleton.get_bone_global_pose(hand)
	for fill in [0.45, 1.0, 0.0]:
		_hands.call("set_collecting", fill == 0.45)
		_hands.call("set_fill", fill)
		for frame in 24:
			await process_frame
			if bag.transform != initial or not skeleton.get_bone_global_pose(hand).is_equal_approx(grip):
				return false
	return bag.visible and grip.origin.x > 0.22


func _art_leaves_aim_and_hud_clear() -> bool:
	var view := _hands.get_node("Overlay/Artwork/View") as Sprite2D
	var stage := view.get_node("Stage") as SubViewport
	var camera := stage.get_node("Camera") as Camera3D
	for dimensions: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 720), Vector2i(960, 720)]:
		_viewport.size = dimensions
		await process_frame
		for group in ["Bag", "Jar"]:
			_hands.call("set_fill", 0.5, group == "Jar")
			await create_timer(0.5).timeout
			var model := _model(group)
			var mesh := model.get_child(0) as MeshInstance3D
			var side := model.to_global(Vector3(0.25, 0, 0))
			var bottom := camera.unproject_position(side)
			var top := camera.unproject_position(side + Vector3.UP * 0.1)
			if absf(top.x - bottom.x) > 0.5:
				return false
			var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var bounds := Rect2(camera.unproject_position(mesh.to_global(vertices[0])), Vector2.ZERO)
			for vertex in vertices:
				var pos := camera.unproject_position(mesh.to_global(vertex))
				bounds = bounds.expand(pos)
				var pixel := view.get_global_transform_with_canvas() * (pos - Vector2(stage.size) * 0.5)
				if pixel.y < dimensions.y * 0.52 or pixel.y > dimensions.y * 0.824:
					return false
			var displayed := bounds.size * view.scale
			if displayed.y < (160.0 if group == "Bag" else 214.0):
				return false
			if group == "Jar" and displayed.x < displayed.y * 0.58:
				return false
			if group == "Jar":
				var front := camera.unproject_position(model.to_global(Vector3(0, 0, -0.32)))
				var back := camera.unproject_position(model.to_global(Vector3(0, 0, 0.32)))
				if absf(front.y - back.y) * view.scale.y > displayed.x * 0.3:
					return false
	return true


func _bag_seal() -> bool:
	var bag := _hands.find_child("Bag", true, false)
	await create_timer(0.25).timeout
	if not (bag.get("opening") is float and bag.opening > 0.0 and bag.opening < 1.0):
		return false
	_hands.call("set_fill", 0.5)
	await create_timer(0.55).timeout
	var mesh := _model("Bag").get_child(0) as MeshInstance3D
	if mesh.material_override.get_shader_parameter("opening") != 1.0:
		return false
	_hands.call("set_fill", 1.0)
	await create_timer(0.8).timeout
	if mesh.material_override.get_shader_parameter("opening") != 0.0:
		return false
	_hands.call("set_fill", 0.0, true)
	_hands.call("set_fill", 1.0)
	await create_timer(0.25).timeout
	if mesh.material_override.get_shader_parameter("opening") != 0.0:
		return false
	_hands.call("set_fill", 0.0)
	await create_timer(0.8).timeout
	return bag.opening == 1.0


func _jar_switch() -> bool:
	_hands.call("set_fill", 0.0, true)
	await create_timer(0.20).timeout
	if _model("Bag").visible or not _model("Jar").visible:
		return false
	var lid := _hands.find_child("Lid", true, false) as Node3D
	if not lid or not lid.visible:
		return false
	var start := lid.position
	await create_timer(0.35).timeout
	if lid.position.y <= start.y:
		return false
	await create_timer(1.0).timeout
	_hands.call("set_fill", 0.5, true)
	await create_timer(0.35).timeout
	if lid.visible:
		return false
	_hands.call("set_fill", 1.0, true)
	await create_timer(0.55).timeout
	if not lid.visible or lid.position == start:
		return false
	await create_timer(0.85).timeout
	if not lid.visible or lid.position != start:
		return false
	_hands.call("set_fill", -1.0)
	_hands.call("set_fill", 1.0, true)
	await create_timer(0.5).timeout
	if lid.position != start:
		return false
	var jar := _model("Jar").get_child(0) as MeshInstance3D
	if jar.material_override.get_shader_parameter("pressure") != 1.0:
		return false
	_hands.call("set_fill", 0.0, true)
	await create_timer(1.4).timeout
	return not lid.visible and jar.material_override.get_shader_parameter("pressure") == 0.0


func _switching_slots_restores_fill() -> bool:
	_hands.call("set_fill", 1.0)
	await create_timer(0.25).timeout
	_hands.call("set_fill", -1.0)
	if _model("Bag").visible:
		return false
	_hands.call("set_fill", 1.0)
	var mesh := _model("Bag").get_child(0) as MeshInstance3D
	return _model("Bag").visible and mesh.material_override.get_shader_parameter("pressure") == 1.0


func _art_stays_drawable() -> bool:
	var hero := _hands.get_node("Overlay/Artwork/View/Stage/Inventor")
	var body := hero.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	if not body.skin or not body.get_active_material(0).albedo_texture:
		return false
	for slot in [0, 1, 0, 1, 2, 1]:
		_hands.call("set_fill", -1.0 if slot == 2 else 0.5, slot == 1)
		await create_timer(0.045).timeout
	await create_timer(0.5).timeout
	var skeleton := hero.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var wrist := skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_LeftHand")).origin
	return _model("Jar").visible and not _model("Bag").visible and is_equal_approx(wrist.x, 0.174)
