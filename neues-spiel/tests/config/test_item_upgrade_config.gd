extends GutTest

# Portiert aus itemUpgrades.config.test.ts (TheIdle): die Ablehnungsfälle, die nur die Config
# selbst betreffen (Regel 8: jede Resource prüft sich selbst):
# - "rejects a duplicate itemId"
# - "rejects a step without a positive bonusPercent"
# - "rejects a step without any cost"
# - "rejects a cost quantity that is not a whole number above 0" (nur die 0; 1,5 lässt sich als
#   `int` nicht darstellen, Regel 4)
# - "accepts steps: [] as 'not upgradable'"
# Was die Item-Liste braucht ("not an equipment item", "unknown item", "unknown cost item_id",
# "equipment item that has no entry at all") und "accepts the real config as shipped" stehen bei
# `GameContent`, siehe test_game_content_upgrade_references.gd.
#
# Zusätze: die Werte gegen itemUpgrades.config.ts, Nachschlagen der Stufen, leere Item-ID.

const CONFIG_DIRECTORY: String = "res://src/config"
const ITEM_UPGRADE_CONFIG_PATH: String = "res://src/config/item_upgrade_config.tres"

# Erwartung aus ITEM_UPGRADE_DEFS in TheIdle (shared/game-rules/itemUpgrades.config.ts): je Item
# drei Schritte. Die fünf Kupferteile geben +5 %, +10 % und +15 % und kosten Kupferbarren, die
# zehn Warlock-Teile (Boss-Beute) geben je +5 % und kosten Eisenbarren.
const EXPECTED_COPPER_COSTS: Dictionary[String, Array] = {
	"iron_hat": [2, 4, 6],
	"iron_shoulders": [3, 5, 8],
	"copper_gloves": [2, 4, 6],
	"copper_legs": [3, 5, 8],
	"copper_boots": [2, 3, 5],
}
const EXPECTED_COPPER_BONUS_PERCENTS: Array[float] = [5.0, 10.0, 15.0]
const EXPECTED_WARLOCK_IRON_COSTS: Dictionary[String, Array] = {
	"warlock_helm": [2, 4, 6],
	"warlock_chestplate": [3, 6, 9],
	"warlock_trousers": [2, 4, 6],
	"warlock_gloves": [2, 4, 6],
	"warlock_claws": [2, 4, 6],
	"warlock_boots": [2, 4, 6],
	"warlock_treads": [2, 4, 6],
	"warlock_pauldrons": [3, 5, 8],
	"warlock_necklace": [3, 6, 9],
	"warlock_ring": [3, 6, 9],
}
const EXPECTED_WARLOCK_BONUS_PERCENTS: Array[float] = [5.0, 5.0, 5.0]
## Die Deathknight-Teile (PRD Boss2, Etappe 7, neu ohne Vorbild in TheIdle): je +5 %, etwas teurer
## als das Warlock-Set, weil der Deathknight später auf der Leiter kommt.
const EXPECTED_DEATHKNIGHT_IRON_COSTS: Dictionary[String, Array] = {
	"deathknight_helm": [3, 6, 9],
	"deathknight_harness": [3, 6, 9],
	"deathknight_greaves": [3, 6, 9],
	"deathknight_pauldrons": [3, 6, 9],
	"deathknight_gauntlets": [3, 6, 9],
	"deathknight_boots": [3, 6, 9],
	"deathknight_amulet": [3, 6, 9],
	"deathknight_signet": [3, 6, 9],
}


func _assert_single_problem(problems: Array[String], expected_text: String) -> void:
	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	if problems.size() == 1:
		assert_string_contains(problems[0], expected_text)


func _config_with(upgrade_defs: Array[ItemUpgradeDef]) -> ItemUpgradeConfig:
	var config := ItemUpgradeConfig.new()
	config.upgrades = upgrade_defs
	return config


func _def(item_id: String, steps: Array[ItemUpgradeStepDef]) -> ItemUpgradeDef:
	var upgrade_def := ItemUpgradeDef.new()
	upgrade_def.item_id = item_id
	upgrade_def.steps = steps
	return upgrade_def


func _valid_steps() -> Array[ItemUpgradeStepDef]:
	return (
		[
			ContentFixture.build_upgrade_step(5.0, "ingot_copper", 2),
			ContentFixture.build_upgrade_step(10.0, "ingot_copper", 4)
		]
		as Array[ItemUpgradeStepDef]
	)


# Die echte Config


func test_all_item_upgrade_config_files_are_valid() -> void:
	var configs := ResourceScan.load_all_of_class(CONFIG_DIRECTORY, ItemUpgradeConfig)

	assert_gt(
		configs.size(), 0, "Keine ItemUpgradeConfig-.tres unter %s gefunden" % CONFIG_DIRECTORY
	)
	for config in configs:
		assert_eq(
			(config as ItemUpgradeConfig).validate(), [] as Array[String], config.resource_path
		)


func _load_real_config() -> ItemUpgradeConfig:
	var config := load(ITEM_UPGRADE_CONFIG_PATH) as ItemUpgradeConfig
	assert_not_null(
		config, "%s lässt sich nicht als ItemUpgradeConfig laden" % ITEM_UPGRADE_CONFIG_PATH
	)
	return config


## Jeder Eintrag hat drei Schritte mit einer Zutat (`cost_item_id`), den erwarteten Prozenten und
## den erwarteten Mengen.
func _assert_steps(
	config: ItemUpgradeConfig,
	expected_costs: Dictionary[String, Array],
	cost_item_id: String,
	expected_bonus_percents: Array[float]
) -> void:
	for item_id: String in expected_costs:
		var steps := config.get_steps(item_id)
		assert_eq(steps.size(), 3, item_id)
		for step_index in steps.size():
			var step_label := "%s, Schritt %d" % [item_id, step_index + 1]
			assert_eq(
				steps[step_index].bonus_percent, expected_bonus_percents[step_index], step_label
			)
			assert_eq(steps[step_index].cost.size(), 1, step_label)
			assert_eq(steps[step_index].cost[0].item_id, cost_item_id, step_label)
			assert_eq(
				steps[step_index].cost[0].quantity, expected_costs[item_id][step_index], step_label
			)


func test_the_real_config_has_the_values_of_the_reference_project() -> void:
	var config := _load_real_config()
	if config == null:
		return

	# Dazu die 19 Rahmen (Einträge ohne Schritte, "nicht verbesserbar"), die 3 Schmuckstücke und die
	# 5 Eisenteile (deren Schritte prüft test_iron_gear.gd), die 8 Stäbe (ohne Werte, also
	# ohne Schritte) und die 8 neutralen Teile (ohne Schritte, PRD Item-Affixe 4.2).
	assert_eq(
		config.upgrades.size(),
		(
			EXPECTED_COPPER_COSTS.size()
			+ EXPECTED_WARLOCK_IRON_COSTS.size()
			+ EXPECTED_DEATHKNIGHT_IRON_COSTS.size()
			+ 19
			+ 3
			+ 5
			+ 8
			+ 8
		)
	)
	_assert_steps(config, EXPECTED_COPPER_COSTS, "ingot_copper", EXPECTED_COPPER_BONUS_PERCENTS)


func test_the_real_config_has_the_warlock_values_of_the_reference_project() -> void:
	var config := _load_real_config()
	if config == null:
		return

	_assert_steps(
		config, EXPECTED_WARLOCK_IRON_COSTS, "ingot_iron", EXPECTED_WARLOCK_BONUS_PERCENTS
	)


# Nachschlagen


func test_the_steps_of_an_item_are_found_by_its_id() -> void:
	var steps := _valid_steps()
	var config := _config_with(
		[_def("iron_hat", steps), _def("locked", [])] as Array[ItemUpgradeDef]
	)

	assert_eq(config.get_steps("iron_hat"), steps)
	assert_eq(config.get_steps("locked").size(), 0, "steps: [] heißt nicht verbesserbar")
	assert_eq(config.get_steps("unknown").size(), 0, "ohne Eintrag ebenfalls")


# itemUpgrades.config.test.ts


func test_an_empty_steps_list_means_not_upgradable_and_is_valid() -> void:
	var config := _config_with([_def("iron_hat", [])] as Array[ItemUpgradeDef])

	assert_eq(config.validate(), [] as Array[String])


func test_a_duplicate_item_id_is_rejected() -> void:
	var config := _config_with(
		(
			[_def("iron_hat", _valid_steps()), _def("iron_hat", _valid_steps())]
			as Array[ItemUpgradeDef]
		)
	)

	_assert_single_problem(config.validate(), 'doppelte Item-ID "iron_hat"')


func test_a_step_without_a_positive_bonus_percent_is_rejected() -> void:
	for invalid_bonus: float in [0.0, -5.0, NAN, INF]:
		var steps: Array[ItemUpgradeStepDef] = [
			ContentFixture.build_upgrade_step(invalid_bonus, "ingot_copper", 2)
		]
		var config := _config_with([_def("iron_hat", steps)] as Array[ItemUpgradeDef])

		var problems := config.validate()

		_assert_single_problem(problems, "bonus_percent")
		assert_string_contains(problems[0], "iron_hat")
		assert_string_contains(problems[0], "Schritt 1")


func test_a_step_without_any_cost_is_rejected() -> void:
	var step := ItemUpgradeStepDef.new()
	step.bonus_percent = 5.0
	var steps: Array[ItemUpgradeStepDef] = [step]
	var config := _config_with([_def("iron_hat", steps)] as Array[ItemUpgradeDef])

	_assert_single_problem(config.validate(), "cost")


func test_a_cost_quantity_that_is_not_above_zero_is_rejected() -> void:
	for invalid_quantity: int in [0, -3]:
		var steps: Array[ItemUpgradeStepDef] = [
			ContentFixture.build_upgrade_step(5.0, "ingot_copper", invalid_quantity)
		]
		var config := _config_with([_def("iron_hat", steps)] as Array[ItemUpgradeDef])

		_assert_single_problem(config.validate(), "quantity")


# Zusätze: Fälle ohne TS-Vorlage


func test_a_blank_item_id_is_rejected() -> void:
	var config := _config_with([_def("", _valid_steps())] as Array[ItemUpgradeDef])

	_assert_single_problem(config.validate(), "item_id")


func test_an_empty_slot_in_a_list_is_reported() -> void:
	var steps_with_gap: Array[ItemUpgradeStepDef] = [
		ContentFixture.build_upgrade_step(5.0, "ingot_copper", 2), null
	]
	var config := _config_with([_def("iron_hat", steps_with_gap), null] as Array[ItemUpgradeDef])

	var problems := config.validate()

	assert_eq(problems.size(), 2, "Probleme: %s" % [problems])
	assert_string_contains(problems[0], "Schritt 2")
	assert_string_contains(problems[1], "upgrades[1]")


func test_the_default_config_has_no_entries_and_is_valid() -> void:
	assert_eq(ItemUpgradeConfig.new().validate(), [] as Array[String])


func test_the_real_config_has_the_deathknight_values() -> void:
	var config := _load_real_config()
	if config == null:
		return

	_assert_steps(
		config, EXPECTED_DEATHKNIGHT_IRON_COSTS, "ingot_iron", EXPECTED_WARLOCK_BONUS_PERCENTS
	)
