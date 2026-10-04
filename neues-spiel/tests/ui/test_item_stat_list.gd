extends GutTest

# Portiert aus ItemStatList.tsx (TheIdle), ohne TS-Test (die Referenz hat keinen dafür): die Werte
# eines Items als Liste, eine Zeile je Charakterwert mit einem Wert ungleich 0 ("+5 Leben",
# "+5 % Kritische Trefferchance", "+0,25 Lebensregeneration/s"), in der Reihenfolge der
# Charakterwerte. Ein Wert 0 gilt als "nicht auf diesem Item vorhanden" und fehlt. Der Baustein
# liest die Werte nur (aus dem `StatBlock` der Ausrüstung, also aus der Config) und rechnet nichts.
#
# Erwartete Texte aus `equipment.config.ts` und `formatStatBonus` gerechnet: Kupferhut (iron_hat) =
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


func _stats_of_item(item_id: String) -> StatBlock:
	return (game_content.get_item(item_id) as GridEquipmentItemDef).stats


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

	list.show_stats(_stats({Stats.StatKey.ATTACK_DAMAGE: 1.5}))

	assert_eq(_shown_texts(list), ["+1,5 Angriffsschaden"] as Array[String])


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


# Werte der echten Ausrüstung (Config)


func test_the_copper_hat_shows_its_configured_values() -> void:
	var list := _build_list()

	list.show_stats(_stats_of_item("iron_hat"))

	assert_eq(_shown_texts(list), ["+5 Leben", "+0,05 Lebensregeneration/s"] as Array[String])


func test_the_copper_greaves_show_their_configured_values() -> void:
	var list := _build_list()

	list.show_stats(_stats_of_item("copper_legs"))

	assert_eq(
		_shown_texts(list),
		["+15 Leben", "+0,1 Lebensregeneration/s", "+0,1 Angriffsschaden"] as Array[String]
	)


func test_the_copper_boots_show_their_configured_values() -> void:
	var list := _build_list()

	list.show_stats(_stats_of_item("copper_boots"))

	assert_eq(
		_shown_texts(list), ["+0,15 Lebensregeneration/s", "+50 Bewegungstempo"] as Array[String]
	)


# has_any_stat


func test_has_any_stat_is_false_for_an_empty_block() -> void:
	assert_false(ItemStatList.has_any_stat(_stats({})))


func test_has_any_stat_is_true_when_one_value_is_not_zero() -> void:
	assert_true(ItemStatList.has_any_stat(_stats({Stats.StatKey.COOLDOWN_REDUCTION: 0.01})))


func test_has_any_stat_counts_a_negative_value() -> void:
	assert_true(ItemStatList.has_any_stat(_stats({Stats.StatKey.MAX_HP: -1.0})))
