extends GutTest

# Portiert aus StatRow.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): eine Zeile der
# Werteübersicht mit Symbol, Name, Erklärung und dem Endwert; hat die Ausrüstung einen flachen
# Bonus, steht er als kleines Etikett daneben ("+5") und der Wert ist hervorgehoben. Ein Klick
# klappt die Aufschlüsselung auf und wieder zu: "Basis X · Ausrüstung +Y · Gesamt Z" (mit
# "(+N %)", wenn es einen Prozent-Bonus gibt). Alle Zahlen formatiert `Stats.format_stat_value`
# (`formatStatValue`). Der Baustein bekommt Definition und Aufschlüsselung und kennt den
# `GameState` nicht.
#
# Erwartete Texte von Hand gerechnet (Basis aus character_config.tres: Leben 100, Regeneration 0,
# Krit-Chance 0,05): Leben 100 + 5 = 105 ("105", Etikett "+5"); Regeneration 0 + 0,05 ("0.05/s");
# Krit-Chance 0,05 + 0,05 = 0,1 ("10 %", Etikett "+5 %").

const StatRowScene = preload("res://src/features/character/stat_row.tscn")


func before_each() -> void:
	# Der Wert zählt sonst hoch (`CountUpLabel`); diese Tests lesen ihn gleich nach dem Zeigen.
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))


func after_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)


func _build_row() -> StatRow:
	return add_child_autofree(StatRowScene.instantiate()) as StatRow


func _text(row: StatRow, node_name: String) -> String:
	return (row.get_node("%" + node_name) as Label).text


func _breakdown(
	base_value: float, flat_bonus: float, percent_bonus: float, total: float
) -> StatBreakdown:
	return StatBreakdown.create(base_value, flat_bonus, percent_bonus, total)


func _click(row: StatRow) -> void:
	(row.get_node("%Frame") as Button).pressed.emit()


# Anzeige


func test_it_shows_icon_and_name_and_explains_the_stat_in_the_tooltip() -> void:
	# PRD GUI-Untermenüs P1: Die Erklärung steht nicht mehr dauerhaft in der Zeile (G10), sondern
	# im Tooltip der ganzen Zeile.
	var row := _build_row()

	row.show_stat(Stats.get_definition(Stats.StatKey.MAX_HP), _breakdown(100.0, 0.0, 0.0, 100.0))

	assert_eq(_text(row, "IconLabel"), "♥")
	assert_eq(_text(row, "NameLabel"), "Leben")
	assert_eq((row.get_node("%Frame") as Button).tooltip_text, "Maximale Gesundheit.")
	assert_null(row.get_node_or_null("%DescriptionLabel"), "keine Dauer-Beschreibung")


func test_it_shows_the_total_formatted_like_the_stat() -> void:
	var row := _build_row()

	row.show_stat(Stats.get_definition(Stats.StatKey.HP_REGEN), _breakdown(0.0, 0.05, 0.0, 0.05))
	assert_eq(_text(row, "ValueLabel"), "0.05/s")

	row.show_stat(Stats.get_definition(Stats.StatKey.CRIT_CHANCE), _breakdown(0.05, 0.05, 0.0, 0.1))
	assert_eq(_text(row, "ValueLabel"), "10 %")


func test_without_a_bonus_there_is_no_tag_and_the_value_is_plain() -> void:
	var row := _build_row()

	row.show_stat(Stats.get_definition(Stats.StatKey.MAX_HP), _breakdown(100.0, 0.0, 0.0, 100.0))

	assert_false((row.get_node("%BonusLabel") as Label).visible)
	assert_eq((row.get_node("%ValueLabel") as Label).theme_type_variation, &"")


func test_a_flat_bonus_shows_a_tag_and_highlights_the_value() -> void:
	var row := _build_row()

	row.show_stat(Stats.get_definition(Stats.StatKey.MAX_HP), _breakdown(100.0, 5.0, 0.0, 105.0))

	assert_true((row.get_node("%BonusLabel") as Label).visible)
	assert_eq(_text(row, "BonusLabel"), "+5")
	assert_eq(_text(row, "ValueLabel"), "105")
	assert_eq((row.get_node("%ValueLabel") as Label).theme_type_variation, &"AccentLabel")
	assert_eq((row.get_node("%BonusLabel") as Label).theme_type_variation, &"AccentLabel")


func test_the_tag_of_a_percent_stat_has_a_percent_sign() -> void:
	var row := _build_row()

	row.show_stat(Stats.get_definition(Stats.StatKey.CRIT_CHANCE), _breakdown(0.05, 0.05, 0.0, 0.1))

	assert_eq(_text(row, "BonusLabel"), "+5 %")


func test_a_negative_bonus_has_a_minus_and_no_plus() -> void:
	var row := _build_row()

	row.show_stat(Stats.get_definition(Stats.StatKey.MAX_HP), _breakdown(100.0, -3.0, 0.0, 97.0))

	assert_eq(_text(row, "BonusLabel"), "-3")
	assert_eq(_text(row, "ValueLabel"), "97")


func test_a_percent_bonus_alone_highlights_the_value_without_a_tag() -> void:
	# `hasBonus` gilt auch für den Prozent-Bonus; das Etikett zeigt nur den flachen.
	var row := _build_row()

	row.show_stat(Stats.get_definition(Stats.StatKey.MAX_HP), _breakdown(100.0, 0.0, 0.1, 110.0))

	assert_false((row.get_node("%BonusLabel") as Label).visible)
	assert_eq((row.get_node("%ValueLabel") as Label).theme_type_variation, &"AccentLabel")


func test_showing_another_stat_replaces_the_old_one() -> void:
	var row := _build_row()
	row.show_stat(Stats.get_definition(Stats.StatKey.MAX_HP), _breakdown(100.0, 5.0, 0.0, 105.0))

	row.show_stat(
		Stats.get_definition(Stats.StatKey.MOVE_SPEED), _breakdown(400.0, 0.0, 0.0, 400.0)
	)

	assert_eq(_text(row, "NameLabel"), "Bewegungstempo")
	assert_eq(_text(row, "ValueLabel"), "400")
	assert_false((row.get_node("%BonusLabel") as Label).visible)


# Aufschlüsselung


func test_the_breakdown_is_hidden_at_first() -> void:
	var row := _build_row()

	row.show_stat(Stats.get_definition(Stats.StatKey.MAX_HP), _breakdown(100.0, 5.0, 0.0, 105.0))

	assert_false((row.get_node("%BreakdownLabel") as Label).visible)
	assert_false(row.is_breakdown_shown())


func test_a_click_opens_and_closes_the_breakdown() -> void:
	var row := _build_row()
	row.show_stat(Stats.get_definition(Stats.StatKey.MAX_HP), _breakdown(100.0, 5.0, 0.0, 105.0))

	_click(row)
	assert_true(row.is_breakdown_shown())
	assert_true((row.get_node("%BreakdownLabel") as Label).visible)
	assert_eq(_text(row, "BreakdownLabel"), "Basis 100 · Ausrüstung +5 · Gesamt 105")

	_click(row)
	assert_false(row.is_breakdown_shown())
	assert_false((row.get_node("%BreakdownLabel") as Label).visible)


func test_the_breakdown_stays_open_when_the_numbers_change() -> void:
	var row := _build_row()
	var definition := Stats.get_definition(Stats.StatKey.MAX_HP)
	row.show_stat(definition, _breakdown(100.0, 5.0, 0.0, 105.0))
	_click(row)

	row.show_stat(definition, _breakdown(100.0, 20.0, 0.0, 120.0))

	assert_true((row.get_node("%BreakdownLabel") as Label).visible)
	assert_eq(_text(row, "BreakdownLabel"), "Basis 100 · Ausrüstung +20 · Gesamt 120")


func test_the_breakdown_names_base_equipment_and_total_of_a_per_second_stat() -> void:
	var definition := Stats.get_definition(Stats.StatKey.HP_REGEN)

	var breakdown_text := StatRow.format_breakdown(definition, _breakdown(0.0, 0.05, 0.0, 0.05))

	assert_eq(breakdown_text, "Basis 0/s · Ausrüstung +0.05/s · Gesamt 0.05/s")


func test_the_breakdown_of_a_percent_stat_uses_percent() -> void:
	var definition := Stats.get_definition(Stats.StatKey.CRIT_CHANCE)

	var breakdown_text := StatRow.format_breakdown(definition, _breakdown(0.05, 0.05, 0.0, 0.1))

	assert_eq(breakdown_text, "Basis 5 % · Ausrüstung +5 % · Gesamt 10 %")


func test_a_negative_equipment_bonus_has_no_plus_in_the_breakdown() -> void:
	var definition := Stats.get_definition(Stats.StatKey.MAX_HP)

	var breakdown_text := StatRow.format_breakdown(definition, _breakdown(100.0, -3.0, 0.0, 97.0))

	assert_eq(breakdown_text, "Basis 100 · Ausrüstung -3 · Gesamt 97")


func test_a_percent_bonus_is_named_in_brackets() -> void:
	var definition := Stats.get_definition(Stats.StatKey.MAX_HP)

	var positive := StatRow.format_breakdown(definition, _breakdown(100.0, 5.0, 0.1, 115.5))
	var negative := StatRow.format_breakdown(definition, _breakdown(100.0, 5.0, -0.25, 78.75))

	assert_eq(positive, "Basis 100 · Ausrüstung +5 (+10 %) · Gesamt 115.5")
	assert_eq(negative, "Basis 100 · Ausrüstung +5 (-25 %) · Gesamt 78.75")


func test_a_zero_equipment_bonus_still_shows_a_plus() -> void:
	# `flatBonus >= 0` in der Referenz: auch 0 bekommt das Vorzeichen.
	var definition := Stats.get_definition(Stats.StatKey.MAX_HP)

	var breakdown_text := StatRow.format_breakdown(definition, _breakdown(100.0, 0.0, 0.0, 100.0))

	assert_eq(breakdown_text, "Basis 100 · Ausrüstung +0 · Gesamt 100")


func test_the_breakdown_lists_the_frame_part_separately() -> void:
	# 105,5 Leben aus Ausrüstung, davon 0,5 vom Rahmen: Ausrüstung ohne Rahmen +5, Rahmen +0,5.
	var definition := Stats.get_definition(Stats.StatKey.MAX_HP)
	var breakdown := StatBreakdown.create(100.0, 5.5, 0.0, 105.5, 0.5)

	var breakdown_text := StatRow.format_breakdown(definition, breakdown)

	assert_eq(breakdown_text, "Basis 100 · Ausrüstung +5 · Rahmen +0.5 · Gesamt 105.5")


func test_without_a_frame_the_breakdown_has_no_frame_part() -> void:
	var definition := Stats.get_definition(Stats.StatKey.MAX_HP)

	var breakdown_text := StatRow.format_breakdown(definition, _breakdown(100.0, 5.0, 0.0, 105.0))

	assert_false(breakdown_text.contains("Rahmen"))
