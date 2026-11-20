extends UiStateTestCase

# Neu (PRD Balancing-Leiter 7.4): Jede Zeile der Boss-Auswahl hat die Stufenwahl. Offen ist eine
# Stufe über der höchsten geschafften, gewählt ist anfangs die höchste offene. Darunter stehen die
# Affixe, die Belohnung und Stärke, Ziel und Bewertung der Stufe; der Kampf-Knopf übergibt die
# Stufe an die Arena. Echter Inhalt, Warlock: Stufe 3 = Gepanzert und Wütend, +1 Karte in "Gut".

const BossSelectPanelScene = preload("res://src/features/boss_arena/boss_select_panel.tscn")

var _panel: BossSelectPanel


func after_each() -> void:
	BossArena.selected_tier = 1
	super.after_each()


func _warlock_row(cleared_tier: int = 0) -> BossSelectRow:
	var records: Dictionary[String, BossRecord] = {}
	if cleared_tier > 0:
		records["warlock"] = BossRecord.create(
			cleared_tier, cleared_tier, 1000, 1, "", cleared_tier
		)
	start_game_with(SaveData.create_new(game_content).with_boss_records(records))
	_panel = add_child_autofree(BossSelectPanelScene.instantiate()) as BossSelectPanel
	return _panel.get_rows()[0]


func _text(row: BossSelectRow, label_name: String) -> String:
	return (row.get_node("%" + label_name) as Label).text


func test_a_new_character_can_only_choose_tier_one() -> void:
	var row := _warlock_row()

	var buttons := row.get_tier_buttons()
	assert_eq(buttons.size(), 4)
	assert_false(buttons[0].disabled)
	assert_true(buttons[0].button_pressed)
	assert_true(buttons[1].disabled)
	assert_eq(buttons[1].tooltip_text, "Sieg auf Stufe 1 öffnet Stufe 2.")
	assert_eq(_text(row, "AffixLabel"), "Keine Affixe: der Kampf wie gewohnt")
	assert_eq(_text(row, "RewardLabel"), "Belohnung: wie gewohnt")
	assert_string_contains(_text(row, "PowerLabel"), "Ziel: 150")
	assert_string_starts_with(_text(row, "RatingLabel"), "Bewertung: ")


func test_after_tier_two_the_third_is_chosen_with_its_affixes_and_reward() -> void:
	var row := _warlock_row(2)

	assert_eq(row.get_selected_tier(), 3)
	assert_false(row.get_tier_buttons()[2].disabled)
	assert_true(row.get_tier_buttons()[3].disabled)
	assert_eq(_text(row, "AffixLabel"), "🛡 Gepanzert  ·  😡 Wütend")
	assert_string_contains(
		(row.get_node("%AffixLabel") as Label).tooltip_text, "Gepanzert: Boss und Ziele"
	)
	assert_eq(_text(row, "RewardLabel"), "Belohnung: +1 Karte zur Auswahl, Beute in Qualität Gut")


func test_choosing_a_tier_shows_it_and_the_fight_takes_it_along() -> void:
	var row := _warlock_row(2)

	row.get_tier_buttons()[1].pressed.emit()
	assert_eq(_text(row, "AffixLabel"), "🛡 Gepanzert")
	assert_eq(_text(row, "RewardLabel"), "Belohnung: +1 Karte zur Auswahl")
	(row.get_node("%FightButton") as Button).pressed.emit()

	assert_eq(BossArena.selected_tier, 2)


func test_the_row_names_what_the_tier_raises() -> void:
	var row := _warlock_row(2)

	assert_eq(_text(row, "ScalingLabel"), "Leben ×1,85  ·  Schaden ×1,46  ·  Tempo ×1,06")
	row.get_tier_buttons()[0].pressed.emit()
	assert_eq(_text(row, "ScalingLabel"), "Leben ×1,00  ·  Schaden ×1,00  ·  Tempo ×1,00")


func test_the_info_button_explains_the_chosen_tier() -> void:
	var row := _warlock_row(2)
	var button := row.get_node("%TierInfoButton") as InfoButton

	assert_eq(button.text, "i")
	var box := button.tooltip_factory.call() as Control
	add_child_autofree(box)
	assert_eq((box.get_node("%TitleLabel") as Label).text, "Warlock, Stufe 3")


func test_a_click_on_the_info_button_pins_the_explanation() -> void:
	var row := _warlock_row(2)

	(row.get_node("%TierInfoButton") as Button).pressed.emit()

	assert_not_null(_panel.get_info_popup())
	assert_true(_panel.get_info_popup().visible)


func test_the_pinned_explanation_has_a_loot_page() -> void:
	# Wunsch von Daniel vom 20.11.2026: Was keine Kampfmechanik ist, steht vor dem Kampf im „i“.
	var row := _warlock_row(2)
	(row.get_node("%TierInfoButton") as Button).pressed.emit()
	var popup := _panel.get_info_popup()

	assert_eq(popup.get_navigation_labels(), ["Stärke und Stufen", "Beute"] as Array[String])
	popup.select_category(InfoSection.Category.BOSS_LOOT)
	var headings := popup.get_panel().get_section_headings()
	assert_eq(headings[0], "Beute-Auswahl")
	assert_has(headings, "Material nach dem Sieg")
	popup.hide()


func test_the_soul_shepherd_explains_his_equipment_scaling_before_the_fight() -> void:
	# Wunsch von Daniel (20.11.2026): Die Seite „Ausrüstung“ steht im „i“, nicht im Kampf.
	# Kupferhandschuhe (+50 Leben): Der Boss passt sich nicht an (Anteil 0), die Faktoren bleiben 1;
	# die Heilbremse bleibt.
	var gloves := GridItemEntry.create("test-gloves", "copper_gloves", 0, 0, 0)
	var base := new_character_with_inventory({})
	start_game_with(base.with_active_grid([gloves] as Array[GridItemEntry]))
	_panel = add_child_autofree(BossSelectPanelScene.instantiate()) as BossSelectPanel
	var soul_shepherd_row := _panel.get_rows()[2]
	(soul_shepherd_row.get_node("%TierInfoButton") as Button).pressed.emit()
	var popup := _panel.get_info_popup()

	assert_has(popup.get_navigation_labels(), "Ausrüstung")
	popup.select_category(InfoSection.Category.BOSS_EQUIPMENT)
	assert_eq(
		popup.get_panel().get_line_texts("Dieser Kampf"),
		["Ziele haben × 1 Leben, Mechaniken machen × 1 Schaden, Heilung 50 %."] as Array[String]
	)
	popup.hide()


func test_the_tooltip_shows_only_the_tier_page() -> void:
	var row := _warlock_row(2)
	var button := row.get_node("%TierInfoButton") as InfoButton

	var box := button.tooltip_factory.call() as DungeonInfoPanel
	add_child_autofree(box)

	assert_does_not_have(box.get_section_headings(), "Beute-Auswahl")
	assert_does_not_have(box.get_section_headings(), "Material nach dem Sieg")


func test_the_shown_power_leaves_out_the_talents() -> void:
	# Entscheidung mit Daniel (14.11.2026): Talente wirken im Boss-Kampf noch nicht, die Bewertung
	# rechnet ohne sie. Glutkraft (+10 % Schaden) ändert die Stärke hier also nicht.
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"fireball": AbilityMasteryProgress.create(&"fireball", 200, [0] as Array[int])
	}
	start_game_with(SaveData.create_new(game_content).with_ability_mastery(mastery))
	_panel = add_child_autofree(BossSelectPanelScene.instantiate()) as BossSelectPanel

	assert_string_starts_with(_text(_panel.get_rows()[0], "PowerLabel"), "Deine Stärke: 100 ")
