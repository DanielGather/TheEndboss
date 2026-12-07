extends WorkbenchTestCase

# Item-Umbau Teil 3, Etappe 4 (PRD Boss-Ressourcen und Unikate 5.1): Ein Unikat in der Werkbank.
# Neu würfeln, Verderben und die vier Schritte mit Boss-Ressource sind gesperrt und nennen den
# Grund; Qualität neu würfeln geht, Sockel nur an einer Item-Art mit Sockeln (Hände nie).

const BEARER: String = "bearer-1"
const LOCKED_STEPS: Array[StringName] = [
	&"reroll", &"afterglow", &"hold", &"transfer", &"choose", &"corrupt"
]


func _start_with_bearer() -> void:
	start_workbench(
		{
			"essence_small": 1,
			"ingot_iron": 10,
			"ingot_copper": 10,
			"hell_spark": 1,
			"frost_seal": 1,
			"bound_soul": 1,
			"forbidden_page": 1,
			"black_ember": 5,
			"bone_dust": 10,
			"spirit_essence": 10,
		}
	)
	var values := SaveFixture.rolled_piece(&"life", 3, 0.5, [], 0, "warlock")
	var save := SaveFixture.with_gear_piece(
		GameState.save_data, BEARER, "unique_ember_bearer", values, false, game_content
	)
	start_game_with(save)


func test_every_affix_step_is_locked_for_a_unique_and_names_the_reason() -> void:
	_start_with_bearer()
	var panel := build_panel()
	panel.select_piece(BEARER)

	for action_id in LOCKED_STEPS:
		panel.select_action(action_id)

		assert_true(panel.get_action_button().disabled, String(action_id))
		assert_string_contains(panel.get_reason_text(), "Unikat", String(action_id))


func test_socket_and_quality_stay_open_for_a_unique() -> void:
	_start_with_bearer()
	var panel := build_panel()
	panel.select_piece(BEARER)

	for action_id: StringName in [&"add_socket", &"reroll_quality"]:
		panel.select_action(action_id)

		assert_false(panel.get_action_button().disabled, String(action_id))
