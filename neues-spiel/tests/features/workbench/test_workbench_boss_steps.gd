extends WorkbenchTestCase

# Item-Umbau Teil 3, Etappen 2 und 3 (PRD Boss-Ressourcen und Unikate 4.1): die vier Schritte mit
# Boss-Ressource in der Werkbank. Erwartet von Hand aus PRD und Configs: jeder kostet 1 seiner
# Ressource (Festhalten dazu 1 Essenz und 2 Kupferbarren für den Krypta-Helm); Nachglühen behält
# Affixe und Tiers, Festhalten den gewählten Affix, Übertragen setzt den Affix der Quelle an den
# gewählten Platz (die Quelle zerfällt), Auswählen zeigt 3 Optionen im alten Tier (T6) und
# verbraucht die Seite schon dabei. Der Deathknight-Helm "knight-1" (Frostschaden T1) liegt im
# Lager; die Herkunfts-Grenze der Krypta deckelt ihn am Helm auf T4.

const KNIGHT: String = "knight-1"


func _start_with_knight(materials: Dictionary[String, int]) -> void:
	start_workbench(materials)
	var knight_helm := SaveFixture.rolled_piece(
		&"barrier", 1, 0.5, [SaveFixture.rolled(&"frost_damage", 1, 0.7)], 0, "deathknight"
	)
	var save := SaveFixture.with_gear_piece(
		GameState.save_data, KNIGHT, "gear_head", knight_helm, false, game_content
	)
	start_game_with(save)


func _node(panel: WorkbenchPanel, unique_name: String) -> Control:
	return panel.get_node("%" + unique_name) as Control


func _affix_rows(panel: WorkbenchPanel) -> Array[String]:
	return panel.get_affix_block().get_row_texts().slice(1)


func test_afterglow_keeps_affixes_and_tiers_and_burns_every_row() -> void:
	start_workbench({"hell_spark": 1})
	var panel := panel_with_hat(&"afterglow")

	assert_eq(panel.get_cost_texts(), ["Höllenfunke: 1 nötig, 1 vorhanden"] as Array[String])
	assert_string_starts_with(
		panel.get_info_texts()[0], "Affixe, Tiers, Qualität und Sockel bleiben"
	)
	panel.get_action_button().pressed.emit()

	assert_eq(hat_affixes().base_value.tier, 6)
	assert_eq(hat_affixes().affixes[0].affix_id, &"life_regen")
	assert_eq(hat_affixes().affixes[0].tier, 6)
	assert_eq(GameState.save_data.holdings.count_of("hell_spark"), 0)
	assert_eq(
		panel.get_result_text(), "Neue Werte in denselben Tiers. Die alten stehen blass darunter."
	)
	var rows := panel.get_affix_block().get_rows()
	assert_true(rows[0].material is ShaderMaterial, "auch der Grundwert brennt ab")
	assert_true(panel.get_show().is_running())


func test_afterglow_without_a_spark_names_what_is_missing() -> void:
	start_workbench()

	var panel := panel_with_hat(&"afterglow")

	assert_true(panel.get_action_button().disabled)
	assert_eq(panel.get_reason_text(), "Es fehlt: 1 × Höllenfunke.")


func test_hold_offers_each_affix_and_keeps_the_chosen_one_standing() -> void:
	start_workbench({"frost_seal": 1, "essence_small": 1, "ingot_copper": 2})
	var panel := panel_with_hat(&"hold")
	var step := panel.get_step(&"hold") as WorkbenchHoldStep
	var held_row := _affix_rows(panel)[0]

	assert_eq(step.get_place_texts(), [held_row] as Array[String])
	assert_eq(panel.get_info_texts()[0], "Bleibt: " + held_row)
	assert_eq(
		panel.get_cost_texts(),
		(
			[
				"Kleine Essenz: 1 nötig, 1 vorhanden",
				"Kupferbarren: 2 nötig, 2 vorhanden",
				"Frostsiegel: 1 nötig, 1 vorhanden",
			]
			as Array[String]
		)
	)
	panel.get_action_button().pressed.emit()

	assert_eq(hat_affixes().affixes[0].to_dict(), crypt_hat().affixes[0].to_dict())
	assert_eq(hat_affixes().affixes.size(), 2)
	assert_null(panel.get_affix_block().get_rows()[1].material, "die gehaltene Zeile bleibt stehen")
	panel.get_show().advance(panel.ui_config.dissolve_s)
	var rows := panel.get_affix_block().get_rows()
	assert_null(rows[1].material, "auch beim Erscheinen")
	assert_true(rows[2].material is ShaderMaterial, "die neue Zeile setzt sich zusammen")
	assert_eq(panel.get_result_text(), held_row + " ist geblieben, der Rest ist neu.")


func test_hold_without_a_seal_names_what_is_missing() -> void:
	start_workbench({"essence_small": 1, "ingot_copper": 2})

	var panel := panel_with_hat(&"hold")

	assert_eq(panel.get_reason_text(), "Es fehlt: 1 × Frostsiegel.")


func test_transfer_waits_for_a_source_and_a_right_click_brings_it() -> void:
	_start_with_knight({"bound_soul": 1})
	var panel := panel_with_hat(&"transfer")
	var step := panel.get_step(&"transfer") as WorkbenchTransferStep

	assert_eq(panel.get_reason_text(), "Lege zuerst eine Quelle dazu.")
	panel.select_piece(KNIGHT)

	assert_eq(panel.get_piece_id(), HAT, "das Stück der Werkbank bleibt")
	assert_eq(step.get_source_id(), KNIGHT)
	assert_eq(panel.get_reason_text(), "")
	var info := panel.get_info_texts()
	assert_string_starts_with(info[0], "Ergebnis: ")
	assert_string_contains(info[0], "Frostschaden")
	assert_string_contains(info[0], "T4")
	assert_eq(info[1], "Die Herkunfts-Grenze des Ziels deckelt T1 auf T4.")
	assert_eq(info[2], "Die Quelle zerfällt und gibt nichts zurück.")
	assert_eq(panel.get_cost_texts(), ["Gebundene Seele: 1 nötig, 1 vorhanden"] as Array[String])


func test_transfer_asks_first_then_the_source_crumbles() -> void:
	_start_with_knight({"bound_soul": 1})
	var panel := panel_with_hat(&"transfer")
	var step := panel.get_step(&"transfer") as WorkbenchTransferStep
	step.select_source(KNIGHT)

	panel.get_action_button().pressed.emit()

	assert_string_ends_with(
		(_node(panel, "ConfirmLabel") as Label).text,
		"zerfällt dabei und gibt nichts zurück, auch kein Material. Trotzdem übertragen?"
	)
	assert_eq(GameState.save_data.holdings.count_of("bound_soul"), 1, "erst nach der Frage")
	(_node(panel, "ConfirmButton") as Button).pressed.emit()

	assert_eq(hat_affixes().affixes[0].to_dict(), {"affix": "frost_damage", "tier": 4, "t": 0.7})
	assert_false(GameState.save_data.holdings.has_instance(KNIGHT))
	assert_eq(step.get_source_id(), "", "die Quelle ist weg")
	assert_string_ends_with(
		panel.get_result_text(), "sitzt jetzt am Stück. Die Quelle ist zerfallen."
	)


func test_a_source_of_another_slot_is_refused_with_its_reason() -> void:
	start_workbench({"bound_soul": 1})
	var panel := panel_with_hat(&"transfer")

	panel.select_piece(GLOVES)

	assert_eq((panel.get_step(&"transfer") as WorkbenchTransferStep).get_source_id(), GLOVES)
	assert_true(panel.get_action_button().disabled)
	assert_ne(panel.get_reason_text(), "")


func test_the_choice_shows_three_options_and_spends_the_page_at_once() -> void:
	start_workbench({"forbidden_page": 1})
	var panel := panel_with_hat(&"choose")
	var step := panel.get_step(&"choose") as WorkbenchChoiceStep

	assert_eq(panel.get_info_texts()[0], "Tier der Optionen: T6")
	assert_eq(panel.get_action_button().text, "Auswählen")
	panel.get_action_button().pressed.emit()

	assert_eq(GameState.save_data.holdings.count_of("forbidden_page"), 0)
	assert_eq(step.get_option_texts().size(), 3)
	for option_text in step.get_option_texts():
		assert_string_contains(option_text, "(T6")
	assert_eq(hat_affixes().to_dict(), crypt_hat().to_dict(), "noch nichts übernommen")
	assert_eq(panel.get_action_button().text, "Option übernehmen")
	assert_eq(panel.get_reason_text(), "Wähle zuerst eine der Optionen.")
	assert_eq(panel.get_cost_texts(), [] as Array[String])
	assert_eq(panel.get_show().get_phase(), WorkbenchShow.Phase.PULSE, "die Optionen leuchten auf")


func test_picking_an_option_replaces_only_that_affix() -> void:
	start_workbench({"forbidden_page": 1})
	var panel := panel_with_hat(&"choose")
	var step := panel.get_step(&"choose") as WorkbenchChoiceStep
	panel.get_action_button().pressed.emit()
	var offered := GameState.get_pending_affix_choice().options[2]
	var picked_text := step.get_option_texts()[2]

	step.pick_option(2)
	panel.get_action_button().pressed.emit()

	assert_eq(hat_affixes().affixes[0].to_dict(), offered.to_dict())
	assert_eq(hat_affixes().base_value.to_dict(), crypt_hat().base_value.to_dict())
	panel.get_show().skip()
	assert_eq(_affix_rows(panel)[0], picked_text)
	assert_eq(panel.get_result_text(), picked_text + " ersetzt den alten Affix.")
	assert_eq(step.get_option_texts(), [] as Array[String])
	assert_eq(panel.get_action_button().text, "Auswählen")


func test_keeping_the_old_affix_closes_the_options() -> void:
	start_workbench({"forbidden_page": 1})
	var panel := panel_with_hat(&"choose")
	var step := panel.get_step(&"choose") as WorkbenchChoiceStep
	panel.get_action_button().pressed.emit()

	step.keep_old_affix()

	assert_eq(step.get_option_texts(), [] as Array[String])
	assert_eq(hat_affixes().to_dict(), crypt_hat().to_dict())
	assert_eq(panel.get_reason_text(), "Es fehlt: 1 × Verbotene Seite.")


func test_a_corrupted_piece_locks_all_four_steps() -> void:
	start_workbench(
		{"hell_spark": 1, "frost_seal": 1, "bound_soul": 1, "forbidden_page": 1},
		ItemQuality.Tier.NORMAL,
		true
	)
	var panel := panel_with_hat(&"afterglow")

	for action_id: StringName in [&"afterglow", &"hold", &"transfer", &"choose"]:
		panel.select_action(action_id)
		if action_id == &"transfer":
			(panel.get_step(&"transfer") as WorkbenchTransferStep).select_source(GLOVES)
		assert_true(panel.get_action_button().disabled, String(action_id))
		assert_eq(
			panel.get_reason_text(),
			"Das Stück ist verderbt; seine Affixe stehen fest.",
			String(action_id)
		)
