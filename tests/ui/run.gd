extends SceneTree

var _passed := 0
var _failed := 0


func _initialize() -> void:
	await process_frame
	_run(&"_test_empty_inventory")
	_run(&"_test_bag_fills_and_empties")
	_run(&"_test_balance_preserves_subcents")
	_run(&"_test_context_hint")
	_run(&"_test_finish_keeps_bridge_view_clear")
	_record(&"_test_layout", await _test_layout())
	print("HUD: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _run(test: StringName) -> void:
	_record(test, call(test) == true)


func _record(test: StringName, succeeded: bool) -> void:
	if succeeded:
		_passed += 1
	else:
		_failed += 1
		push_error("HUD: %s failed" % test)


func _test_empty_inventory() -> bool:
	var hud = _make_hud()
	var slots: Array[float] = [0.0, 0.0, -1.0, -1.0, -1.0]
	hud.refresh(slots, 4, 0.0)
	var row := hud.get_node("Display/Inventory") as HBoxContainer
	var ok := row.get_child_count() == 5
	for i in row.get_child_count():
		var slot := row.get_child(i) as Panel
		ok = _expect(slot.get_node("Number").text == str(i + 1), "Ячейки подписаны 1–5") and ok
		ok = _expect(slot.get_node("Bag").visible == (i < 2), "Значки пакета и банки в первых двух слотах") and ok
		ok = _expect(not slot.get_node("Fill").visible, "Для выбранного свободного слота нет полосы") and ok
		var frame := slot.get_theme_stylebox("panel") as StyleBoxFlat
		ok = _expect((frame.border_width_top > 1) == (i == 4), "Выбранный свободный слот выделен рамкой") and ok
	hud.free()
	return ok


func _test_bag_fills_and_empties() -> bool:
	var hud = _make_hud()
	var slots: Array[float] = [0.0, 0.0, -1.0, -1.0, -1.0]
	hud.refresh(slots, 0, 0.0)
	var slot := hud.get_node("Display/Inventory").get_child(0) as Panel
	var bag := slot.get_node("Bag") as Control
	var body := bag.get_node("Body") as Polygon2D
	var bar := slot.get_node("Fill") as ProgressBar
	var empty := body.polygon

	slots[0] = 0.25
	hud.refresh(slots, 0, 0.0)
	var quarter := body.polygon
	var ok := _expect(body.texture != null and body.uv.size() == quarter.size() and bar.visible and bar.ratio == 0.25 and quarter == empty, "При сборе фото неподвижно, полоска растёт")
	hud.refresh(slots, 1, 0.0)
	ok = _expect(bag.visible and not bar.visible and body.polygon == quarter, "Смена слота не скрывает пакет и не меняет объём") and ok
	hud.refresh(slots, 0, 0.0)
	ok = _expect(bar.visible and bar.ratio == 0.25, "При возврате виден сохранённый объём") and ok

	slots[0] = 1.0
	hud.refresh(slots, 0, 0.0)
	ok = _expect(bar.ratio == 1.0 and body.polygon == empty, "Полная шкала под тем же фото") and ok

	slots[0] = 0.0
	hud.refresh(slots, 0, 0.05)
	ok = _expect(bag.visible and body.polygon == empty and bar.visible and bar.ratio == 0.0, "После продажи пакет остаётся, полоска пуста") and ok
	var amount := hud.get_node("Display/Balance/Amount") as Label
	ok = _expect(amount.text == "$0.05", "После продажи выручка видна на плашке") and ok
	hud.free()
	return ok


func _test_balance_preserves_subcents() -> bool:
	var hud = _make_hud()
	var slots: Array[float] = [0.0, 0.0, -1.0, -1.0, -1.0]
	var amount := hud.get_node_or_null("Display/Balance/Amount") as Label
	if amount == null:
		hud.free()
		return _expect(false, "Нет плашки баланса")
	var ok := true
	for sample: Array in [[0.0, "$0.00"], [0.0125, "$0.0125"], [0.05, "$0.05"], [99.999, "$99.999"], [100.0, "$100.00"]]:
		hud.refresh(slots, 0, sample[0])
		ok = _expect(amount.text == sample[1], "Ожидалось %s, показано %s" % [sample[1], amount.text]) and ok
	# Вычитаем шаг float у 100: десятичный литерал Godot может разобрать как 100.
	var just_below := 100.0 - pow(2.0, -46.0)
	hud.refresh(slots, 0, just_below)
	ok = _expect(just_below < 100.0 and amount.text == "$99.999999", "Даже ближайший float ниже $100 не показывает $100: %s" % amount.text) and ok
	hud.free()
	return ok


func _test_context_hint() -> bool:
	var hud = _make_hud()
	var hint := hud.get_node_or_null("Display/Prompt/Hint") as PanelContainer
	if hint == null:
		hud.free()
		return _expect(false, "Нет подсказки взаимодействия")
	var label := hint.get_node("Text") as Label
	var ok := _expect(not hint.visible, "Без подсказки центр свободен")
	var message := "Щ".repeat(42)
	hud.set_hint(message)
	ok = _expect(hint.visible and label.text == message, "Видны все 42 кириллических символа") and ok
	hud.set_hint("E — купить переход · $100")
	ok = _expect(hint.visible and label.text == "E — купить переход · $100", "При смене цели подсказка обновляется") and ok
	hud.set_hint("")
	ok = _expect(not hint.visible, "Пустой текст скрывает всю плашку") and ok
	hud.free()
	return ok


func _test_finish_keeps_bridge_view_clear() -> bool:
	var hud = _make_hud()
	var caption := hud.get_node_or_null("Display/Finish/Text") as Label
	if caption == null:
		hud.free()
		return _expect(false, "Нет сообщения об открытии перехода")
	var hint := hud.get_node("Display/Prompt/Hint") as Control
	var reticle := hud.get_node("Display/Reticle") as Control
	var ok := _expect(not caption.is_visible_in_tree(), "До покупки финал скрыт")
	hud.set_hint("E — купить переход · $100")
	hud.finish()
	ok = _expect(caption.is_visible_in_tree() and caption.text == "Переход открыт", "После покупки виден финал") and ok
	ok = _expect(not hint.visible and not reticle.visible, "Финал освобождает вид от подсказки и прицела") and ok
	hud.set_hint("E — продать")
	ok = _expect(not hint.visible, "Позднее обновление фокуса не возвращает подсказку после финала") and ok
	hud.finish()
	ok = _expect(caption.is_visible_in_tree(), "Повторный финал не скрывает сообщение") and ok
	hud.free()
	return ok


func _test_layout() -> bool:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	root.add_child(viewport)
	var hud = _make_hud(viewport)
	var hint := hud.get_node("Display/Prompt/Hint") as Control
	var inventory := hud.get_node("Display/Inventory") as Control
	var balance := hud.get_node("Display/Balance") as Control
	var reticle := hud.get_node("Display/Reticle") as Control
	var finish := hud.get_node("Display/Finish") as Control
	var ok := true
	var widest_hint := 0.0
	# Логические размеры после canvas_items expand: 16:9, широкий экран и 4:3.
	for dimensions: Vector2i in [Vector2i(1280, 720), Vector2i(1706, 720), Vector2i(1280, 960)]:
		viewport.size = dimensions
		hud.set_hint("E — продать" if widest_hint > 0.0 else "Щ".repeat(42))
		await process_frame
		await process_frame
		var screen := Rect2(Vector2.ZERO, Vector2(dimensions))
		var center := screen.get_center()
		var row := inventory.get_global_rect()
		var prompt := hint.get_global_rect()
		var cash := balance.get_global_rect()
		ok = _expect(reticle.get_global_rect().get_center().distance_to(center) <= 1.0, "Прицел по центру экрана") and ok
		ok = _expect(screen.encloses(prompt) and absf(prompt.get_center().x - center.x) <= 1.0 \
			and prompt.position.y > center.y and prompt.end.y < row.position.y,
			"Подсказка по центру над инвентарём и вне прицела: %s" % prompt) and ok
		ok = _expect(screen.encloses(row) and row.position.y >= dimensions.y * 0.88 and absf(row.get_center().x - center.x) <= 1.0, "Ячейки под рабочей зоной рук") and ok
		ok = _expect(screen.encloses(cash) and cash.end.x >= dimensions.x - 20 and cash.position.y <= 20, "Баланс в верхнем правом углу") and ok
		if widest_hint == 0.0:
			widest_hint = prompt.size.x
		else:
			ok = _expect(prompt.size.x < widest_hint, "После длинной подсказки короткая снова компактна") and ok

	hud.finish()
	await process_frame
	var banner := finish.get_global_rect()
	ok = _expect(banner.position.x > 0.0 and banner.end.x < viewport.size.x and banner.position.y >= 0.0 and banner.end.y < viewport.size.y * 0.15, "Финал остаётся у верхнего края, вне вида на мост") and ok
	viewport.free()
	return ok


func _make_hud(parent: Node = null) -> CanvasLayer:
	var hud := preload("res://game/ui/hud.tscn").instantiate() as CanvasLayer
	(root if parent == null else parent).add_child(hud)
	return hud


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
	return condition
