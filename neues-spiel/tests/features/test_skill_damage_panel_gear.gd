extends UiStateTestCase

# Daniel 08.12.: „Schaden pro Treffer“ rechnet alles mit, was im Kampf auf die Fertigkeit des Stabs
# wirkt, auch die Effekt-Affixe der Ausrüstung („+6,3 % Feuerschaden“, „+14,52 % Schaden mit
# Geschossen“). Erwartete Zahlen aus den Configs: Schwere Glut Stufe 1 wirkt im Kupferstab des
# Lehrmeisters als Stufe 2 mit +45 %; Feuerschaden Tier 6, Wurf 0 = +2 % (`gear_affix_config.tres`).

const PanelScene = preload("res://src/features/character/skill_damage_panel.tscn")
const STAFF: String = "staff-1"
const HELM: String = "helm-1"


func _character_with_fire_helm() -> SaveData:
	var active: Array[GridItemEntry] = [GridItemEntry.create(STAFF, "copper_staff", 0, 0, 0)]
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"heavy_ember", 1)}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(&"fireball", supports)
	}
	var save_data := SaveData.create_new(game_content).with_active_grid(active)
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
	)
	var helm := SaveFixture.rolled_piece(
		&"life", 6, 0.0, [SaveFixture.rolled(&"fire_damage", 6, 0.0)]
	)
	return SaveFixture.with_gear_piece(save_data, HELM, "gear_head", helm, true, game_content)


func test_the_effect_affixes_of_the_equipment_count_like_in_the_fight() -> void:
	start_game_with(_character_with_fire_helm())
	var panel := add_child_autofree(PanelScene.instantiate()) as SkillDamagePanel

	(panel.get_node("%Frame") as Button).pressed.emit()

	assert_eq(
		panel.get_line_texts(),
		PackedStringArray(
			[
				"Stab: Kupferstab des Lehrmeisters: 1",
				"Rune Schwere Glut (Stufe 1, wirkt als Stufe 2): +45 %",
				"Affixe der Ausrüstung: +2 %",
				"Summe der Zuschläge: +47 %",
				"Treffer im Dungeon: 1,47",
				"Treffer im Boss-Kampf: 1,47",
			]
		)
	)
	var fight := AbilityEffectTally.from_effects(GameState.get_boss_ability_effects())
	assert_almost_eq(fight.damage_bonus_percent, 47.0, 0.000001, "der Kampf rechnet dasselbe")
