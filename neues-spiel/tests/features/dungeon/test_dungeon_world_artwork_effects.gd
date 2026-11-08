extends DungeonWorldTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 7.4, Etappe 6): Im Charakterfenster (Tab) steht ein
# Abschnitt "Kunstwerk-Effekte" mit den Effekten der Kunstwerke im aktiven Raster, mit Erklärung.
# Ein Kunstwerk im Lager zählt nicht, ohne Kunstwerk fehlt der Abschnitt. Die Effekte wirken noch
# nicht (Etappe 7 bis 9).


func _window_of(world: DungeonWorld) -> RunStatsWindow:
	return world.get_node("%RunStatsWindow") as RunStatsWindow


func _open(window: RunStatsWindow) -> void:
	var event := InputEventAction.new()
	event.action = &"run_stats"
	event.pressed = true
	window._input(event)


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
	var effects: Dictionary[String, String] = {"crafted-0": "twin_fire"}
	start_game_with(save.with_quality_data(qualities, effects, save.quality_pity))


func test_an_artwork_in_the_active_grid_shows_its_effect_in_the_window() -> void:
	_start_with_artwork_in("active")
	without_waves()
	var world := build_world()
	var window := _window_of(world)

	_open(window)

	var texts := window.get_line_texts()
	assert_has(texts, "Kunstwerk-Effekte")
	var description := game_content.artwork_effect_pool.get_effect("twin_fire").describe()
	assert_has(texts, "Zwillingsfeuer: " + description)


func test_an_artwork_in_the_storage_shows_nothing() -> void:
	_start_with_artwork_in("storage")
	without_waves()
	var world := build_world()
	var window := _window_of(world)

	_open(window)

	assert_does_not_have(window.get_line_texts(), "Kunstwerk-Effekte")


func test_without_an_artwork_the_section_is_missing() -> void:
	without_waves()
	var world := build_world()
	var window := _window_of(world)

	_open(window)

	assert_does_not_have(window.get_line_texts(), "Kunstwerk-Effekte")
