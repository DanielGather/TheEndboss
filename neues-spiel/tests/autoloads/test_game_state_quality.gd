extends GameStateTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 3 und 8, Etappe 3): die Qualität im `GameState`. Seit
# dem Abbau des Schmucks (06.12.2026) stellt der Juwelier nur noch Rahmen her, und ein Rahmen
# bekommt nie eine Qualität: Er speichert keine, lässt den Mitleids-Zähler stehen und verbraucht
# keine erzwungene Qualität. Dazu die Dev-Werkzeuge, soweit sie ohne Schmuck etwas tun: Qualität
# erzwingen (Prüfung des Effekts), Verteilung würfeln (leer), Mitleids-Zähler zurücksetzen.

const TIER := ItemQuality.Tier


func _start_rich(pity_counter: int = 0) -> void:
	var pity: Dictionary[Skills.SkillType, int] = {}
	if pity_counter > 0:
		pity[Skills.SkillType.JEWELCRAFTING] = pity_counter
	start_with(
		character_with_inventory({"ingot_copper": 100}).with_quality_data(
			{} as Dictionary[String, int], {} as Dictionary[String, String], pity
		)
	)
	game_state.quality_rng.seed = 123


# Herstellen eines Rahmens


func test_crafting_a_frame_stores_no_quality_and_keeps_the_pity() -> void:
	_start_rich(12)

	var outcome := game_state.craft_jewelcrafting_recipe("craft_copper_setting_frame")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.save_data.item_qualities, {})
	assert_eq(game_state.get_quality_pity(Skills.SkillType.JEWELCRAFTING), 12)


# Dev: Qualität erzwingen


func test_a_frame_does_not_use_up_a_forced_quality() -> void:
	_start_rich()
	game_state.debug_force_next_quality(TIER.GOOD, "")

	game_state.craft_jewelcrafting_recipe("craft_copper_setting_frame")

	assert_true(game_state.has_forced_quality())


func test_a_forced_artwork_needs_a_known_effect() -> void:
	_start_rich()

	var without_effect := game_state.debug_force_next_quality(TIER.ARTWORK, "")
	var unknown_effect := game_state.debug_force_next_quality(TIER.ARTWORK, "blitzschlag")
	var valid := game_state.debug_force_next_quality(TIER.ARTWORK, "melting_point")

	assert_eq(without_effect.code, ErrorCodes.SAVE_INVALID_ARTWORK_EFFECT)
	assert_eq(unknown_effect.code, ErrorCodes.SAVE_INVALID_ARTWORK_EFFECT)
	assert_true(valid.is_ok)


# Dev: Verteilung würfeln


func test_rolling_a_frame_or_an_unknown_recipe_gives_an_empty_distribution() -> void:
	_start_rich()

	assert_eq(game_state.debug_roll_distribution("craft_copper_setting_frame", 100), {})
	assert_eq(game_state.debug_roll_distribution("craft_nothing", 100), {})


# Dev: Mitleids-Zähler


func test_the_pity_counter_can_be_reset() -> void:
	_start_rich(7)
	assert_eq(game_state.get_quality_pity(Skills.SkillType.JEWELCRAFTING), 7)

	var outcome := game_state.debug_reset_quality_pity(Skills.SkillType.JEWELCRAFTING)

	assert_true(outcome.is_ok)
	assert_eq(game_state.get_quality_pity(Skills.SkillType.JEWELCRAFTING), 0)


func test_without_a_game_the_dev_tools_refuse() -> void:
	assert_eq(
		game_state.debug_reset_quality_pity(Skills.SkillType.JEWELCRAFTING).code,
		ErrorCodes.GAME_STATE_NOT_LOADED
	)
	assert_eq(
		game_state.debug_force_next_quality(TIER.GOOD, "").code, ErrorCodes.GAME_STATE_NOT_LOADED
	)
