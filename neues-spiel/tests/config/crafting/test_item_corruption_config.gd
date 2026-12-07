extends GutTest

# Item-Umbau Teil 2, Etappe 5 (PRD Item-Umschmieden 6.1, 6.2, Regel 8): `ItemCorruptionConfig` an
# der `ReforgeConfig`. Werte aus dem PRD: 1 Schwarzglut; Dritter Affix 25, Überladen 20, Umbruch 15,
# Nichts 30, Zerfall 10; der dritte Affix aus dem besten Fenster der Herkunft, zwei Tiers breit
# (Krypta T5–T4, Warlock T4–T3, Friedhof und Deathknight T2–T1).

const REFORGE_PATH: String = "res://src/config/crafting/reforge_config.tres"
const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _valid_config() -> ItemCorruptionConfig:
	var reforge := load(REFORGE_PATH) as ReforgeConfig
	return reforge.corruption.duplicate(true) as ItemCorruptionConfig


func _problems(config: ItemCorruptionConfig) -> String:
	return " ".join(config.validate())


func test_the_real_config_is_valid_and_has_the_values_of_the_prd() -> void:
	var config := (load(REFORGE_PATH) as ReforgeConfig).corruption

	assert_eq(config.validate(), [] as Array[String])
	assert_eq(config.currency_item_id, "black_ember")
	assert_eq(config.currency_cost, 1)
	assert_eq(
		[
			config.third_affix_weight,
			config.overload_weight,
			config.upheaval_weight,
			config.nothing_weight,
			config.decay_weight,
		],
		[25, 20, 15, 30, 10]
	)
	assert_eq(config.third_affix_window_width, 2)


func test_the_weights_of_the_five_outcomes_follow_the_result_order() -> void:
	var config := _valid_config()

	assert_eq(
		config.get_weight(ItemCorruption.Result.THIRD_AFFIX), config.third_affix_weight, "Dritter"
	)
	assert_eq(config.get_weight(ItemCorruption.Result.OVERLOAD), 20)
	assert_eq(config.get_weight(ItemCorruption.Result.UPHEAVAL), 15)
	assert_eq(config.get_weight(ItemCorruption.Result.NOTHING), 30)
	assert_eq(config.get_weight(ItemCorruption.Result.DECAY), 10)
	assert_almost_eq(config.get_chance(ItemCorruption.Result.NOTHING), 0.3, 0.0001)


func test_every_outcome_has_a_name_and_a_description() -> void:
	var config := _valid_config()

	for result: ItemCorruption.Result in ItemCorruption.Result.values():
		assert_false(config.get_outcome_name(result).is_empty(), str(result))
		assert_false(config.get_outcome_description(result).is_empty(), str(result))
	assert_eq(config.get_outcome_name(ItemCorruption.Result.THIRD_AFFIX), "Dritter Affix")
	assert_eq(config.get_outcome_name(ItemCorruption.Result.DECAY), "Zerfall")


func test_a_cost_below_one_and_negative_weights_are_refused() -> void:
	var config := _valid_config()
	config.currency_cost = 0
	config.decay_weight = -1

	assert_string_contains(_problems(config), "currency_cost")
	assert_string_contains(_problems(config), "decay_weight")


func test_all_weights_zero_is_refused() -> void:
	var config := _valid_config()
	for weight_name: String in [
		"third_affix_weight", "overload_weight", "upheaval_weight", "nothing_weight", "decay_weight"
	]:
		config.set(weight_name, 0)

	assert_string_contains(_problems(config), "Gewicht über 0")


func test_a_window_width_outside_one_to_three_is_refused() -> void:
	for width: int in [0, 4]:
		var config := _valid_config()
		config.third_affix_window_width = width

		assert_string_contains(_problems(config), "third_affix_window_width")


func test_the_reforge_config_needs_its_corruption() -> void:
	var reforge := (load(REFORGE_PATH) as ReforgeConfig).duplicate(true) as ReforgeConfig
	reforge.corruption = null

	assert_string_contains(" ".join(reforge.validate()), "corruption")


func test_the_currency_must_be_a_material_of_the_content() -> void:
	var content := (load(GAME_CONTENT_PATH) as GameContent).duplicate() as GameContent
	var reforge := content.reforge_config.duplicate(true) as ReforgeConfig
	reforge.corruption.currency_item_id = "gear_ring"
	content.reforge_config = reforge

	assert_string_contains(
		" ".join(ReforgeContentCheck.find_problems(content)), '"gear_ring" ist kein Material'
	)


func test_the_note_of_a_corrupted_piece_needs_a_text() -> void:
	# Etappe 6: die Zeile im Infokasten und in der Werkbank.
	var config := _valid_config()
	config.corrupted_note = " "

	assert_string_contains(_problems(config), "corrupted_note")
