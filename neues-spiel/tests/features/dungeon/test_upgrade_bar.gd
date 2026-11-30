extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 12.2): Die Leiste der gewählten Upgrades. Ein Eintrag je Upgrade mit
# Zeichen, Stufenzahl ab Stufe 2, Rahmen in der Seltenheitsfarbe und einem Tooltip mit der Wirkung
# der jetzigen Stufe; Verbrauchtes ist ausgegraut.

const BarScene = preload("res://src/features/dungeon/ui/upgrade_bar.tscn")
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _abilities: DungeonAbilitiesConfig


func before_each() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func _build_bar() -> UpgradeBar:
	return add_child_autofree(BarScene.instantiate()) as UpgradeBar


func _options(ids: Array[String]) -> Array[AbilityUpgradeOption]:
	var options: Array[AbilityUpgradeOption] = []
	for option_id in ids:
		options.append(FormerCardFixture.get_option(_abilities, option_id))
	return options


func test_every_upgrade_gets_an_entry_in_the_given_order() -> void:
	var bar := _build_bar()

	bar.show_upgrades(
		_options(["glowing_power", "multi_shot"]),
		{"glowing_power": 2, "multi_shot": 1} as Dictionary[String, int]
	)

	var entries := bar.get_entries()
	assert_eq(entries.size(), 2)
	assert_eq(entries[0].get_icon_text(), "G", "ohne eigenes Zeichen der erste Buchstabe")
	assert_eq(entries[1].get_icon_text(), "M")


func test_the_stack_number_shows_from_stage_two_on() -> void:
	var bar := _build_bar()

	bar.show_upgrades(
		_options(["glowing_power", "multi_shot"]),
		{"glowing_power": 3, "multi_shot": 1} as Dictionary[String, int]
	)

	assert_eq(bar.get_entries()[0].get_stack_text(), "3")
	assert_eq(bar.get_entries()[1].get_stack_text(), "")


func test_the_border_has_the_color_of_the_rarity() -> void:
	var bar := _build_bar()
	var pool := bar.upgrade_pool

	bar.show_upgrades(
		_options(["glowing_power", "multi_shot"]),
		{"glowing_power": 1, "multi_shot": 1} as Dictionary[String, int]
	)

	var colors: Array[Color] = []
	for entry in bar.get_entries():
		colors.append((entry.get_theme_stylebox(&"panel") as StyleBoxFlat).border_color)
	assert_eq(colors, [pool.color_common, pool.color_rare] as Array[Color])


func test_the_tooltip_names_the_upgrade_the_stage_and_the_effect_of_that_stage() -> void:
	var bar := _build_bar()

	bar.show_upgrades(_options(["multi_shot"]), {"multi_shot": 2} as Dictionary[String, int])

	assert_eq(bar.get_entries()[0].tooltip_text, "Mehrfachschuss · Stufe 2\n+2 Feuerbälle (±60°)")


func test_a_consumed_upgrade_is_greyed_out() -> void:
	var bar := _build_bar()

	bar.show_upgrades(
		_options(["glowing_power", "multi_shot"]),
		{"glowing_power": 1, "multi_shot": 1} as Dictionary[String, int],
		["multi_shot"] as Array[String]
	)

	assert_eq(bar.get_entries()[0].modulate.a, 1.0)
	assert_almost_eq(
		bar.get_entries()[1].modulate.a, bar.ui_config.upgrade_bar_consumed_alpha, 0.001
	)


func test_showing_again_replaces_the_entries() -> void:
	var bar := _build_bar()
	bar.show_upgrades(_options(["glowing_power"]), {"glowing_power": 1} as Dictionary[String, int])

	bar.show_upgrades(_options(["multi_shot"]), {"multi_shot": 1} as Dictionary[String, int])
	await get_tree().process_frame

	assert_eq(bar.get_entries().size(), 1)
	assert_eq(bar.get_entries()[0].get_icon_text(), "M")


func test_the_entries_are_big_enough_to_see() -> void:
	var bar := _build_bar()

	bar.show_upgrades(_options(["glowing_power"]), {"glowing_power": 1} as Dictionary[String, int])

	assert_gte(bar.get_entries()[0].custom_minimum_size.x, 32.0)
