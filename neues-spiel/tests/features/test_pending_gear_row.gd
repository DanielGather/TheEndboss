extends UiStateTestCase
## `PendingGearRow`: Gefundene Ausrüstung, die beim Buchen keinen Platz im Lager hatte, steht als
## Zeile im Inventar mit dem Knopf „Ins Lager legen“ (PRD Item-Affixe 4.6). Ohne Wartendes
## unsichtbar; nichts geht verloren.


func _ring() -> GearDrop:
	var affixes: Array[RolledAffix] = [
		RolledAffix.create(&"fire_damage", 5, 0.25),
		RolledAffix.create(&"cooldown_reduction", 6, 0.75),
	]
	return GearDrop.create(
		"gear_ring",
		ItemQuality.Tier.NORMAL,
		"",
		ItemAffixes.create(RolledAffix.create(&"crit_chance", 6, 0.5), affixes, 0, "crypt")
	)


## Ein neuer Spielstand, in dem so viele Ringe warten (als hätte das Lager keinen Platz gehabt).
func _start_with_waiting(count: int) -> void:
	var save_data := SaveData.create_new(game_content)
	var waiting: Array[GearDrop] = []
	for index in count:
		waiting.append(_ring())
	var gear := save_data.meta_progression.gear.with_pending(waiting)
	start_game_with(save_data.with_meta_progression(save_data.meta_progression.with_gear(gear)))


func _row() -> PendingGearRow:
	var row := PendingGearRow.new()
	add_child_autofree(row)
	return row


func test_without_waiting_gear_the_row_is_hidden() -> void:
	start_game_with(SaveData.create_new(game_content))

	var row := _row()

	assert_false(row.visible)
	assert_eq(row.get_text(), "")


func test_the_row_counts_the_waiting_pieces_in_singular_and_plural() -> void:
	_start_with_waiting(1)
	assert_eq(_row().get_text(), "1 gefundenes Ausrüstungsteil wartet auf Platz im Lager")

	_start_with_waiting(2)
	assert_eq(_row().get_text(), "2 gefundene Ausrüstungsteile warten auf Platz im Lager")


func test_placing_puts_the_pieces_into_the_storage_and_hides_the_row() -> void:
	_start_with_waiting(2)
	var row := _row()

	var outcome := GameState.place_pending_gear()

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(GameState.save_data.meta_progression.gear.pending.size(), 0)
	assert_eq(GameState.save_data.meta_progression.gear.pieces.size(), 2)
	assert_false(row.visible, "die Zeile hört auf das Raster")


func test_placing_without_space_changes_nothing_and_says_so() -> void:
	_start_with_waiting(1)
	var holdings := GameState.save_data.holdings
	var filler_index := 0
	while true:
		var addition := holdings.add_equipment_to_storage(
			"gear_ring", "filler-%d" % filler_index, ErrorCodes.GRID_NO_SPACE, "", game_content
		)
		if not addition.is_ok:
			break
		holdings = (addition as HoldingsAddition).holdings
		filler_index += 1
	start_game_with(GameState.save_data.with_holdings(holdings))
	var saves_before := repository.saved_documents.size()

	var outcome := GameState.place_pending_gear()

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.GRID_NO_SPACE)
	assert_eq(GameState.save_data.meta_progression.gear.pending.size(), 1)
	assert_eq(repository.saved_documents.size(), saves_before)
