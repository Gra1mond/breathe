extends SceneTree

var _viewport: SubViewport
var _hands: Node3D


func _initialize() -> void:
	await process_frame
	var passed := 0
	var tests: Array[Callable] = [_empty_slot_keeps_both_hands, _bag_grows_and_collapses,
		_grip_follows_bag_edges, _wind_moves_film_not_grips, _art_leaves_aim_and_hud_clear,
		_switching_slots_restores_fill, _art_stays_drawable_while_deforming]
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


func _empty_slot_keeps_both_hands() -> bool:
	_hands.call("set_fill", -1.0)
	await create_timer(0.25).timeout
	var left := _art_bounds("LeftArm")
	var right := _art_bounds("RightArm")
	return left.has_area() and left.end.x < 640.0 \
		and right.has_area() and right.position.x > 640.0 and not _art_bounds("Bag").has_area()


func _bag_grows_and_collapses() -> bool:
	_hands.call("set_fill", 0.0)
	await create_timer(0.35).timeout
	var empty := _art_bounds("Bag")
	_hands.call("set_fill", 0.45)
	await create_timer(0.35).timeout
	var partial := _art_bounds("Bag")
	_hands.call("set_fill", 1.0)
	await create_timer(0.35).timeout
	var full := _art_bounds("Bag")
	_hands.call("set_fill", 0.0)
	await create_timer(0.35).timeout
	var sold := _art_bounds("Bag")
	return empty.has_area() and partial.size.y > empty.size.y + 22.0 \
		and full.size.y > partial.size.y + 30.0 and sold.has_area() \
		and absf(sold.size.y - empty.size.y) < 12.0


func _grip_follows_bag_edges() -> bool:
	_hands.call("set_fill", 0.0)
	await create_timer(0.25).timeout
	var empty_gap := _art_bounds("RightArm").position.x - _art_bounds("LeftArm").end.x
	_hands.call("set_fill", 1.0)
	await create_timer(0.25).timeout
	var left := _art_bounds("LeftArm")
	var right := _art_bounds("RightArm")
	var full := _art_bounds("Bag")
	return right.position.x - left.end.x > empty_gap + 20.0 \
		and left.intersects(full) and right.intersects(full)


func _wind_moves_film_not_grips() -> bool:
	_hands.call("set_fill", 1.0)
	await create_timer(0.25).timeout
	var film := _art_bounds("Bag")
	var left := _art_bounds("LeftArm")
	var right := _art_bounds("RightArm")
	var fluttered := false
	for i in 8:
		await create_timer(0.05).timeout
		fluttered = fluttered or not film.is_equal_approx(_art_bounds("Bag"))
		if not left.is_equal_approx(_art_bounds("LeftArm")) \
				or not right.is_equal_approx(_art_bounds("RightArm")):
			return false
	return fluttered


func _art_leaves_aim_and_hud_clear() -> bool:
	var camera := _hands.get_parent() as Camera3D
	_hands.call("set_fill", 1.0)
	await create_timer(0.25).timeout
	for dimensions: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 720), Vector2i(960, 720)]:
		_viewport.size = dimensions
		camera.rotate_y(0.8)
		camera.rotate_object_local(Vector3.RIGHT, 0.2)
		await process_frame
		var band := Rect2(0.0, dimensions.y * 0.575, dimensions.x, dimensions.y * 0.305)
		_hands.call("set_fill", 1.0)
		if not band.encloses(_art_bounds("Bag")):
			return false
		for fill in [1.0, -1.0]:
			_hands.call("set_fill", fill)
			for arm in ["LeftArm", "RightArm"]:
				var bounds := _art_bounds(arm)
				if bounds.position.y < band.position.y or bounds.end.y < dimensions.y:
					return false
				# На высоте инвентаря рукава должны расходиться в стороны от слотов.
				var sleeve := _hands.find_child(arm, true, false) as Node2D
				for patch in sleeve.find_children("*", "Polygon2D", true, false):
					for point in patch.polygon:
						var pixel: Vector2 = patch.get_global_transform_with_canvas() * point
						if pixel.y > band.end.y and absf(pixel.x - dimensions.x * 0.5) < 180.0:
							return false
	return true


func _switching_slots_restores_fill() -> bool:
	_hands.call("set_fill", 1.0)
	await create_timer(0.25).timeout
	var full := _art_bounds("Bag")
	_hands.call("set_fill", 0.0)
	await process_frame
	_hands.call("set_fill", -1.0)
	var hidden := not _art_bounds("Bag").has_area()
	_hands.call("set_fill", 1.0)
	var restored := _art_bounds("Bag")
	return hidden and restored.has_area() and absf(restored.size.y - full.size.y) < 7.0


func _art_stays_drawable_while_deforming() -> bool:
	var artwork := _hands.find_children("*", "Polygon2D", true, false)
	for fill: float in [-1.0, 0.0, 0.1, 0.45, 1.0, 0.0]:
		_hands.call("set_fill", fill)
		for frame in 24:
			await physics_frame
			for piece: Polygon2D in artwork:
				if piece.is_visible_in_tree() and Geometry2D.triangulate_polygon(piece.polygon).is_empty():
					push_error("%s, panel %d cannot be drawn at target fill %.2f" % [
						piece.get_parent().name, piece.get_index(), fill])
					return false
	return not artwork.is_empty()


func _art_bounds(group: String) -> Rect2:
	var art := _hands.find_child(group, true, false) as Node2D
	if art == null:
		return Rect2()
	var bounds := Rect2()
	var has_point := false
	for node in art.find_children("*", "Polygon2D", true, false):
		var polygon := node as Polygon2D
		if not polygon.is_visible_in_tree():
			continue
		var canvas_transform := polygon.get_global_transform_with_canvas()
		for point in polygon.polygon:
			var pixel := canvas_transform * point
			bounds = bounds.expand(pixel) if has_point else Rect2(pixel, Vector2.ZERO)
			has_point = true
	return bounds
