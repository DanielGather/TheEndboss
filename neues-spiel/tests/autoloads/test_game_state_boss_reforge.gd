extends GameStateTestCase

# Item-Umbau Teil 3, Etappen 2 und 3 (PRD Boss-Ressourcen und Unikate 4.1): die vier Schritte mit
# Boss-Ressourcen über den `GameState`. Der Helm der Tests ("hat-1", Grundwert Leben T6,
# Lebensregeneration T6) kommt aus der Krypta und liegt im aktiven Raster; ein Deathknight-Helm
# ("source-1", Frostschaden T1, Wurf 0,7) liegt im Lager. Gespeichert wird je Schritt einmal; der
# Spielstand lädt danach wieder. Auswählen bucht die Seite beim Zeigen und hält die Optionen nur im
# Speicher.

const SOURCE: String = "source-1"


func before_each() -> void:
	super.before_each()
	game_state.reforge_rng.seed = 21


func _start(inventory: Dictionary[String, int]) -> void:
	start_with(_save_with_both_helms(inventory))


## Der Helm der Tests aus der Krypta im aktiven Raster, der Deathknight-Helm im Lager.
func _save_with_both_helms(inventory: Dictionary[String, int]) -> SaveData:
	var save := character_with_hat_in_the_active_grid(inventory)
	var hat := save.meta_progression.gear.get_affixes(HAT)
	save = SaveFixture.with_affixes(
		save, HAT, ItemAffixes.create(hat.base_value, hat.affixes, hat.socket_count, "crypt")
	)
	var knight_helm := SaveFixture.rolled_piece(
		&"barrier", 1, 0.5, [SaveFixture.rolled(&"frost_damage", 1, 0.7)], 0, "deathknight"
	)
	return SaveFixture.with_gear_piece(save, SOURCE, "gear_head", knight_helm, false, game_content)


func _hat() -> ItemAffixes:
	return game_state.save_data.meta_progression.gear.get_affixes(HAT)


func _assert_reloads_unchanged() -> void:
	var document := game_state.save_data.to_dict()
	var loaded := SaveData.from_dict(SaveFixture.through_json(document), game_content)
	assert_true(loaded.is_ok, loaded.message)
	if loaded.is_ok:
		assert_eq((loaded as LoadedSave).save_data.to_dict(), document)


func test_afterglow_pays_one_spark_and_saves() -> void:
	_start({"hell_spark": 1})

	var outcome := game_state.afterglow(HAT)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(_hat().to_dict(), (outcome as ReforgePlan).affixes_after.to_dict())
	assert_eq(_hat().affixes[0].tier, 6)
	assert_eq(game_state.save_data.holdings.count_of("hell_spark"), 0)
	assert_saved_once()
	assert_signal_emitted(game_state, "stats_changed")
	_assert_reloads_unchanged()


func test_afterglow_without_a_spark_changes_nothing() -> void:
	_start({})

	assert_rejected_without_effect(
		game_state.afterglow(HAT), ErrorCodes.REFORGE_NO_MATERIAL, game_state.save_data
	)


func test_hold_keeps_the_affix_and_pays_seal_essence_and_ingots() -> void:
	_start({"frost_seal": 1, "essence_small": 1, "ingot_copper": 2})
	var held := _hat().affixes[0].to_dict()

	assert_eq(
		game_state.get_hold_cost(HAT, "essence_small"),
		{"essence_small": 1, "ingot_copper": 2, "frost_seal": 1} as Dictionary[String, int]
	)
	var outcome := game_state.hold_and_reroll(HAT, "essence_small", 0)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(_hat().affixes[0].to_dict(), held)
	assert_eq(_hat().affixes.size(), 2, "der zweite Platz wird gefüllt")
	for item_id: String in ["frost_seal", "essence_small", "ingot_copper"]:
		assert_eq(game_state.save_data.holdings.count_of(item_id), 0, item_id)
	assert_saved_once()
	_assert_reloads_unchanged()


func test_transfer_moves_the_affix_and_the_source_crumbles() -> void:
	_start({"bound_soul": 1})

	assert_eq(
		game_state.get_transferred_affix(HAT, SOURCE, 0).to_dict(),
		{"affix": "frost_damage", "tier": 4, "t": 0.7}
	)
	var outcome := game_state.transfer_affix(HAT, SOURCE, 0, 0)

	assert_true(outcome.is_ok, outcome.message)
	assert_eq(_hat().affixes[0].to_dict(), {"affix": "frost_damage", "tier": 4, "t": 0.7})
	assert_false(game_state.save_data.holdings.has_instance(SOURCE))
	assert_null(game_state.save_data.meta_progression.gear.get_affixes(SOURCE))
	assert_eq(game_state.save_data.holdings.count_of("bound_soul"), 0)
	assert_saved_once()
	_assert_reloads_unchanged()


func test_transfer_with_the_free_workbench_still_removes_the_source() -> void:
	_start({})
	game_state.debug_free_reforge = true

	var outcome := game_state.transfer_affix(HAT, SOURCE, 0, 0)

	assert_true(outcome.is_ok, outcome.message)
	assert_false(game_state.save_data.holdings.has_instance(SOURCE))
	_assert_reloads_unchanged()


func test_the_choice_uses_the_page_when_shown_and_keeps_the_options_in_memory() -> void:
	_start({"forbidden_page": 1})
	var before := _hat().to_dict()

	var shown := game_state.reveal_affix_choice(HAT, 0)

	assert_true(shown.is_ok, shown.message)
	assert_eq(game_state.save_data.holdings.count_of("forbidden_page"), 0)
	assert_eq(_hat().to_dict(), before, "noch nichts gewählt")
	assert_saved_once()
	assert_signal_emitted(game_state, "affix_choice_changed")
	var pending := game_state.get_pending_affix_choice()
	assert_not_null(pending)
	assert_eq(pending.options.size(), 3)
	# Ein neu geladener Spielstand kennt die Optionen nicht: der alte Affix bleibt.
	assert_false(game_state.save_data.to_dict().has("affix_choice"))


func test_picking_an_option_replaces_the_affix_for_free() -> void:
	_start({"forbidden_page": 1})
	var offer := game_state.reveal_affix_choice(HAT, 0) as AffixChoiceOffer

	var picked := game_state.pick_affix_choice(1)

	assert_true(picked.is_ok, picked.message)
	assert_eq(_hat().affixes[0].to_dict(), offer.options[1].to_dict())
	assert_null(game_state.get_pending_affix_choice())
	assert_eq(game_state.pick_affix_choice(0).code, ErrorCodes.REFORGE_CHOICE_EXPIRED)
	_assert_reloads_unchanged()


func test_keeping_the_old_affix_still_costs_the_page() -> void:
	_start({"forbidden_page": 1})
	var before := _hat().to_dict()
	game_state.reveal_affix_choice(HAT, 0)

	game_state.keep_old_affix()

	assert_null(game_state.get_pending_affix_choice())
	assert_eq(_hat().to_dict(), before)
	assert_eq(game_state.save_data.holdings.count_of("forbidden_page"), 0)


func test_a_changed_piece_lets_the_choice_expire() -> void:
	_start({"forbidden_page": 1, "hell_spark": 1})
	game_state.reveal_affix_choice(HAT, 0)

	game_state.afterglow(HAT)

	assert_null(game_state.get_pending_affix_choice())
	assert_eq(game_state.pick_affix_choice(0).code, ErrorCodes.REFORGE_CHOICE_EXPIRED)


func test_a_second_page_waits_until_the_shown_choice_is_decided() -> void:
	_start({"forbidden_page": 2})
	game_state.reveal_affix_choice(HAT, 0)
	var expected := (
		"Wähle zuerst eine der gezeigten Optionen oder behalte den alten Affix."
	)

	var check := game_state.check_affix_choice(HAT, 1)
	var second := game_state.reveal_affix_choice(HAT, 1)

	assert_eq(check.code, ErrorCodes.REFORGE_CHOICE_PENDING)
	assert_eq(check.message, expected)
	assert_eq(second.code, ErrorCodes.REFORGE_CHOICE_PENDING)
	assert_eq(game_state.save_data.holdings.count_of("forbidden_page"), 1, "nur eine Seite weg")
	game_state.keep_old_affix()
	assert_true(game_state.check_affix_choice(HAT, 0).is_ok)


func test_a_source_from_the_active_grid_leaves_the_grid_and_the_stats() -> void:
	# Umgekehrt: Der Helm im Raster ist die Quelle, der Deathknight-Helm im Lager das Ziel.
	_start({"bound_soul": 1})

	var outcome := game_state.transfer_affix(SOURCE, HAT, 0, 0)

	assert_true(outcome.is_ok, outcome.message)
	assert_false(game_state.save_data.holdings.has_instance(HAT))
	for grid_entry in game_state.save_data.active_grid:
		assert_ne(grid_entry.instance_id, HAT)
	assert_signal_emitted(game_state, "grid_changed")
	assert_signal_emitted(game_state, "stats_changed")
	assert_eq(
		game_state.save_data.meta_progression.gear.get_affixes(SOURCE).affixes[0].affix_id,
		&"life_regen"
	)
	_assert_reloads_unchanged()
