extends WorkbenchTestCase

# Item-Umbau Teil 2, Etappe 6 (PRD Item-Umschmieden 6.1, 6.2): „Verderben“ in der Werkbank. Vorher
# stehen die fünf Ausgänge mit ihren Chancen (25/20/15/30/10 %) und das Fenster des dritten Affixes
# (Krypta: bestes Tier T4, zwei Tiers breit = T5–T4); es kostet 1 Schwarzglut und fragt immer nach
# („Das lässt sich nicht rückgängig machen.“). Danach steht „Verderbt“ am Stück, und Neu würfeln,
# Qualität und ein zweites Verderben sind gesperrt; ein Sockel geht weiter.

const NOTE: String = "Verderbt – Affixe und Qualität stehen fest"


func _ember_count() -> int:
	return GameState.save_data.holdings.count_of("black_ember")


func test_the_five_outcomes_and_the_window_stand_before_the_corruption() -> void:
	start_workbench({"black_ember": 1})

	var panel := panel_with_hat(&"corrupt")

	assert_eq(
		panel.get_info_texts(),
		(
			[
				(
					"Dritter Affix 25 %: Ein weiterer Affix aus dem Pool kommt dazu, aus dem "
					+ "besten Fenster der Herkunft."
				),
				(
					"Überladen 20 %: Jeder Platz steigt um ein Tier, auch über die "
					+ "Herkunfts-Grenze; T1 bekommt den besten Wurf."
				),
				"Umbruch 15 %: Einer der Affixe wird neu gewürfelt, sein Tier bleibt.",
				"Nichts 30 %: Das Stück ist nur verderbt.",
				"Zerfall 10 %: Einer der Affixe verschwindet; das Stück hat danach einen Affix weniger.",
				"Fenster des dritten Affixes: T5–T4",
			]
			as Array[String]
		)
	)
	assert_eq(panel.get_cost_texts(), ["Schwarzglut: 1 nötig, 1 vorhanden"] as Array[String])
	assert_false(panel.get_action_button().disabled)


func test_without_black_ember_the_step_names_the_difference() -> void:
	start_workbench()

	var panel := panel_with_hat(&"corrupt")

	assert_true(panel.get_action_button().disabled)
	assert_eq(panel.get_reason_text(), "Zum Verderben fehlt: 1 × Schwarzglut.")


func test_it_always_asks_first_and_cancel_changes_nothing() -> void:
	start_workbench({"black_ember": 1})
	var panel := panel_with_hat(&"corrupt")

	panel.get_action_button().pressed.emit()

	assert_eq(
		(_node(panel, "ConfirmLabel") as Label).text,
		(
			"Das lässt sich nicht rückgängig machen. Danach stehen Affixe und Qualität des "
			+ "Stücks fest. Trotzdem verderben?"
		)
	)
	assert_eq(
		(_node(panel, "ConfirmButton") as Button).text, "Verderben", "der Knopf nennt den Schritt"
	)
	assert_true(panel.get_action_button().disabled)
	(_node(panel, "CancelButton") as Button).pressed.emit()
	assert_eq(_ember_count(), 1)
	assert_false(hat_affixes().is_corrupted)


func test_confirming_corrupts_the_piece_pays_and_locks_the_other_steps() -> void:
	start_workbench({"black_ember": 1, "essence_medium": 1, "ingot_copper": 2})
	var panel := panel_with_hat(&"corrupt")
	panel.get_action_button().pressed.emit()

	(_node(panel, "ConfirmButton") as Button).pressed.emit()

	assert_true(hat_affixes().is_corrupted)
	assert_eq(_ember_count(), 0)
	assert_eq(panel.get_piece_texts()[-1], NOTE)
	assert_not_null(_visible_mark(panel), "Marke über dem Bild")
	assert_eq(panel.get_reason_text(), "Das Stück ist schon verderbt.")
	panel.select_action(&"reroll")
	assert_eq(
		panel.get_reason_text(), "Das Stück ist verderbt und lässt sich nicht mehr umschmieden."
	)


func test_the_result_names_the_outcome_and_what_it_did() -> void:
	start_workbench({"black_ember": 1})
	var panel := panel_with_hat(&"corrupt")
	var step := panel.get_step(&"corrupt")
	var before := hat_affixes()
	var plan := ItemCorruptionPlan.create_corruption(
		HAT,
		GameState.save_data.holdings,
		before,
		before.with_corruption(),
		ItemCorruption.Result.DECAY,
		0
	)

	assert_eq(
		step.describe_result(plan),
		"Zerfall: Einer der Affixe verschwindet; das Stück hat danach einen Affix weniger."
	)


func test_a_corrupted_piece_shows_the_note_and_still_takes_a_socket() -> void:
	start_workbench({"spirit_essence": 2}, ItemQuality.Tier.NORMAL, true)

	var panel := panel_with_hat(&"add_socket")

	assert_eq(panel.get_piece_texts()[-1], NOTE)
	assert_false(panel.get_action_button().disabled, "Sockel geht weiter")


func test_a_plain_piece_has_no_note_and_no_mark() -> void:
	start_workbench()

	var panel := panel_with_hat(&"corrupt")

	assert_false(panel.get_piece_texts().has(NOTE))
	assert_null(_visible_mark(panel))


func test_the_corruption_plays_its_show() -> void:
	start_workbench({"black_ember": 1})
	AudioTestHelper.install_probe([SoundEvent.Id.ITEM_CORRUPTION_START])
	var panel := panel_with_hat(&"corrupt")
	panel.get_action_button().pressed.emit()

	(_node(panel, "ConfirmButton") as Button).pressed.emit()

	assert_eq(panel.get_show().get_phase(), WorkbenchShow.Phase.CORRUPT_INFLOW)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.ITEM_CORRUPTION_START), 1)
	AudioTestHelper.restore()


func _node(panel: WorkbenchPanel, unique_name: String) -> Control:
	return panel.get_node("%" + unique_name) as Control


## Die Marke eines verderbten Stücks über dem Bild, wenn sie zu sehen ist; sonst null.
func _visible_mark(panel: WorkbenchPanel) -> CorruptedRuneMark:
	for mark: CorruptedRuneMark in panel.find_children("*", "CorruptedRuneMark", true, false):
		if mark.is_visible_in_tree():
			return mark
	return null


func test_the_result_waits_for_the_outcome_of_the_show() -> void:
	start_workbench({"black_ember": 1})
	var panel := panel_with_hat(&"corrupt")
	panel.get_action_button().pressed.emit()
	(_node(panel, "ConfirmButton") as Button).pressed.emit()
	var show := panel.get_show()
	show.set_process(false)

	assert_eq(panel.get_result_text(), "", "der Ausgang steht noch nicht da")
	show.advance(panel.ui_config.corruption_inflow_s + 0.01)
	assert_string_contains(panel.get_result_text(), ": ")


func test_with_reduced_motion_the_result_stands_at_once() -> void:
	start_workbench({"black_ember": 1})
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))
	var panel := panel_with_hat(&"corrupt")
	panel.get_action_button().pressed.emit()

	(_node(panel, "ConfirmButton") as Button).pressed.emit()

	assert_string_contains(panel.get_result_text(), ": ")
