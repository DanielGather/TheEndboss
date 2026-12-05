extends GameStateTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 5.8, Etappe 5): Verschmelzen über den `GameState` (Juwelier-EP,
# Speichern) und die drei Runen des Händlers.


func test_merging_runes_gives_jewelcrafting_xp_and_saves() -> void:
	start_with(character_with_inventory({"rune_burst_1": 3, "ingot_copper": 1}))
	var xp_before := game_state.save_data.skills.get_progress(Skills.SkillType.JEWELCRAFTING).xp

	var outcome := game_state.merge_runes("rune_burst_1")

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.save_data.holdings.count_of("rune_burst_2"), 1)
	assert_eq(game_state.save_data.holdings.count_of("rune_burst_1"), 0)
	assert_eq(game_state.save_data.holdings.count_of("ingot_copper"), 0)
	assert_eq(
		game_state.save_data.skills.get_progress(Skills.SkillType.JEWELCRAFTING).xp,
		xp_before + game_content.runes.config.merge_xp_reward
	)
	assert_saved_once()
	assert_signal_emit_count(game_state, "inventory_changed", 1)


func test_a_refused_merge_changes_nothing() -> void:
	start_with(character_with_inventory({"rune_burst_1": 2, "ingot_copper": 1}))

	var outcome := game_state.merge_runes("rune_burst_1")

	assert_eq(outcome.code, ErrorCodes.RUNE_MERGE_NOT_POSSIBLE)
	assert_eq(repository.saved_documents.size(), 0)


func test_the_shop_sells_eight_level_one_runes_and_the_skill_runes() -> void:
	var prices: Dictionary[String, int] = {}
	for offer in game_content.shop_config.offers:
		if game_content.get_item(offer.item_id) is RuneItemDef:
			prices[offer.item_id] = offer.price

	# PRD Elemente und Zustände 7 (Etappe 6): dazu Frostwechsel und Blitzwechsel, je 120 Gold.
	assert_eq(
		prices,
		{
			"rune_pierce_1": 120,
			"rune_swift_projectiles_1": 120,
			"rune_heavy_ember_1": 120,
			"rune_frost_conversion_1": 120,
			"rune_lightning_conversion_1": 120,
			# PRD Kettenblitz/Pulsschlag 6 (Etappe 9): je eine Rune für jeden Zauber und die
			# Fertigkeits-Runen (nach dem ersten Sieg über ihren Boss).
			"rune_branching_1": 120,
			"rune_expansion_1": 120,
			"rune_blood_magic_1": 120,
			# PRD Zauber, Auslöser, Runenwörter 4.6 (Etappe 3): die Begleiter-Runen, die nicht aus
			# Truhen fallen.
			"rune_pack_1": 120,
			"rune_burnout_1": 120,
			# Etappe 4: die Fallen-Rune, die nicht aus Truhen fällt.
			"rune_chain_fuse_1": 120,
			"skill_rune_chain_lightning": 300,
			"skill_rune_pulse": 300,
			# PRD Zauber, Auslöser, Runenwörter 4.1 (Etappe 1): die Frostlanze.
			"skill_rune_frost_lance": 300,
			# Etappe 2: der Glutstrahl.
			"skill_rune_ember_beam": 300,
			# Etappe 3: die Glutgeister.
			"skill_rune_ember_spirits": 300,
			# Etappe 4: die Runenmine (PRD 4.7: nur beim Händler, 600 Gold).
			"skill_rune_rune_mine": 600,
		}
	)


func test_a_bought_rune_lands_in_the_storage() -> void:
	var save_data := character_with_inventory({})
	start_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_economy(
				save_data.meta_progression.economy.with_gold(500)
			)
		)
	)
	var rune_offer: ShopOfferDef = null
	for offer in game_content.shop_config.offers:
		if offer.item_id == "rune_pierce_1":
			rune_offer = offer

	var outcome := game_state.buy_offer(rune_offer)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.save_data.holdings.count_of("rune_pierce_1"), 1)
	assert_eq(game_state.get_gold_amount(), 380)


# PRD Zauber, Auslöser, Runenwörter 5.3 (Etappe 11): Auslöser-Runen gibt es nur beim Händler; eine
# gekaufte liegt danach im Lager (250 Gold).
func test_a_bought_trigger_rune_lands_in_the_storage() -> void:
	var save_data := character_with_inventory({})
	start_with(
		save_data.with_meta_progression(
			save_data.meta_progression.with_economy(
				save_data.meta_progression.economy.with_gold(500)
			)
		)
	)
	var trigger_offer: ShopOfferDef = null
	for offer in game_content.shop_config.offers:
		if offer.item_id == "rune_trigger_crit_1":
			trigger_offer = offer

	var outcome := game_state.buy_offer(trigger_offer)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(game_state.save_data.holdings.count_of("rune_trigger_crit_1"), 1)
	assert_eq(game_state.get_gold_amount(), 250)
