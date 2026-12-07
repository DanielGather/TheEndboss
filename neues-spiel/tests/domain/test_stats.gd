extends GutTest

# Erwartete Texte und Icons stammen aus STAT_DEFS in TheIdle (features/character/model/stats.ts).


func _assert_definition(
	stat_key: Stats.StatKey,
	expected_label: String,
	expected_description: String,
	expected_icon: String,
	expected_format: Stats.StatFormat
) -> void:
	var definition := Stats.get_definition(stat_key)

	assert_eq(definition.key, stat_key)
	assert_eq(definition.label, expected_label)
	assert_eq(definition.description, expected_description)
	assert_eq(definition.icon, expected_icon)
	assert_eq(definition.format, expected_format)


func test_there_is_one_definition_per_stat_key_in_declaration_order() -> void:
	var definitions := Stats.get_definitions()
	var stat_keys := Stats.StatKey.values()

	assert_eq(stat_keys.size(), 11)
	assert_eq(definitions.size(), stat_keys.size())
	for index in stat_keys.size():
		assert_eq(definitions[index].key, stat_keys[index])


func test_get_definition_returns_the_definition_of_the_requested_key() -> void:
	for stat_key: Stats.StatKey in Stats.StatKey.values():
		assert_eq(Stats.get_definition(stat_key).key, stat_key)


func test_key_name_is_the_enum_name_for_messages() -> void:
	assert_eq(Stats.get_key_name(Stats.StatKey.MAX_HP), "MAX_HP")
	assert_eq(Stats.get_key_name(Stats.StatKey.COOLDOWN_REDUCTION), "COOLDOWN_REDUCTION")


func test_definitions_match_the_reference_project() -> void:
	_assert_definition(
		Stats.StatKey.MAX_HP, "Leben", "Maximale Gesundheit.", "♥", Stats.StatFormat.NUMBER
	)
	_assert_definition(
		Stats.StatKey.HP_REGEN,
		"Lebensregeneration",
		"Stellt Leben mit der Zeit wieder her.",
		"✚",
		Stats.StatFormat.PER_SECOND
	)
	_assert_definition(
		Stats.StatKey.ATTACK_DAMAGE,
		"Angriffsschaden",
		"Grundschaden pro Angriff.",
		"⚔",
		Stats.StatFormat.PERCENT
	)
	_assert_definition(
		Stats.StatKey.MOVE_SPEED,
		"Bewegungstempo",
		"Bewegungsgeschwindigkeit (Boss-Minigame).",
		"➶",
		Stats.StatFormat.NUMBER
	)
	_assert_definition(
		Stats.StatKey.CRIT_CHANCE,
		"Kritische Trefferchance",
		"Chance auf einen kritischen Treffer.",
		"✶",
		Stats.StatFormat.PERCENT
	)
	_assert_definition(
		Stats.StatKey.CRIT_DAMAGE,
		"Kritischer Schaden",
		"Schaden bei kritischen Treffern.",
		"✹",
		Stats.StatFormat.PERCENT
	)
	_assert_definition(
		Stats.StatKey.LIFESTEAL,
		"Lebensraub",
		"Ein Teil des Schadens heilt dich.",
		"♦",
		Stats.StatFormat.PERCENT
	)
	_assert_definition(
		Stats.StatKey.COOLDOWN_REDUCTION,
		"Abklingzeitverringerung",
		"Verringert die Abklingzeit von Fähigkeiten.",
		"⧗",
		Stats.StatFormat.PERCENT
	)


# Neu (PRD Elemente und Zustände 8, Etappe 5): zwei Werte ohne Vorbild in TheIdle, am Ende
# angehängt, weil frame_types.tres die Werte als Zahl speichert.
func test_area_of_effect_and_status_power_are_appended_as_percent_values() -> void:
	assert_eq(Stats.StatKey.AREA_OF_EFFECT, 8)
	assert_eq(Stats.StatKey.STATUS_POWER, 9)
	_assert_definition(
		Stats.StatKey.AREA_OF_EFFECT,
		"Wirkungsbereich",
		"Vergrößert den Radius von Flächen, Auren und Explosionen.",
		"◎",
		Stats.StatFormat.PERCENT
	)
	_assert_definition(
		Stats.StatKey.STATUS_POWER,
		"Zustandsstärke",
		"Verstärkt Brand, Unterkühlung und Schock.",
		"✺",
		Stats.StatFormat.PERCENT
	)


# Neu (PRD Barriere, Schwarzglut und Verderben 4.1, Etappe 1): die Barriere als Zahl, am Ende
# angehängt (frame_types.tres speichert die Werte als Zahl).
func test_barrier_is_appended_as_a_number() -> void:
	assert_eq(Stats.StatKey.BARRIER, 10)
	_assert_definition(
		Stats.StatKey.BARRIER,
		"Barriere",
		"Fängt Schaden vor dem Leben ab und lädt sich nach kurzer Zeit ohne Treffer wieder auf.",
		"◈",
		Stats.StatFormat.NUMBER
	)


# Bewusst anders als die Referenz (Daniel 07.12.): Der Angriffsschaden ist ein Faktor auf den
# Grundschaden der Fähigkeiten (1,112) und steht in Prozent davon da („111,2 %“).
func test_attack_damage_is_shown_in_percent_of_the_base_damage() -> void:
	var definition := Stats.get_definition(Stats.StatKey.ATTACK_DAMAGE)

	assert_eq(Stats.format_stat_value(definition.format, 1.112), "111,2 %")
	assert_eq(Stats.format_bonus(definition, 0.08), "+8 % Angriffsschaden")
	assert_eq(Stats.format_bonus_value(definition, 0.092), "+9,2 %")


func test_percent_format_shows_whole_percent_without_decimals() -> void:
	assert_eq(Stats.format_stat_value(Stats.StatFormat.PERCENT, 0.05), "5 %")
	assert_eq(Stats.format_stat_value(Stats.StatFormat.PERCENT, 2.0), "200 %")
	assert_eq(Stats.format_stat_value(Stats.StatFormat.PERCENT, 0.0), "0 %")


func test_percent_format_shows_one_decimal_with_a_comma() -> void:
	assert_eq(Stats.format_stat_value(Stats.StatFormat.PERCENT, 0.072), "7,2 %")
	assert_eq(Stats.format_stat_value(Stats.StatFormat.PERCENT, 0.125), "12,5 %")
	assert_eq(Stats.format_stat_value(Stats.StatFormat.PERCENT, -0.125), "-12,5 %")
	assert_eq(Stats.format_stat_value(Stats.StatFormat.PERCENT, 0.005), "0,5 %")


func test_percent_format_rounds_the_second_decimal_half_up_like_math_round() -> void:
	# 12,55 % ergibt 12,6 %; -12,55 % ergibt -12,5 % (.5 rundet immer auf).
	assert_eq(Stats.format_stat_value(Stats.StatFormat.PERCENT, 0.1255), "12,6 %")
	assert_eq(Stats.format_stat_value(Stats.StatFormat.PERCENT, -0.1255), "-12,5 %")
	assert_eq(
		Stats.format_stat_value(Stats.StatFormat.PERCENT, 0.0499), "5 %", "4,99 % rundet auf 5"
	)


func test_number_format_drops_trailing_zeros() -> void:
	assert_eq(Stats.format_stat_value(Stats.StatFormat.NUMBER, 110.0), "110")
	assert_eq(Stats.format_stat_value(Stats.StatFormat.NUMBER, 12.5), "12,5")
	assert_eq(Stats.format_stat_value(Stats.StatFormat.NUMBER, 0.0), "0")


func test_number_format_keeps_two_decimals_for_item_bonuses_like_regen() -> void:
	# Mit nur einer Nachkommastelle würde 0,25 sichtbar zu 0,3 (siehe Kommentar in stats.ts).
	assert_eq(Stats.format_stat_value(Stats.StatFormat.NUMBER, 0.25), "0,25")
	assert_eq(Stats.format_stat_value(Stats.StatFormat.NUMBER, 0.05), "0,05")
	assert_eq(Stats.format_stat_value(Stats.StatFormat.NUMBER, 0.254), "0,25")


func test_number_format_compensates_floating_point_error_like_1_005() -> void:
	# 1.005 * 100 ergibt 100.49999999999999 und würde ohne +EPSILON auf 1 abrunden.
	assert_eq(Stats.format_stat_value(Stats.StatFormat.NUMBER, 1.005), "1,01")


func test_number_format_handles_negative_values() -> void:
	assert_eq(Stats.format_stat_value(Stats.StatFormat.NUMBER, -1.25), "-1,25")
	assert_eq(Stats.format_stat_value(Stats.StatFormat.NUMBER, -0.001), "0")


func test_per_second_format_appends_the_unit() -> void:
	assert_eq(Stats.format_stat_value(Stats.StatFormat.PER_SECOND, 1.25), "1,25/s")
	assert_eq(Stats.format_stat_value(Stats.StatFormat.PER_SECOND, 0.0), "0/s")
	assert_eq(Stats.format_stat_value(Stats.StatFormat.PER_SECOND, 1.005), "1,01/s")
