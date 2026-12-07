extends WorkbenchTestCase

# Neu (PRD Item-Umschmieden 7, Etappe 4): die Werkbank im Schmiede-Fenster. Links das Stück mit
# Grundwert und Affixen, rechts die Schritte aus der `ReforgeConfig` mit Kosten und Vorrat; ein
# gesperrter Schritt nennt den Grund (Meldung des `check_*`). Erwartet von Hand aus PRD und Configs:
# Mittel T6–T5 im Verhältnis 2 : 1 (67 % : 33 %), Glorreich T2–T1 auf einem Krypta-Stück ergibt T4,
# ein Wurf kostet 1 Essenz und 2 Kupferbarren, der zweite Sockel 2 Geisteressenzen, der
# Qualitäts-Wurf 3 Knochenstaub; ab Meisterwerk fragt die Werkbank nach.


func test_the_steps_come_from_the_config_in_its_order_and_each_has_a_handler() -> void:
	start_workbench()

	var panel := build_panel()

	assert_eq(
		panel.get_action_ids(),
		[
			&"reroll",
			&"add_socket",
			&"reroll_quality",
			&"afterglow",
			&"hold",
			&"transfer",
			&"choose",
			&"corrupt",
		]
	)
	assert_eq(
		panel.get_action_names(),
		(
			[
				"Neu würfeln",
				"Sockel hinzufügen",
				"Qualität neu würfeln",
				"Nachglühen",
				"Festhalten",
				"Übertragen",
				"Auswählen",
				"Verderben",
			]
			as Array[String]
		)
	)
	for action in game_content.reforge_config.actions:
		assert_not_null(WorkbenchStep.create(action, panel.ui_config), String(action.id))


func test_without_a_piece_the_step_is_disabled_and_says_why() -> void:
	start_workbench({"essence_small": 1, "ingot_copper": 2})

	var panel := build_panel()

	assert_eq(panel.get_piece_id(), "")
	assert_true(panel.get_action_button().disabled)
	assert_eq(panel.get_reason_text(), "Lege zuerst ein Stück in die Werkbank.")
	assert_false(panel.get_affix_block().visible)


func test_a_chosen_piece_shows_its_values_sockets_and_origin_cap() -> void:
	start_workbench()

	var panel := panel_with_hat()

	assert_eq(panel.get_piece_id(), HAT)
	assert_eq(panel.get_affix_block().get_row_texts().size(), 2, "Grundwert und ein Affix")
	assert_eq(
		panel.get_piece_texts(),
		["Helm", "Sockel: 1 von 4", "Herkunfts-Grenze: höchstens T4"] as Array[String]
	)
	assert_false(panel.get_before_block().visible, "noch kein Wurf")


func test_a_piece_without_values_is_not_taken() -> void:
	start_workbench()
	var panel := build_panel()

	panel.select_piece("ore-not-there")

	assert_eq(panel.get_piece_id(), "")
	assert_false(panel.can_take_piece(STARTER_HAT), "Starter-Helm ohne Werte")
	assert_true(panel.can_take_piece(HAT))


func test_the_essences_show_owned_count_and_effective_window() -> void:
	start_workbench({"essence_medium": 2})

	var panel := panel_with_hat()

	var texts := reroll_step(panel).get_option_texts()
	assert_eq(texts.size(), 6)
	assert_eq(texts[1], "Mittel · T6–T5\n2 vorhanden")
	assert_eq(texts[5], "Glorreich · T4\n0 vorhanden", "Krypta deckelt auf T4")
	assert_eq(reroll_step(panel).get_selected_essence_id(), "essence_medium", "erste im Besitz")


func test_the_window_and_the_chances_stand_before_the_roll() -> void:
	start_workbench({"essence_medium": 2, "ingot_copper": 3})

	var panel := panel_with_hat()

	assert_eq(
		panel.get_info_texts(),
		["Tier-Fenster: T6–T5", "Je Affix: T6 67 % · T5 33 %"] as Array[String]
	)
	assert_eq(
		panel.get_cost_texts(),
		(
			["Mittlere Essenz: 1 nötig, 2 vorhanden", "Kupferbarren: 2 nötig, 3 vorhanden"]
			as Array[String]
		)
	)
	assert_false(panel.get_action_button().disabled)


func test_a_capped_essence_says_that_the_origin_caps_it() -> void:
	start_workbench({"essence_glorious": 1})
	var panel := panel_with_hat()

	reroll_step(panel).select_essence("essence_glorious")

	assert_eq(
		panel.get_info_texts(),
		(
			[
				"Tier-Fenster: T4",
				"Die Herkunft deckelt das Fenster der Essenz (T2–T1).",
				"Je Affix: T4 100 %",
			]
			as Array[String]
		)
	)


func test_too_few_ingots_disable_the_step_with_the_message_of_the_check() -> void:
	start_workbench({"essence_small": 1, "ingot_copper": 1})

	var panel := panel_with_hat()

	assert_true(panel.get_action_button().disabled)
	assert_eq(panel.get_reason_text(), GameState.check_reroll(HAT, "essence_small").message)
	assert_ne(panel.get_reason_text(), "")


func test_a_piece_that_cannot_be_reforged_names_the_reason() -> void:
	start_workbench({"essence_small": 1, "ingot_copper": 2})
	var panel := build_panel()

	panel.select_piece(SHOULDERS)

	assert_true(panel.get_action_button().disabled)
	assert_eq(panel.get_reason_text(), GameState.check_reroll(SHOULDERS, "essence_small").message)


func test_a_reroll_pays_shows_the_old_rows_pale_and_keeps_the_focus() -> void:
	start_workbench({"essence_medium": 2, "ingot_copper": 4})
	var panel := panel_with_hat()
	var old_rows := panel.get_affix_block().get_row_texts()
	panel.get_action_button().grab_focus()

	panel.get_action_button().pressed.emit()
	panel.get_show().skip()

	assert_eq(GameState.save_data.holdings.count_of("essence_medium"), 1)
	assert_eq(GameState.save_data.holdings.count_of("ingot_copper"), 2)
	assert_true(panel.get_before_block().visible)
	assert_eq(panel.get_before_block().get_row_texts(), old_rows)
	assert_eq(panel.get_affix_block().get_row_texts().size(), 3, "Grundwert und zwei Affixe")
	assert_eq(panel.get_result_text(), "Neue Affixe. Die alten stehen blass darunter.")
	assert_true(panel.get_action_button().has_focus(), "mehrmals würfeln ohne Maus")
	assert_eq(panel.get_cost_texts()[0], "Mittlere Essenz: 1 nötig, 1 vorhanden")


func test_the_old_rows_stand_under_before_only_once_they_have_dissolved() -> void:
	start_workbench({"essence_medium": 2, "ingot_copper": 4})
	var panel := panel_with_hat()

	panel.get_action_button().pressed.emit()

	assert_false(panel.get_before_block().visible, "die alten Zeilen lösen sich noch auf")
	panel.get_show().advance(panel.ui_config.dissolve_s + 0.01)
	assert_true(panel.get_before_block().visible)


func test_pressing_again_during_the_show_ends_it_and_rolls_again() -> void:
	start_workbench({"essence_medium": 2, "ingot_copper": 4})
	var panel := panel_with_hat()

	panel.get_action_button().pressed.emit()
	assert_true(panel.get_show().is_running())
	panel.get_action_button().pressed.emit()

	assert_eq(GameState.save_data.holdings.count_of("essence_medium"), 0, "zwei Würfe")
	assert_true(panel.get_show().is_running(), "der zweite Wurf spielt")


func test_with_reduced_motion_the_result_stands_at_once() -> void:
	start_workbench({"essence_medium": 1, "ingot_copper": 2})
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))
	var panel := panel_with_hat()

	panel.get_action_button().pressed.emit()

	assert_false(panel.get_show().is_running())
	assert_eq(panel.get_affix_block().get_row_texts().size(), 3)


func test_a_socket_shows_its_cost_and_the_change() -> void:
	start_workbench({"spirit_essence": 3})
	var panel := panel_with_hat(&"add_socket")

	assert_eq(panel.get_cost_texts(), ["Geisteressenz: 2 nötig, 3 vorhanden"] as Array[String])
	panel.get_action_button().pressed.emit()

	assert_eq(hat_affixes().socket_count, 2)
	assert_eq(panel.get_result_text(), "Sockel: 1 → 2")
	assert_true(panel.get_piece_texts().has("Sockel: 2 von 4"))
	assert_false(panel.get_before_block().visible, "die Affixe sind dieselben")


func test_a_type_without_sockets_names_the_reason() -> void:
	start_workbench({"spirit_essence": 3})
	var panel := build_panel()
	panel.select_piece(GLOVES)

	panel.select_action(&"add_socket")

	assert_true(panel.get_action_button().disabled)
	assert_eq(panel.get_reason_text(), GameState.check_add_socket(GLOVES).message)


func test_a_quality_roll_shows_the_chances_and_the_change() -> void:
	start_workbench({"bone_dust": 3})
	var panel := panel_with_hat(&"reroll_quality")

	assert_eq(
		panel.get_info_texts(),
		(
			[
				"Jetzt: Normal",
				(
					"Chancen: Normal 60 % · Gut 25 % · Erlesen 10 %"
					+ " · Meisterwerk 4 % · Kunstwerk 1 %"
				),
			]
			as Array[String]
		)
	)
	assert_eq(panel.get_cost_texts(), ["Knochenstaub: 3 nötig, 3 vorhanden"] as Array[String])
	panel.get_action_button().pressed.emit()

	var quality := ItemQuality.get_tier(GameState.save_data.item_qualities, HAT)
	var names := game_content.quality_config
	assert_eq(
		panel.get_result_text().get_slice("\n", 0),
		"Qualität: Normal → %s" % names.get_tier_def(quality as ItemQuality.Tier).display_name
	)
	assert_eq(GameState.save_data.holdings.count_of("bone_dust"), 0)


func test_a_masterwork_asks_first_with_cancel_in_focus() -> void:
	start_workbench({"bone_dust": 6}, ItemQuality.Tier.MASTERWORK)
	var panel := panel_with_hat(&"reroll_quality")

	panel.get_action_button().pressed.emit()

	assert_true(_node(panel, "Confirm").visible)
	assert_true((_node(panel, "CancelButton") as Button).has_focus())
	assert_eq(GameState.save_data.holdings.count_of("bone_dust"), 6, "noch nichts gewürfelt")
	(_node(panel, "CancelButton") as Button).pressed.emit()
	assert_false(_node(panel, "Confirm").visible)
	assert_eq(GameState.save_data.holdings.count_of("bone_dust"), 6)

	panel.get_action_button().pressed.emit()
	(_node(panel, "ConfirmButton") as Button).pressed.emit()

	assert_eq(GameState.save_data.holdings.count_of("bone_dust"), 3, "nach der Bestätigung")


func test_esc_closes_the_question_first() -> void:
	start_workbench({"bone_dust": 3}, ItemQuality.Tier.MASTERWORK)
	var panel := panel_with_hat(&"reroll_quality")
	panel.get_action_button().pressed.emit()
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true

	panel._unhandled_input(escape)

	assert_false(_node(panel, "Confirm").visible)
	assert_eq(GameState.save_data.holdings.count_of("bone_dust"), 3)


func test_the_piece_leaves_the_workbench_when_it_is_gone() -> void:
	start_workbench()
	var panel := panel_with_hat()

	var holdings := GameState.save_data.holdings.with_active_grid([] as Array[GridItemEntry])
	GameState.save_data = GameState.save_data.with_holdings(holdings)
	GameState.grid_changed.emit()

	assert_eq(panel.get_piece_id(), "")
	assert_eq(panel.get_reason_text(), "Lege zuerst ein Stück in die Werkbank.")


func test_the_reroll_plays_its_sound() -> void:
	start_workbench({"essence_medium": 1, "ingot_copper": 2})
	AudioTestHelper.install_probe([SoundEvent.Id.REFORGE_REROLL])
	var panel := panel_with_hat()

	panel.get_action_button().pressed.emit()

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.REFORGE_REROLL), 1)
	AudioTestHelper.restore()


func _node(panel: WorkbenchPanel, unique_name: String) -> Control:
	return panel.get_node("%" + unique_name) as Control
