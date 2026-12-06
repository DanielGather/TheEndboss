extends GutTest

# Neu, ohne TS-Vorlage (PRD Juwelier 8): Mit `features.jewelcrafting = false` geben Rahmen keinen
# Bonus, und das Spiel rechnet trotzdem fehlerfrei. Erwartet (der Helm würfelt +9 Leben,
# `SaveFixture.hat_values`): im Keilrahmen vom Typ Leben (+25 %, PRD_Rahmen_Umrandung) 11,25 mit dem
# Flag, 9,0 ohne.

const LIFE_TYPE: Dictionary[String, String] = {"frame-1": "leben"}

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _active_grid() -> Array[GridItemEntry]:
	return [
		GridFixture.entry("frame-1", "copper_wedge_frame", 0, 0),
		GridFixture.entry("hat-1", "gear_head", 1, 1),
	]


func _final_stats(content: GameContent) -> FinalStats:
	return CharacterStats.compute_final_stats(
		_active_grid(),
		{},
		content,
		{},
		null,
		null,
		LIFE_TYPE,
		{},
		0,
		null,
		SaveFixture.gear_store({"hat-1": SaveFixture.hat_values()})
	)


func _content_with(jewelcrafting_enabled: bool) -> GameContent:
	var content := (load(GAME_CONTENT_PATH) as GameContent).duplicate() as GameContent
	var flags := FeatureFlags.new()
	flags.jewelcrafting = jewelcrafting_enabled
	content.feature_flags = flags
	return content


func _base_hp(content: GameContent) -> float:
	return content.character_config.get_range(Stats.StatKey.MAX_HP).default_value


func test_with_the_feature_on_the_frame_gives_its_bonus() -> void:
	var content := _content_with(true)

	var final_stats := _final_stats(content)

	assert_almost_eq(final_stats.max_hp.total, _base_hp(content) + 11.25, 0.0001)


func test_with_the_feature_off_the_frame_gives_no_bonus() -> void:
	var content := _content_with(false)

	var final_stats := _final_stats(content)

	assert_almost_eq(final_stats.max_hp.total, _base_hp(content) + 9.0, 0.0001)
	assert_eq(final_stats.max_hp.frame_bonus, 0.0)


func test_without_feature_flags_the_frame_still_works() -> void:
	var content := (load(GAME_CONTENT_PATH) as GameContent).duplicate() as GameContent
	content.feature_flags = null

	var final_stats := _final_stats(content)

	assert_almost_eq(final_stats.max_hp.total, _base_hp(content) + 11.25, 0.0001)
