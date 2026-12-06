extends ItemGridBoardTestCase

# Neu, ohne TS-Vorlage: Der Weg, den Godot wirklich geht (`_get_drag_data` am Item, bei jeder
# Mausbewegung `_can_drop_data` am Raster, beim Loslassen `_drop_data`, Taste R in der Mitte),
# mit Mausereignissen, die ein `SubViewport` verarbeitet (`Viewport.push_input`): Kein Fenster, kein
# echter Zeiger. Die anderen Tests rufen die virtuellen Funktionen einzeln auf; dieser prüft, dass
# sie im Zusammenspiel mit der Engine (Ziehschwelle von 10 Pixeln, Vorschau am Zeiger, Aufräumen
# am Ende) wirklich so laufen.
#
# Erwartete Werte: siehe `ItemGridBoardTestCase` (Standard-Spielstand). Die beiden Raster liegen
# nebeneinander im SubViewport: das aktive bei (10, 10), das Lager bei (400, 10).

const ACTIVE_POSITION: Vector2 = Vector2(10, 10)
const STORAGE_POSITION: Vector2 = Vector2(400, 10)

var _viewport: SubViewport
var _active_board: ItemGridBoard
var _storage_board: ItemGridBoard


func before_each() -> void:
	super.before_each()
	start_with_standard_save()
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1100, 700)
	add_child_autofree(_viewport)
	_active_board = _add_board(GridLayouts.GridName.ACTIVE, ACTIVE_POSITION)
	_storage_board = _add_board(GridLayouts.GridName.STORAGE, STORAGE_POSITION)
	await wait_process_frames(2)


func after_each() -> void:
	_viewport.gui_cancel_drag()
	super.after_each()


func _add_board(grid_name: GridLayouts.GridName, board_position: Vector2) -> ItemGridBoard:
	var board := BoardScene.instantiate() as ItemGridBoard
	board.grid_name = grid_name
	_viewport.add_child(board)
	board.position = board_position
	return board


func _mouse_button(at: Vector2, is_pressed: bool) -> InputEventMouseButton:
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = MOUSE_BUTTON_LEFT
	mouse_event.pressed = is_pressed
	mouse_event.position = at
	mouse_event.global_position = at
	mouse_event.button_mask = MOUSE_BUTTON_MASK_LEFT if is_pressed else 0
	return mouse_event


func _mouse_motion(at: Vector2, previous: Vector2) -> InputEventMouseMotion:
	var mouse_event := InputEventMouseMotion.new()
	mouse_event.position = at
	mouse_event.global_position = at
	mouse_event.relative = at - previous
	mouse_event.button_mask = MOUSE_BUTTON_MASK_LEFT
	return mouse_event


## Zieht vom Punkt `from` zum Punkt `to` in Schritten (Ziehschwelle: 10 Pixel) und lässt dort los;
## `during` läuft am Ziel vor dem Loslassen (z. B. Taste R).
func _drag(from: Vector2, to: Vector2, during: Callable = Callable()) -> void:
	_viewport.push_input(_mouse_motion(from, from))
	_viewport.push_input(_mouse_button(from, true))
	await wait_process_frames(1)
	var steps := 8
	var previous := from
	for step in range(1, steps + 1):
		var current := from.lerp(to, float(step) / steps)
		_viewport.push_input(_mouse_motion(current, previous))
		previous = current
		await wait_process_frames(1)
	if during.is_valid():
		await during.call()
	_viewport.push_input(_mouse_button(to, false))
	await wait_process_frames(1)


func _press_r() -> void:
	var key_event := InputEventKey.new()
	key_event.physical_keycode = KEY_R
	key_event.pressed = true
	_viewport.push_input(key_event)
	await wait_process_frames(1)


## Die Mitte der oberen linken Zelle des Lagers (dort liegt das Starter-Item, der Hut).
func _storage_hat_point() -> Vector2:
	return STORAGE_POSITION + Vector2(BORDER + CELL / 2.0, BORDER + CELL / 2.0)


func test_dragging_an_item_into_the_active_grid_moves_it() -> void:
	var target := ACTIVE_POSITION + starter_hat_pointer_at(2, 2)

	await _drag(_storage_hat_point(), target)

	var moved := find_entry(GameState.save_data.active_grid, STARTER_HAT)
	assert_not_null(moved, "der Hut liegt jetzt im aktiven Raster")
	if moved == null:
		return
	assert_eq(moved.get_position(), Vector2i(2, 2))
	assert_null(find_entry(GameState.save_data.storage_grid, STARTER_HAT))
	assert_eq(repository.saved_documents.size(), 1, "genau einmal gespeichert")


func test_the_stats_follow_the_drag_into_the_active_grid() -> void:
	give_starter_hat_values()
	var target := ACTIVE_POSITION + starter_hat_pointer_at(2, 2)

	await _drag(_storage_hat_point(), target)

	# Zwei Helme im aktiven Raster: 100 + 9 (hat-1) + 27 (Starter-Helm) Leben.
	assert_almost_eq(GameState.get_final_stats().max_hp.total, 136.0, 0.0001)


func test_dragging_onto_an_occupied_spot_changes_nothing() -> void:
	# Der Helm hat-1 belegt im aktiven Raster 0,0 bis 1,1.
	var state_before := GameState.save_data
	var target := ACTIVE_POSITION + starter_hat_pointer_at(1, 1)

	await _drag(_storage_hat_point(), target)

	assert_same(GameState.save_data, state_before, "der Spielstand bleibt dasselbe Objekt")
	assert_eq(repository.saved_documents.size(), 0, "nichts gespeichert")


func test_the_preview_is_green_over_a_free_spot_and_gone_after_the_drop() -> void:
	var target := ACTIVE_POSITION + starter_hat_pointer_at(2, 2)
	var seen_during_the_drag: Array[String] = []
	var look_at_the_preview := func() -> void:
		seen_during_the_drag.append(describe_cells(_active_board.get_preview_cells()))
		seen_during_the_drag.append(str(_active_board.is_preview_valid()))

	await _drag(_storage_hat_point(), target, look_at_the_preview)

	assert_eq(seen_during_the_drag, ["2,2 2,3 3,2 3,3", "true"] as Array[String])
	assert_false(_active_board.has_preview(), "nach dem Loslassen keine Vorschau mehr")


func test_the_preview_is_red_over_an_occupied_spot() -> void:
	var target := ACTIVE_POSITION + starter_hat_pointer_at(1, 1)
	var seen_during_the_drag: Array[String] = []
	var look_at_the_preview := func() -> void:
		seen_during_the_drag.append(str(_active_board.is_preview_valid()))
		seen_during_the_drag.append(
			str(_active_board.get_preview_color() == ui_config.preview_invalid_color)
		)

	await _drag(_storage_hat_point(), target, look_at_the_preview)

	assert_eq(seen_during_the_drag, ["false", "true"] as Array[String])


func test_the_dragged_item_stays_pale_during_the_drag_and_opaque_after_it() -> void:
	var target := ACTIVE_POSITION + starter_hat_pointer_at(1, 1)
	var opacity_during_the_drag: Array[float] = []
	var look_at_the_item := func() -> void:
		var hat_view := view_of(_storage_board, STARTER_HAT)
		opacity_during_the_drag.append(hat_view.modulate.a)

	await _drag(_storage_hat_point(), target, look_at_the_item)

	assert_eq(opacity_during_the_drag.size(), 1)
	assert_almost_eq(opacity_during_the_drag[0], ui_config.dragged_opacity, 0.0001)
	# Der Drop war ungültig: Das Item ist noch da und deckend.
	assert_almost_eq(view_of(_storage_board, STARTER_HAT).modulate.a, 1.0, 0.0001)


func test_r_during_the_drag_turns_the_item_before_the_drop() -> void:
	# Die Schultern (3 x 1) liegen im Lager bei Spalte 6 (Zelle 6,0); gezogen und mit R gedreht
	# passen sie senkrecht ins aktive Raster, waagerecht ragen sie über den Rand (Spalten 6 bis 8).
	var shoulders_point := STORAGE_POSITION + Vector2(BORDER + 6.5 * CELL, BORDER + CELL / 2.0)
	var target := ACTIVE_POSITION + pointer_at(7.5, 2.5)

	await _drag(shoulders_point, target, _press_r)

	var moved := find_entry(GameState.save_data.active_grid, SHOULDERS)
	assert_not_null(moved, "gedreht passt es ins aktive Raster")
	if moved == null:
		return
	assert_eq(moved.rotation_quarter_turns, 1)
	assert_eq(moved.get_position(), Vector2i(7, 1))


func test_without_r_the_same_drop_is_refused() -> void:
	var shoulders_point := STORAGE_POSITION + Vector2(BORDER + 6.5 * CELL, BORDER + CELL / 2.0)
	var target := ACTIVE_POSITION + pointer_at(7.5, 2.5)

	await _drag(shoulders_point, target)

	assert_null(find_entry(GameState.save_data.active_grid, SHOULDERS))
	assert_eq(repository.saved_documents.size(), 0)


func test_a_click_without_moving_changes_nothing() -> void:
	# Tap-zum-Drehen ist gestrichen (Beschluss 11): Ein Klick ohne Ziehen dreht und verschiebt nichts.
	var state_before := GameState.save_data

	_viewport.push_input(_mouse_motion(_storage_hat_point(), _storage_hat_point()))
	_viewport.push_input(_mouse_button(_storage_hat_point(), true))
	await wait_process_frames(1)
	_viewport.push_input(_mouse_button(_storage_hat_point(), false))
	await wait_process_frames(1)

	assert_same(GameState.save_data, state_before)
	assert_eq(repository.saved_documents.size(), 0)
