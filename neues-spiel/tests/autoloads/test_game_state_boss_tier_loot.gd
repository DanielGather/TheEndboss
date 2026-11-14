extends GameStateTestCase

# Neu (PRD Balancing-Leiter 7.3): Auf höheren Boss-Stufen kommt das gewählte Beuteteil in der
# Qualität der Stufe ins Lager; Normal bleibt wie bisher (kein Eintrag).


func test_the_claimed_item_gets_the_quality_of_the_tier() -> void:
	start_with(SaveData.create_new(game_content))

	var outcome := game_state.claim_boss_loot("warlock", "warlock_helm", ItemQuality.Tier.GOOD)

	assert_true(outcome.is_ok, "%s: %s" % [outcome.code, outcome.message])
	assert_eq(game_state.save_data.item_qualities["boss-loot-0"], ItemQuality.Tier.GOOD)


func test_a_normal_item_has_no_quality_entry() -> void:
	start_with(SaveData.create_new(game_content))

	game_state.claim_boss_loot("warlock", "warlock_helm")

	assert_false(game_state.save_data.item_qualities.has("boss-loot-0"))
