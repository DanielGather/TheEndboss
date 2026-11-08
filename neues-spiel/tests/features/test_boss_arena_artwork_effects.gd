extends ArenaEncounterTestCase

# Neu, ohne Vorbild in TheIdle (PRD Crafting-Qualität 7.4, Etappe 6): Unten im Boss-Kampf zeigt eine
# kleine Leiste die Kunstwerk-Effekte des aktiven Rasters; ein Kunstwerk im Lager zählt nicht. Die
# Effekte wirken noch nicht. Die Leiste verschwindet mit der Entscheidung wie die Fähigkeitenleiste.


func _bar_of(arena: BossArena) -> ArtworkEffectBar:
	return arena.get_node("%ArtworkEffectBar") as ArtworkEffectBar


func _start_with_artwork_in(grid_name: String) -> void:
	var ring := GridItemEntry.create("crafted-0", "copper_ring", 0, 0, 0)
	var entries: Array[GridItemEntry] = [ring]
	var save := SaveData.create_new(game_content)
	save = save.with_active_grid([] as Array[GridItemEntry])
	save = save.with_storage_grid([] as Array[GridItemEntry])
	if grid_name == "active":
		save = save.with_active_grid(entries)
	else:
		save = save.with_storage_grid(entries)
	var qualities: Dictionary[String, int] = {"crafted-0": ItemQuality.Tier.ARTWORK}
	var effects: Dictionary[String, String] = {"crafted-0": "ember_core"}
	start_game_with(save.with_quality_data(qualities, effects, save.quality_pity))


func test_an_artwork_in_the_active_grid_shows_a_chip() -> void:
	_start_with_artwork_in("active")
	var arena := build_arena_with_boss()

	assert_true(_bar_of(arena).visible)
	assert_eq(_bar_of(arena).get_chip_names(), ["Glutkern"] as Array[String])


func test_an_artwork_in_the_storage_shows_nothing() -> void:
	_start_with_artwork_in("storage")
	var arena := build_arena_with_boss()

	assert_false(_bar_of(arena).visible)


func test_the_bar_disappears_with_the_decision() -> void:
	_start_with_artwork_in("active")
	var arena := build_arena_with_boss()
	kill_the_player(arena)

	run_frames(arena, 1, AIM)

	assert_false(_bar_of(arena).visible)
