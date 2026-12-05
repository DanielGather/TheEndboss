extends DungeonWorldTestCase

# Neu (PRD Elemente und Zustände 9, Etappe 8): Ein Schalter im Dev-Panel (F7, nur im Debug-Build)
# legt den gewählten Zustand auf alle lebenden Gegner: Brand, Unterkühlung, Einfrieren oder Schock.
# Die Stärke kommt aus der `DungeonDevConfig` (Brand wie nach einem Treffer über 20 % des Lebens,
# Kälte 50), die Regeln aus der `StatusEffectConfig`.


func before_each() -> void:
	super.before_each()
	without_waves()


func _panel(world: DungeonWorld) -> DevUpgradePanel:
	return world.get_node("%DevPanel") as DevUpgradePanel


func _spawn_two(world: DungeonWorld) -> Array[DungeonEnemy]:
	return (
		[
			spawn_enemy(world, "skeleton_melee", Vector2(400.0, 400.0)),
			spawn_enemy(world, "skeleton_melee", Vector2(900.0, 600.0)),
		]
		as Array[DungeonEnemy]
	)


func test_the_panel_offers_the_four_conditions_and_a_button() -> void:
	var world := build_world(true)
	var select := _panel(world).get_node("%ConditionSelect") as OptionButton
	var button := _panel(world).get_node("%ConditionButton") as Button

	assert_eq(select.item_count, EnemyConditionDevTool.Condition.size())
	assert_eq(select.get_item_text(0), "Brand")
	assert_eq(select.get_item_text(2), "Einfrieren")
	assert_eq(button.text, "Zustand auf alle Gegner")


func test_burn_sets_every_enemy_on_fire() -> void:
	var world := build_world(true)
	var enemies := _spawn_two(world)

	assert_eq(_panel(world).apply_condition(EnemyConditionDevTool.Condition.BURN), 2)

	for enemy in enemies:
		assert_true(enemy.conditions.burn.is_burning())


func test_chill_fills_half_the_cold_and_freeze_freezes() -> void:
	var world := build_world(true)
	var enemies := _spawn_two(world)
	var dev := game_content.dungeon.dev_config

	_panel(world).apply_condition(EnemyConditionDevTool.Condition.CHILL)
	assert_almost_eq(enemies[0].conditions.chill.chill, dev.dev_condition_chill, 0.001)
	assert_true(enemies[0].conditions.chill.is_chilled())

	_panel(world).apply_condition(EnemyConditionDevTool.Condition.FREEZE)
	assert_true(enemies[0].conditions.chill.is_frozen())
	assert_true(enemies[1].conditions.chill.is_frozen())


func test_shock_shocks_every_enemy_by_pressing_the_button() -> void:
	var world := build_world(true)
	var enemies := _spawn_two(world)
	var select := _panel(world).get_node("%ConditionSelect") as OptionButton
	select.select(EnemyConditionDevTool.Condition.SHOCK)

	(_panel(world).get_node("%ConditionButton") as Button).pressed.emit()

	assert_true(enemies[0].conditions.shock.is_shocked())
	assert_true(enemies[1].conditions.shock.is_shocked())


func test_the_switch_does_nothing_in_a_release_build() -> void:
	var world := build_world(false)
	var enemies := _spawn_two(world)

	assert_eq(_panel(world).apply_condition(EnemyConditionDevTool.Condition.BURN), 0)

	assert_false(enemies[0].conditions.burn.is_burning())


func test_the_dev_texts_and_values_are_checked() -> void:
	var broken := DungeonDevConfig.new()
	broken.condition_names = ["Brand"] as Array[String]
	broken.dev_condition_chill = 0.0
	broken.dev_condition_burn_hit_percent = -1.0

	var problems := " ".join(broken.validate())

	assert_string_contains(problems, "condition_names")
	assert_string_contains(problems, "dev_condition_chill")
	assert_string_contains(problems, "dev_condition_burn_hit_percent")
