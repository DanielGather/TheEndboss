extends GutTest

# Portiert aus dungeon-enemies.config.test.ts (TheIdle, features/dungeon/config/), 1 der 9 Tests
# ("accepts an enemy without drops"); der Rest steht in `test_item_drop_def.gd` (4), in
# `test_dungeon_content_references.gd` (3) und in `test_dungeon_enemies_config.gd` (1). Dazu
# neue Tests für den gemeinsamen Teil aller Gegner (die Referenz prüft nur die Drops). `EnemyDef`
# ist eine abstrakte Basis; die Art steckt in der Klasse (`MeleeEnemyDef`, `RangedEnemyDef`,
# `MageEnemyDef`), nicht in einem Text `archetype` mit optionalen Feldern (Regel 4).


func test_accepts_an_enemy_without_drops() -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.drops = [] as Array[ItemDropDef]

	assert_eq(enemy_def.validate(), [] as Array[String])


func test_a_complete_enemy_of_every_kind_is_valid() -> void:
	assert_eq(EnemyFixture.build_melee().validate(), [] as Array[String])
	assert_eq(EnemyFixture.build_ranged().validate(), [] as Array[String])
	assert_eq(EnemyFixture.build_mage().validate(), [] as Array[String])


func test_a_fresh_enemy_of_every_kind_is_invalid() -> void:
	assert_false(MeleeEnemyDef.new().validate().is_empty())
	assert_false(RangedEnemyDef.new().validate().is_empty())
	assert_false(MageEnemyDef.new().validate().is_empty())


func test_a_missing_id_or_name_is_reported() -> void:
	for property_name: String in ["id", "display_name"]:
		var enemy_def := EnemyFixture.build_melee()
		enemy_def.set(property_name, "")

		assert_string_contains(EnemyFixture.problems_of(enemy_def), property_name)


func test_a_size_life_or_speed_of_zero_below_zero_or_not_finite_is_reported() -> void:
	for property_name: String in ["size_px", "hp", "move_speed_px"]:
		for invalid_value: float in [0.0, -1.0, NAN, INF]:
			var enemy_def := EnemyFixture.build_melee()
			enemy_def.set(property_name, invalid_value)

			assert_string_contains(
				EnemyFixture.problems_of(enemy_def),
				property_name,
				"%s %s" % [property_name, invalid_value]
			)


func test_a_negative_xp_reward_is_reported_but_zero_is_valid() -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.xp_reward = 0
	assert_eq(enemy_def.validate(), [] as Array[String])

	enemy_def.xp_reward = -1
	assert_string_contains(EnemyFixture.problems_of(enemy_def), "xp_reward")


func test_a_problem_of_a_drop_is_reported_with_its_position() -> void:
	var enemy_def := EnemyFixture.build_melee()
	var broken_drop := EnemyFixture.build_drop()
	broken_drop.quantity_min = 0
	enemy_def.drops = [EnemyFixture.build_drop(), broken_drop] as Array[ItemDropDef]

	assert_string_contains(EnemyFixture.problems_of(enemy_def), "drops[1]: quantity_min")


func test_a_missing_drop_entry_is_reported() -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.drops = [null] as Array[ItemDropDef]

	assert_string_contains(EnemyFixture.problems_of(enemy_def), "drops[0]")


func test_a_missing_sprite_is_reported() -> void:
	for enemy_def: EnemyDef in [
		EnemyFixture.build_melee(), EnemyFixture.build_ranged(), EnemyFixture.build_mage()
	]:
		enemy_def.set("sprite", null)

		assert_string_contains(EnemyFixture.problems_of(enemy_def), "sprite fehlt")


func test_a_problem_of_the_sprite_is_reported_with_its_prefix() -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.sprite.walk = null

	assert_string_contains(EnemyFixture.problems_of(enemy_def), "sprite: walk fehlt")


func test_each_kind_gives_its_own_sprite_through_the_base() -> void:
	var melee := EnemyFixture.build_melee()
	var ranged := EnemyFixture.build_ranged()
	var mage := EnemyFixture.build_mage()

	assert_same(melee.get_sprite(), melee.sprite)
	assert_same(ranged.get_sprite(), ranged.sprite)
	assert_same(mage.get_sprite(), mage.sprite)
