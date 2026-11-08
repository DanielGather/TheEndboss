extends GameStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 5.1, Etappe 6): `get_active_artwork_effects()` liest
# nur das aktive Raster. Ein Kunstwerk im Lager wirkt nicht (Prüfpunkt von Etappe 6).


func _save_with(grid_name: String) -> SaveData:
	var base := character_with_inventory({})
	var ring := GridItemEntry.create("crafted-0", "copper_ring", 0, 0, 0)
	var entries: Array[GridItemEntry] = [ring]
	var save := base.with_active_grid([] as Array[GridItemEntry])
	save = save.with_storage_grid([] as Array[GridItemEntry])
	if grid_name == "active":
		save = save.with_active_grid(entries)
	else:
		save = save.with_storage_grid(entries)
	var qualities: Dictionary[String, int] = {"crafted-0": ItemQuality.Tier.ARTWORK}
	var effects: Dictionary[String, String] = {"crafted-0": "spark_shield"}
	return save.with_quality_data(qualities, effects, save.quality_pity)


func test_an_artwork_in_the_active_grid_gives_its_effect() -> void:
	start_with(_save_with("active"))

	assert_true(game_state.get_active_artwork_effects().has_effect("spark_shield"))


func test_an_artwork_in_the_storage_gives_no_effect() -> void:
	start_with(_save_with("storage"))

	assert_true(game_state.get_active_artwork_effects().is_empty())


func test_without_a_game_there_are_no_effects() -> void:
	assert_true(game_state.get_active_artwork_effects().is_empty())
