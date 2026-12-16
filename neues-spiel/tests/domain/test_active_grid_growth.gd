extends GutTest

# Neu, ohne TS-Vorlage (PRD Gold 3.4b, Etappe 6): das aktive Raster wächst durch Boss-Siege. 8 × 6
# Felder; alle drei Bosse auf Stufe 1: 8 × 7, alle auf Stufe 4: 8 × 8.

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func _records(tiers: Dictionary[String, int]) -> Dictionary[String, BossRecord]:
	var records: Dictionary[String, BossRecord] = {}
	for boss_id in tiers:
		var wins := 1 if tiers[boss_id] > 0 else 0
		records[boss_id] = BossRecord.create(
			1, wins, BossRecord.NO_BEST_TIME_MS, 0, "", tiers[boss_id]
		)
	return records


func _save(warlock: int, deathknight: int, soul_shepherd: int) -> SaveData:
	return (
		SaveData
		. create_new(_content)
		. with_boss_records(
			_records(
				{
					"warlock": warlock,
					"deathknight": deathknight,
					"soul_shepherd": soul_shepherd,
					"new_boss": 0
				}
			)
		)
		. with_growth(_content)
	)


func _rows(save_data: SaveData) -> int:
	return save_data.holdings.get_container_def(ContainerIds.ACTIVE, _content).size.y


func _goal(save_data: SaveData) -> String:
	return ActiveGridGrowth.describe_next_goal(
		save_data.boss_records,
		_content.inventory_grid_config.active_grid_growth,
		_content.dungeon.info_ui.boss_conditions
	)


func test_every_boss_has_to_reach_the_tier() -> void:
	assert_eq(_rows(SaveData.create_new(_content)), 6)
	assert_eq(_rows(_save(5, 5, 0)), 6)
	assert_eq(_rows(_save(1, 1, 1)), 7)
	assert_eq(_rows(_save(4, 4, 3)), 7)
	assert_eq(_rows(_save(4, 5, 4)), 8, "ein neuer Boss ohne Sieg ändert nichts")


func test_the_next_goal_is_named_with_its_progress() -> void:
	assert_eq(_goal(_save(2, 0, 0)), "Bosse besiegt (auch ohne Bedingung): 1 / 3 (dann +1 Zeile)")
	assert_eq(_goal(_save(4, 1, 1)), "Bosse besiegt (ab 3 Bedingungen): 1 / 3 (dann +1 Zeile)")
	assert_eq(_goal(_save(4, 4, 4)), "")


func test_an_item_in_the_new_row_survives_loading_and_leaves_without_the_victories() -> void:
	var entry := GridItemEntry.create("hat", "gear_head", 0, 5, 0)
	var save_data := _save(1, 1, 1).with_active_grid([entry] as Array[GridItemEntry])
	save_data = save_data.with_boss_records(
		_records({"warlock": 1, "deathknight": 1, "soul_shepherd": 1})
	)
	var document: Dictionary = SaveFixture.through_json(save_data.to_dict())

	var kept := SaveData.from_dict(document, _content)
	document["boss_records"] = {}
	var moved := SaveData.from_dict(document, _content)

	assert_true(kept.is_ok, kept.message)
	assert_eq((kept as LoadedSave).save_data.active_grid[0].row, 5)
	assert_true(moved.is_ok, moved.message)
	assert_eq((moved as LoadedSave).save_data.active_grid[0].row, 0)
