extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier 6 und 13). Erwartet wird mit dem Kupfernen Keilrahmen
# (11 Rahmenfelder, 9 Bonusfelder, +10 % für Items im Rahmen, weitere +10 % bei vollem Rahmen):
#   .XXX..
#   XOOOX.
#   XOOOOX
#   .XOOX.
#   ..XX..
# Bonusfelder (Spalte, Zeile): (1,1) (2,1) (3,1) / (1,2) (2,2) (3,2) (4,2) / (2,3) (3,3).
# Beispiel-Füllung 1 (von Hand): 2x2-Brust bei (1,1); Schuh senkrecht, gespiegelt, bei (2,1) mit den
# Zellen (3,1) (3,2) (3,3) (2,3); ein Feld bei (4,2).
# Beispiel-Füllung 2: 3x2-Brust bei (1,1); 2x1 bei (2,3); ein Feld bei (4,2).

const WEDGE_PATH: String = "res://src/config/items/copper_wedge_frame.tres"
const FRAME_ID: String = "copper_wedge_frame"


func _shapes() -> Dictionary[String, ItemShape]:
	var wedge := load(WEDGE_PATH) as GridEquipmentItemDef
	var shapes: Dictionary[String, ItemShape] = {
		FRAME_ID: wedge.shape,
		"square": ItemShape.from_rows(PackedStringArray(["XXX", "XOX", "XXX"])),
		"chest2x2": ItemShape.from_rows(PackedStringArray(["XX", "XX"])),
		"chest3x2": ItemShape.from_rows(PackedStringArray(["XXX", "XXX"])),
		"boot": ItemShape.from_rows(PackedStringArray(["X.", "X.", "XX"])),
		"bar2": ItemShape.from_rows(PackedStringArray(["XX"])),
		"dot": ItemShape.from_rows(PackedStringArray(["X"])),
	}
	return shapes


func _frames() -> Dictionary[String, FrameDef]:
	var wedge := load(WEDGE_PATH) as GridEquipmentItemDef
	var frames: Dictionary[String, FrameDef] = {FRAME_ID: wedge.frame.duplicate() as FrameDef}
	return frames


func _entry(
	instance_id: String,
	item_id: String,
	column: int,
	row: int,
	quarter_turns: int = 0,
	is_mirrored: bool = false
) -> GridItemEntry:
	return GridItemEntry.create(instance_id, item_id, column, row, quarter_turns, is_mirrored)


func _compute(entries: Array[GridItemEntry]) -> FrameBonusResult:
	return FrameBonusCalc.compute(entries, _shapes(), _frames())


func _filling_one() -> Array[GridItemEntry]:
	return [
		_entry("frame", FRAME_ID, 0, 0),
		_entry("chest", "chest2x2", 1, 1),
		_entry("boot", "boot", 2, 1, 0, true),
		_entry("dot", "dot", 4, 2),
	]


func _filling_two() -> Array[GridItemEntry]:
	return [
		_entry("frame", FRAME_ID, 0, 0),
		_entry("chest", "chest3x2", 1, 1),
		_entry("bar", "bar2", 2, 3),
		_entry("dot", "dot", 4, 2),
	]


func test_an_item_completely_on_bonus_cells_gets_plus_10_percent() -> void:
	var entries: Array[GridItemEntry] = [
		_entry("frame", FRAME_ID, 0, 0), _entry("chest", "chest2x2", 1, 1)
	]

	var result := _compute(entries)

	assert_almost_eq(result.get_item_multiplier("chest"), 1.10, 0.00001)


func test_an_item_next_to_the_frame_gets_no_bonus() -> void:
	var entries: Array[GridItemEntry] = [
		_entry("frame", FRAME_ID, 0, 0), _entry("chest", "chest2x2", 6, 0)
	]

	assert_eq(_compute(entries).get_item_multiplier("chest"), 1.0)


func test_an_item_only_partly_on_bonus_cells_gets_no_bonus() -> void:
	# (4,2) ist ein Bonusfeld, (5,2) ein Rahmenfeld.
	var entries: Array[GridItemEntry] = [
		_entry("frame", FRAME_ID, 0, 0), _entry("bar", "bar2", 4, 2)
	]

	assert_eq(_compute(entries).get_item_multiplier("bar"), 1.0)


func test_without_a_frame_nobody_gets_a_bonus() -> void:
	var entries: Array[GridItemEntry] = [_entry("chest", "chest2x2", 1, 1)]

	var result := _compute(entries)

	assert_eq(result.get_item_multiplier("chest"), 1.0)
	assert_true(result.frame_statuses.is_empty())


func test_filling_one_fills_the_frame_and_gives_every_item_plus_20_percent() -> void:
	var result := _compute(_filling_one())

	var status := result.frame_statuses["frame"]
	assert_eq([status.filled_count, status.total_count, status.is_complete], [9, 9, true])
	for instance_id: String in ["chest", "boot", "dot"]:
		assert_almost_eq(result.get_item_multiplier(instance_id), 1.20, 0.00001, instance_id)


func test_filling_two_fills_the_frame_too() -> void:
	var result := _compute(_filling_two())

	var status := result.frame_statuses["frame"]
	assert_eq([status.filled_count, status.is_complete], [9, true])
	for instance_id: String in ["chest", "bar", "dot"]:
		assert_almost_eq(result.get_item_multiplier(instance_id), 1.20, 0.00001, instance_id)


func test_with_8_of_9_cells_filled_the_frame_is_not_complete() -> void:
	var entries := _filling_one()
	entries.remove_at(3)

	var result := _compute(entries)

	var status := result.frame_statuses["frame"]
	assert_eq([status.filled_count, status.total_count, status.is_complete], [8, 9, false])
	assert_almost_eq(result.get_item_multiplier("chest"), 1.10, 0.00001)
	assert_almost_eq(result.get_item_multiplier("boot"), 1.10, 0.00001)


func test_the_frame_itself_never_gets_a_bonus() -> void:
	assert_eq(_compute(_filling_one()).get_item_multiplier("frame"), 1.0)


func test_the_status_lists_the_items_that_get_the_bonus() -> void:
	var status := _compute(_filling_one()).frame_statuses["frame"]

	var instance_ids := status.item_instance_ids.duplicate()
	instance_ids.sort()
	assert_eq(instance_ids, ["boot", "chest", "dot"] as Array[String])


func test_the_bonuses_are_added_not_multiplied() -> void:
	var frames := _frames()
	frames[FRAME_ID].item_bonus = 0.5
	frames[FRAME_ID].complete_item_bonus = 0.5

	var result := FrameBonusCalc.compute(_filling_one(), _shapes(), frames)

	# 1 + 0,5 + 0,5 = 2,0 (nicht 1,5 x 1,5 = 2,25).
	assert_almost_eq(result.get_item_multiplier("chest"), 2.0, 0.00001)


func test_the_values_come_from_the_config() -> void:
	var frames := _frames()
	frames[FRAME_ID].item_bonus = 0.25
	var entries: Array[GridItemEntry] = [
		_entry("frame", FRAME_ID, 0, 0), _entry("chest", "chest2x2", 1, 1)
	]

	var result := FrameBonusCalc.compute(entries, _shapes(), frames)

	assert_almost_eq(result.get_item_multiplier("chest"), 1.25, 0.00001)


func test_a_rotated_frame_keeps_its_bonus_cell_in_the_middle() -> void:
	var frames := _frames()
	frames["square"] = FrameDef.new()
	var entries: Array[GridItemEntry] = [
		_entry("frame", "square", 0, 0, 1), _entry("dot", "dot", 1, 1)
	]

	var result := FrameBonusCalc.compute(entries, _shapes(), frames)

	assert_true(result.frame_statuses["frame"].is_complete)
	assert_almost_eq(result.get_item_multiplier("dot"), 1.2, 0.00001)


func test_a_mirrored_frame_moves_its_bonus_cells_with_it() -> void:
	# Zeile 1 des Keilrahmens: ungespiegelt "XOOOX." (Bonusfelder bei x = 1 bis 3), gespiegelt
	# ".XOOOX" (x = 2 bis 4).
	var plain: Array[GridItemEntry] = [_entry("frame", FRAME_ID, 0, 0), _entry("dot", "dot", 4, 1)]
	var mirrored: Array[GridItemEntry] = [
		_entry("frame", FRAME_ID, 0, 0, 0, true), _entry("dot", "dot", 4, 1)
	]

	assert_eq(_compute(plain).get_item_multiplier("dot"), 1.0)
	assert_almost_eq(_compute(mirrored).get_item_multiplier("dot"), 1.10, 0.00001)


func test_a_small_frame_in_a_big_frame_gets_no_bonus_but_fills_cells() -> void:
	var frames := _frames()
	frames["square"] = FrameDef.new()
	var entries: Array[GridItemEntry] = [
		_entry("big", FRAME_ID, 0, 0), _entry("small", "square", 1, 1)
	]

	var result := FrameBonusCalc.compute(entries, _shapes(), frames)

	assert_eq(result.get_item_multiplier("small"), 1.0, "Rahmen bekommen nie einen Rahmenbonus")
	# Die 8 Felder des kleinen Rahmens: (1,3) ist ein Rahmenfeld des großen, 7 liegen auf Bonusfeldern.
	assert_eq(result.frame_statuses["big"].filled_count, 7, "seine Felder belegen Bonusfelder")


func test_an_item_in_two_frames_uses_the_frame_with_the_higher_bonus() -> void:
	# Zwei Rahmen mit denselben Bonusfeldern (mit echten Formen nicht möglich, die Berechnung
	# schützt sich trotzdem): Es zählt der Rahmen mit dem höheren item_bonus.
	var shapes := _shapes()
	shapes["weak_square"] = shapes["square"]
	shapes["strong_square"] = shapes["square"]
	var weak := FrameDef.new()
	weak.item_bonus = 0.05
	weak.complete_item_bonus = 0.0
	var strong := FrameDef.new()
	strong.item_bonus = 0.30
	strong.complete_item_bonus = 0.0
	var frames: Dictionary[String, FrameDef] = {"weak_square": weak, "strong_square": strong}
	var entries: Array[GridItemEntry] = [
		_entry("a", "weak_square", 0, 0),
		_entry("b", "strong_square", 0, 0),
		_entry("dot", "dot", 1, 1),
	]

	var result := FrameBonusCalc.compute(entries, shapes, frames)

	assert_almost_eq(result.get_item_multiplier("dot"), 1.30, 0.00001)
