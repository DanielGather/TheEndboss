extends GutTest

# Portiert aus ItemStatList.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): die Werte
# eines Items als Liste, eine Zeile je Charakterwert mit einem Wert ungleich 0 ("+5 Leben",
# "+5 % Kritische Trefferchance", "+0,25 Lebensregeneration/s"), in der Reihenfolge der
# Charakterwerte. Ein Wert 0 gilt als "nicht auf diesem Item vorhanden" und fehlt. Der Baustein
# liest die Werte nur (aus dem `StatBlock` der Ausrüstung, also aus der Config) und rechnet nichts.
#
# Erwartete Texte aus `equipment.config.ts` und `formatStatBonus` gerechnet: Kupferhut (gear_head) =
# 5 Leben und 0,05 Lebensregeneration; Kupferbeinschienen = 15 Leben, 0,1 Lebensregeneration und
# 0,1 Angriffsschaden; Kupferstiefel = 0,15 Lebensregeneration und 50 Bewegungstempo. Die
# Zahlen haben ein Komma ("0,05"), Prozent sind ganze Zahlen mit " %", Werte pro Sekunde haben "/s"
# hinter dem Namen. Der Zusatz gegenüber der Referenz: gerundet wird mit `Stats` (mit EPSILON).

const ItemStatListScene = preload("res://src/ui/item_stat_list.tscn")

var game_content: GameContent


func before_all() -> void:
	game_content = load("res://src/config/game_content.tres") as GameContent


func _build_list() -> ItemStatList:
	return add_child_autofree(ItemStatListScene.instantiate()) as ItemStatList


func _stats(overrides: Dictionary[Stats.StatKey, float]) -> StatBlock:
	return StatBlock.with_values(overrides)


func _shown_texts(list: ItemStatList) -> Array[String]:
	var texts: Array[String] = []
	for entry in list.get_children():
		texts.append((entry as Label).text)
	return texts


## Die Charakterwerte, die ein Stück mit diesen Würfen gibt (gear_affix_config.tres).
func _rolled_stats(item_affixes: ItemAffixes) -> StatBlock:
	return GearAffixValues.to_stat_block(item_affixes, game_content.gear_affixes)


# Anzeige


func test_it_shows_one_line_per_stat_with_a_value() -> void:
	var list := _build_list()

	list.show_stats(_stats({Stats.StatKey.MAX_HP: 5.0, Stats.StatKey.HP_REGEN: 0.05}))

	assert_eq(_shown_texts(list), ["+5 Leben", "+0,05 Lebensregeneration/s"] as Array[String])


func test_a_stat_of_zero_is_hidden() -> void:
	var list := _build_list()

	list.show_stats(_stats({Stats.StatKey.MAX_HP: 5.0, Stats.StatKey.ATTACK_DAMAGE: 0.0}))

	assert_eq(_shown_texts(list), ["+5 Leben"] as Array[String])


func test_the_lines_follow_the_order_of_the_stats() -> void:
	var list := _build_list()

	(
		list
		. show_stats(
			_stats(
				{
					Stats.StatKey.COOLDOWN_REDUCTION: 0.1,
					Stats.StatKey.MOVE_SPEED: 50.0,
					Stats.StatKey.MAX_HP: 15.0,
				}
			)
		)
	)

	assert_eq(
		_shown_texts(list),
		["+15 Leben", "+50 Bewegungstempo", "+10 % Abklingzeitverringerung"] as Array[String]
	)


func test_a_percent_stat_is_a_whole_number_with_a_percent_sign() -> void:
	var list := _build_list()

	list.show_stats(_stats({Stats.StatKey.CRIT_CHANCE: 0.05, Stats.StatKey.CRIT_DAMAGE: 0.5}))

	assert_eq(
		_shown_texts(list),
		["+5 % Kritische Trefferchance", "+50 % Kritischer Schaden"] as Array[String]
	)


func test_a_stat_without_a_unit_has_a_german_decimal_comma() -> void:
	var list := _build_list()

	list.show_stats(_stats({Stats.StatKey.MOVE_SPEED: 1.5}))

	assert_eq(_shown_texts(list), ["+1,5 Bewegungstempo"] as Array[String])


## Angriffsschaden in Prozent des Grundschadens (Daniel 07.12.): +0,08 → „+8 %“.
func test_attack_damage_is_shown_in_percent() -> void:
	var list := _build_list()

	list.show_stats(_stats({Stats.StatKey.ATTACK_DAMAGE: 0.08}))

	assert_eq(_shown_texts(list), ["+8 % Angriffsschaden"] as Array[String])


func test_a_negative_stat_has_a_minus_and_no_plus() -> void:
	var list := _build_list()

	list.show_stats(_stats({Stats.StatKey.MAX_HP: -3.0, Stats.StatKey.LIFESTEAL: -0.1}))

	assert_eq(_shown_texts(list), ["-3 Leben", "-10 % Lebensraub"] as Array[String])


func test_a_block_without_any_value_shows_no_line() -> void:
	var list := _build_list()

	list.show_stats(_stats({}))

	assert_eq(list.get_child_count(), 0)


func test_showing_another_block_replaces_the_lines() -> void:
	var list := _build_list()
	list.show_stats(_stats({Stats.StatKey.MAX_HP: 5.0, Stats.StatKey.HP_REGEN: 0.05}))

	list.show_stats(_stats({Stats.StatKey.MOVE_SPEED: 50.0}))

	assert_eq(_shown_texts(list), ["+50 Bewegungstempo"] as Array[String])


func test_the_lines_are_accent_coloured() -> void:
	var list := _build_list()

	list.show_stats(_stats({Stats.StatKey.MAX_HP: 5.0}))

	assert_eq((list.get_child(0) as Label).theme_type_variation, &"AccentLabel")


# Gewürfelte Werte echter Ausrüstung (gear_affix_config.tres, von Hand; Grundwert mal 1,5)


func test_a_helm_shows_its_rolled_values() -> void:
	# Grundwert Leben T6, Wurf 0: 6 * 1,5 = 9; Lebensregeneration T6, Wurf 0: 0,04.
	var list := _build_list()

	list.show_stats(_rolled_stats(SaveFixture.hat_values()))

	assert_eq(_shown_texts(list), ["+9 Leben", "+0,04 Lebensregeneration/s"] as Array[String])


func test_greaves_show_their_rolled_values_in_the_order_of_the_stats() -> void:
	# Grundwert Bewegungstempo T6, Wurf 0: 8 * 1,5 = 12; Lebensregeneration T5, Wurf 0: 0,08;
	# Lebensraub T6, Wurf 0: 0,008.
	var list := _build_list()
	var greaves := SaveFixture.rolled_piece(
		&"move_speed",
		6,
		0.0,
		[SaveFixture.rolled(&"life_regen", 5, 0.0), SaveFixture.rolled(&"lifesteal", 6, 0.0)]
	)

	list.show_stats(_rolled_stats(greaves))

	assert_eq(
		_shown_texts(list),
		["+0,08 Lebensregeneration/s", "+12 Bewegungstempo", "+0,8 % Lebensraub"] as Array[String]
	)


func test_boots_show_only_their_character_values() -> void:
	# Grundwert Abklingzeitverringerung T6, Wurf 0: 0,008 * 1,5 = 0,012; Leben T6, Wurf 0: 6. Der
	# Schaden gegen normale Gegner ist kein Charakterwert und steht nicht in dieser Liste.
	var list := _build_list()
	var boots := SaveFixture.rolled_piece(
		&"cooldown_reduction",
		6,
		0.0,
		[SaveFixture.rolled(&"life", 6, 0.0), SaveFixture.rolled(&"normal_damage", 6, 0.0)]
	)

	list.show_stats(_rolled_stats(boots))

	assert_eq(_shown_texts(list), ["+6 Leben", "+1,2 % Abklingzeitverringerung"] as Array[String])


# has_any_stat


func test_has_any_stat_is_false_for_an_empty_block() -> void:
	assert_false(ItemStatList.has_any_stat(_stats({})))


func test_has_any_stat_is_true_when_one_value_is_not_zero() -> void:
	assert_true(ItemStatList.has_any_stat(_stats({Stats.StatKey.COOLDOWN_REDUCTION: 0.01})))


func test_has_any_stat_counts_a_negative_value() -> void:
	assert_true(ItemStatList.has_any_stat(_stats({Stats.StatKey.MAX_HP: -1.0})))
