extends GutTest

# PRD Juwelier 6 und 13, seit PRD_Rahmen_Umrandung 3.3 (Etappe 3, 22.11.2026) mit Typen: Ein
# Ausrüstungs-Item, das ganz in der Fläche eines Rahmens liegt, bekommt auf die Werte des Typs des
# Rahmens +25 % (ein Wert) oder je +15 % (zwei Werte); ist jedes Feld der Fläche von einem Item
# belegt (Rahmen zählen nicht, sie liegen als Umrandung), kommen +10 % dazu. Liegt jedes Feld des
# Rasters in einer Fläche, bekommt jedes Item +10 % auf alle Werte. Alles addiert sich. Werte aus
# frame_types.tres. Kupferner Keilrahmen:
#   .XXX..
#   XOOOX.
#   XOOOOX
#   .XOOX.
#   ..XX..
# Bonusfelder (Spalte, Zeile): (1,1) (2,1) (3,1) / (1,2) (2,2) (3,2) (4,2) / (2,3) (3,3).
# Füllung 1: 2x2-Brust bei (1,1); Schuh senkrecht, gespiegelt, bei (2,1) mit den Zellen (3,1)
# (3,2) (3,3) (2,3); ein Feld bei (4,2). Die Fassung "square" hat ihr Bonusfeld in der Mitte.

const WEDGE_PATH: String = "res://src/config/items/copper_wedge_frame.tres"
const TYPES_PATH: String = "res://src/config/frames/frame_types.tres"
const FRAME_ID: String = "copper_wedge_frame"
const GRID: Vector2i = Vector2i(8, 6)
const CRIT: Stats.StatKey = Stats.StatKey.CRIT_CHANCE

var _types: FrameTypeConfig


func before_each() -> void:
	_types = (load(TYPES_PATH) as FrameTypeConfig).duplicate(true) as FrameTypeConfig


func _shapes() -> Dictionary[String, ItemShape]:
	var wedge := load(WEDGE_PATH) as GridEquipmentItemDef
	var shapes: Dictionary[String, ItemShape] = {
		FRAME_ID: wedge.shape,
		"square": ItemShape.from_rows(PackedStringArray(["XXX", "XOX", "XXX"])),
		"chest2x2": ItemShape.from_rows(PackedStringArray(["XX", "XX"])),
		"boot": ItemShape.from_rows(PackedStringArray(["X.", "X.", "XX"])),
		"bar2": ItemShape.from_rows(PackedStringArray(["XX"])),
		"dot": ItemShape.from_rows(PackedStringArray(["X"])),
	}
	return shapes


func _frames() -> Dictionary[String, FrameDef]:
	var frames: Dictionary[String, FrameDef] = {FRAME_ID: FrameDef.new(), "square": FrameDef.new()}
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


## Alle Rahmen dieser Tests haben den Typ `type_id` (Präzision: Krit-Chance).
func _compute(
	entries: Array[GridItemEntry], type_id: String = "praezision", grid: Vector2i = GRID
) -> FrameBonusResult:
	var frame_types: Dictionary[String, String] = {}
	for grid_entry in entries:
		if _frames().has(grid_entry.item_id):
			frame_types[grid_entry.instance_id] = type_id
	return FrameBonusCalc.compute(entries, _shapes(), _frames(), frame_types, _types, grid)


func _bonus(result: FrameBonusResult, instance_id: String, stat_key: Stats.StatKey) -> float:
	var bonus := result.get_stat_bonus(instance_id)
	return bonus.get_value(stat_key) if bonus != null else 0.0


func _filling_one() -> Array[GridItemEntry]:
	return [
		_entry("frame", FRAME_ID, 0, 0),
		_entry("chest", "chest2x2", 1, 1),
		_entry("boot", "boot", 2, 1, 0, true),
		_entry("dot", "dot", 4, 2),
	]


func test_an_item_in_the_area_gets_plus_25_percent_on_the_value_of_the_type() -> void:
	var entries: Array[GridItemEntry] = [
		_entry("frame", FRAME_ID, 0, 0), _entry("chest", "chest2x2", 1, 1)
	]

	var result := _compute(entries)

	assert_almost_eq(_bonus(result, "chest", CRIT), 0.25, 0.00001)
	assert_eq(_bonus(result, "chest", Stats.StatKey.MAX_HP), 0.0, "andere Werte nicht")


func test_a_type_with_two_values_gives_15_percent_on_each() -> void:
	var entries: Array[GridItemEntry] = [
		_entry("frame", FRAME_ID, 0, 0), _entry("chest", "chest2x2", 1, 1)
	]

	var result := _compute(entries, "krit")

	assert_almost_eq(_bonus(result, "chest", CRIT), 0.15, 0.00001)
	assert_almost_eq(_bonus(result, "chest", Stats.StatKey.CRIT_DAMAGE), 0.15, 0.00001)


func test_items_next_to_or_only_partly_in_the_area_get_nothing() -> void:
	# (4,2) ist ein Bonusfeld, (5,2) nicht.
	var entries: Array[GridItemEntry] = [
		_entry("frame", FRAME_ID, 0, 0),
		_entry("chest", "chest2x2", 6, 0),
		_entry("bar", "bar2", 4, 2),
	]

	var result := _compute(entries)

	assert_null(result.get_stat_bonus("chest"))
	assert_null(result.get_stat_bonus("bar"))


func test_without_a_frame_nobody_gets_a_bonus() -> void:
	var result := _compute([_entry("chest", "chest2x2", 1, 1)] as Array[GridItemEntry])

	assert_null(result.get_stat_bonus("chest"))
	assert_true(result.frame_statuses.is_empty())


func test_a_full_area_adds_10_percent_to_the_values_of_the_type() -> void:
	var result := _compute(_filling_one())

	var status := result.frame_statuses["frame"]
	assert_eq([status.filled_count, status.total_count, status.is_complete], [9, 9, true])
	assert_eq(status.type_def.id, "praezision")
	for instance_id: String in ["chest", "boot", "dot"]:
		assert_almost_eq(_bonus(result, instance_id, CRIT), 0.35, 0.00001, instance_id)


func test_with_8_of_9_cells_filled_the_area_is_not_full() -> void:
	var entries := _filling_one()
	entries.remove_at(3)

	var result := _compute(entries)

	assert_eq(result.frame_statuses["frame"].filled_count, 8)
	assert_almost_eq(_bonus(result, "chest", CRIT), 0.25, 0.00001)


func test_the_frame_itself_never_gets_a_bonus_and_the_status_lists_the_items() -> void:
	var result := _compute(_filling_one())

	assert_null(result.get_stat_bonus("frame"))
	var instance_ids := result.frame_statuses["frame"].item_instance_ids.duplicate()
	instance_ids.sort()
	assert_eq(instance_ids, ["boot", "chest", "dot"] as Array[String])


func test_the_cells_of_another_frame_do_not_fill_an_area() -> void:
	# Rahmen liegen als Umrandung: Die Fassung in der Fläche des Keils belegt nichts.
	var entries: Array[GridItemEntry] = [
		_entry("big", FRAME_ID, 0, 0), _entry("small", "square", 1, 1)
	]

	var result := _compute(entries)

	assert_eq(result.frame_statuses["big"].filled_count, 0)
	assert_null(result.get_stat_bonus("small"))


func test_the_values_come_from_the_config() -> void:
	_types.single_stat_bonus = 0.5
	_types.complete_bonus = 0.5

	var result := _compute(_filling_one())

	# 0,5 + 0,5 werden addiert.
	assert_almost_eq(_bonus(result, "chest", CRIT), 1.0, 0.00001)


func test_a_mirrored_frame_moves_its_area_with_it() -> void:
	# Zeile 1 des Keilrahmens: ungespiegelt "XOOOX." (x = 1 bis 3), gespiegelt ".XOOOX" (2 bis 4).
	var plain: Array[GridItemEntry] = [_entry("frame", FRAME_ID, 0, 0), _entry("dot", "dot", 4, 1)]
	var mirrored: Array[GridItemEntry] = [
		_entry("frame", FRAME_ID, 0, 0, 0, true), _entry("dot", "dot", 4, 1)
	]

	assert_null(_compute(plain).get_stat_bonus("dot"))
	assert_almost_eq(_bonus(_compute(mirrored), "dot", CRIT), 0.25, 0.00001)


func test_a_fully_framed_grid_gives_every_item_10_percent_on_all_values() -> void:
	# Raster 1 x 1, die Fassung ragt hinaus, ihr Bonusfeld ist das einzige Feld.
	var entries: Array[GridItemEntry] = [
		_entry("frame", "square", -1, -1), _entry("dot", "dot", 0, 0)
	]

	var result := _compute(entries, "praezision", Vector2i(1, 1))

	assert_true(result.is_grid_full)
	assert_eq(result.framed_cell_count, 1)
	assert_almost_eq(_bonus(result, "dot", CRIT), 0.45, 0.00001, "25 + 10 voll + 10 Raster")
	assert_almost_eq(_bonus(result, "dot", Stats.StatKey.MAX_HP), 0.10, 0.00001)


func test_an_item_across_two_areas_still_gets_the_bonus_of_the_full_grid() -> void:
	var entries: Array[GridItemEntry] = [
		_entry("left", "square", -1, -1),
		_entry("right", "square", 0, -1),
		_entry("bar", "bar2", 0, 0),
	]

	var result := _compute(entries, "praezision", Vector2i(2, 1))

	assert_true(result.is_grid_full)
	assert_almost_eq(_bonus(result, "bar", CRIT), 0.10, 0.00001, "kein Typ, nur das Raster")
	assert_almost_eq(_bonus(result, "bar", Stats.StatKey.MOVE_SPEED), 0.10, 0.00001)


func test_a_grid_with_a_gap_is_not_full() -> void:
	var entries: Array[GridItemEntry] = [
		_entry("frame", "square", -1, -1), _entry("dot", "dot", 1, 0)
	]

	var result := _compute(entries, "praezision", Vector2i(2, 1))

	assert_false(result.is_grid_full)
	assert_eq(result.framed_cell_count, 1, "eins von zwei Feldern")
	assert_null(result.get_stat_bonus("dot"))


func test_a_frame_without_a_stored_type_gets_its_fixed_one() -> void:
	var entries: Array[GridItemEntry] = [
		_entry("frame", FRAME_ID, 0, 0), _entry("chest", "chest2x2", 1, 1)
	]
	var no_types: Dictionary[String, String] = {}

	var result := FrameBonusCalc.compute(entries, _shapes(), _frames(), no_types, _types, GRID)

	var expected := FrameTypeRoll.resolve("frame", no_types, _types)
	assert_eq(result.frame_statuses["frame"].type_def.id, expected.id)
	assert_not_null(result.get_stat_bonus("chest"))


# Neu (Daniel 23.11.2026): Ein Item, das nur halb in der Fläche liegt, füllt sie nicht. Füllung 1
# ohne das Feld bei (4, 2), dafür ein 2er-Balken bei (4, 2) bis (5, 2): halb darin. Die Fläche
# bleibt bei 8 von 9 und ist nicht voll.
func test_an_item_partly_in_the_area_does_not_fill_it() -> void:
	var entries := _filling_one()
	entries.remove_at(3)
	entries.append(_entry("bar", "bar2", 4, 2))

	var result := _compute(entries)

	assert_eq(result.frame_statuses["frame"].filled_count, 8)
	assert_false(result.frame_statuses["frame"].is_complete)


# PRD Elemente und Zustände 8 (Etappe 5): Weite gibt je belegtem Bonusfeld Wirkungsbereich direkt,
# mit voller Fläche mal (1 + complete_bonus); die Items darin bekommen keinen Prozent-Bonus.
func test_weite_gives_area_of_effect_per_filled_cell_and_more_when_full() -> void:
	var per_cell := _types.get_type("weite").flat_bonus_per_cell
	var half: Array[GridItemEntry] = [
		_entry("frame", FRAME_ID, 0, 0), _entry("chest", "chest2x2", 1, 1)
	]

	var half_result := _compute(half, "weite")
	var full_result := _compute(_filling_one(), "weite")

	var area := Stats.StatKey.AREA_OF_EFFECT
	assert_almost_eq(half_result.flat_bonus.get_value(area), 4.0 * per_cell, 0.00001)
	assert_almost_eq(
		full_result.flat_bonus.get_value(area),
		9.0 * per_cell * (1.0 + _types.complete_bonus),
		0.00001
	)
	assert_eq(_bonus(full_result, "chest", area), 0.0, "kein Bonus auf das Item")
	assert_eq(_bonus(full_result, "chest", CRIT), 0.0)
	assert_eq(full_result.frame_of_item.get("chest", ""), "frame", "liegt trotzdem im Rahmen")
