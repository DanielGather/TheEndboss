extends UiStateTestCase

# Neu (PRD Item-Affixe 7, Etappe 10): Der Block „Weitere Boni“ im Charakter-Fenster nennt alle
# Effekt- und Regel-Affixe der Stücke im aktiven Raster, je Affix summiert und mal Qualität, so wie
# sie wirken. Ohne solche Affixe ist er nicht zu sehen. Er hört auf `stats_changed`.
#
# Erwartete Werte aus `gear_affix_config.tres`: Frostschaden T5 Wurf 1 = 7 %; „+1 Geschoss“ fest;
# zwei Handschuhe mit „+1 Geschoss“ = „+2 Geschosse“.

const PanelScene = preload("res://src/features/character/gear_bonus_panel.tscn")
const HELM: String = "helm-1"
const GLOVES: String = "gloves-1"
const MORE_GLOVES: String = "gloves-2"


func _frost_helm() -> ItemAffixes:
	return SaveFixture.rolled_piece(
		&"life",
		6,
		0.0,
		[SaveFixture.rolled(&"frost_damage", 5, 1.0), SaveFixture.rolled(&"barrier", 6, 0.0)]
	)


func _projectile_gloves() -> ItemAffixes:
	return (
		SaveFixture
		. rolled_piece(
			&"attack_damage",
			6,
			0.0,
			[
				SaveFixture.rolled(&"extra_projectile", RolledAffix.NO_TIER, 0.0),
				SaveFixture.rolled(&"crit_chance", 6, 0.0),
			]
		)
	)


func _start_with(pieces: Dictionary[String, Array]) -> void:
	var save_data := SaveData.create_new(game_content)
	for instance_id in pieces:
		save_data = SaveFixture.with_gear_piece(
			save_data,
			instance_id,
			pieces[instance_id][0] as String,
			pieces[instance_id][1] as ItemAffixes,
			true,
			game_content
		)
	start_game_with(save_data)


func _build_panel() -> GearBonusPanel:
	return add_child_autofree(PanelScene.instantiate()) as GearBonusPanel


func test_before_the_game_is_loaded_the_panel_is_hidden() -> void:
	var panel := _build_panel()

	assert_false(panel.visible)


func test_without_effect_affixes_the_panel_is_hidden() -> void:
	_start_with({})

	assert_false(_build_panel().visible)


func test_an_effect_affix_in_the_active_grid_is_listed() -> void:
	_start_with({HELM: ["gear_head", _frost_helm()]})

	var panel := _build_panel()

	assert_true(panel.visible)
	assert_eq(panel.get_line_texts(), ["+7 % Frostschaden"] as Array[String])


func test_the_same_count_affix_on_two_pieces_takes_the_plural() -> void:
	_start_with(
		{
			HELM: ["gear_head", _frost_helm()],
			GLOVES: ["gear_hands", _projectile_gloves()],
			MORE_GLOVES: ["gear_hands", _projectile_gloves()],
		}
	)

	var panel := _build_panel()

	assert_eq(panel.get_line_texts(), ["+7 % Frostschaden", "+2 Geschosse"] as Array[String])


func test_moving_the_piece_out_of_the_active_grid_hides_the_panel() -> void:
	_start_with({HELM: ["gear_head", _frost_helm()]})
	var panel := _build_panel()
	assert_true(panel.visible)

	var outcome := _move_to_storage(HELM)

	assert_true(outcome.is_ok, outcome.message)
	assert_false(panel.visible, "stats_changed hat das Panel aufgefrischt")
	assert_eq(panel.get_line_texts(), [] as Array[String])


## Legt das Stück an die erste freie Stelle des Lagers.
func _move_to_storage(instance_id: String) -> Outcome:
	var outcome := Outcome.failure("NO_SPOT", "kein Platz im Lager")
	for y in 12:
		for x in 12:
			outcome = GameState.move_grid_item(
				GridMove.create(
					instance_id, GridLayouts.GridName.STORAGE, GridPlacement.create(x, y, 0)
				)
			)
			if outcome.is_ok:
				return outcome
	return outcome
