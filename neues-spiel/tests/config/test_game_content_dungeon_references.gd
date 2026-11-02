extends GutTest

# Portiert aus dungeon-enemies.config.test.ts (TheIdle, features/dungeon/config/), 3 der 9 Tests
# von `validateEnemyDrops` ("accepts the real config as shipped", "rejects an unknown item",
# "rejects equipment, which cannot live in the quantity inventory"). Die übrigen sechs stehen in
# `test_item_drop_def.gd` (4), `test_enemy_def.gd` (1) und `test_dungeon_enemies_config.gd` (1).
# Ein Gegner kann nicht wissen, welche Items es gibt; das prüft `GameContent.validate()` gegen seine
# Item-Liste. Dazu der Verweis des Dungeons als Ganzes (`dungeon`). Aufbau: `tests/config/
# content_fixture.gd`; eine geladene `.tres` wird nie verändert.

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


func _content_with_drops(drops: Array[ItemDropDef]) -> GameContent:
	var content := ContentFixture.build_content()
	content.dungeon.enemies[0].drops = drops
	return content


func test_accepts_the_real_config_as_shipped() -> void:
	var content := load(GAME_CONTENT_PATH) as GameContent
	assert_not_null(content, "%s lässt sich nicht als GameContent laden" % GAME_CONTENT_PATH)
	if content == null:
		return

	assert_not_null(content.dungeon)
	assert_eq(content.validate(), [] as Array[String])


func test_the_fixture_content_with_a_dungeon_is_valid() -> void:
	assert_eq(ContentFixture.build_content().validate(), [] as Array[String])


func test_rejects_an_unknown_item() -> void:
	var drop := EnemyFixture.build_drop("does_not_exist")

	var problems := _content_with_drops([drop] as Array[ItemDropDef]).validate()

	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	assert_string_contains(problems[0], 'Gegner "skeleton_melee"')
	assert_string_contains(problems[0], "drops[0]")
	assert_string_contains(problems[0], '"does_not_exist" ist ein unbekanntes Item')


func test_rejects_equipment_which_cannot_live_in_the_quantity_inventory() -> void:
	var drop := EnemyFixture.build_drop("iron_hat")

	var problems := _content_with_drops([drop] as Array[ItemDropDef]).validate()

	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	assert_string_contains(problems[0], '"iron_hat" ist Ausrüstung')
	assert_string_contains(problems[0], "nur Rohstoffe")


func test_accepts_every_resource_item_as_a_drop() -> void:
	var drops: Array[ItemDropDef] = [
		EnemyFixture.build_drop("raw_ore_copper"), EnemyFixture.build_drop("ingot_copper")
	]

	assert_eq(_content_with_drops(drops).validate(), [] as Array[String])


func test_every_drop_of_every_enemy_is_checked_and_reported_with_its_position() -> void:
	var content := ContentFixture.build_content()
	content.dungeon.enemies.append(EnemyFixture.build_ranged("goblin_ranged"))
	content.dungeon.enemies[0].drops = (
		[EnemyFixture.build_drop("raw_ore_copper"), EnemyFixture.build_drop("nope")]
		as Array[ItemDropDef]
	)
	content.dungeon.enemies[1].drops = [EnemyFixture.build_drop("iron_hat")] as Array[ItemDropDef]

	var problems := content.validate()

	assert_eq(problems.size(), 2, "Probleme: %s" % [problems])
	assert_string_contains(problems[0], 'Gegner "skeleton_melee": drops[1]')
	assert_string_contains(problems[1], 'Gegner "goblin_ranged": drops[0]')


func test_an_enemy_without_drops_needs_no_items() -> void:
	var content := _content_with_drops([] as Array[ItemDropDef])
	content.items.clear()

	var problems := content.validate()

	for problem in problems:
		assert_false("drops" in problem, problem)


func test_a_missing_dungeon_is_reported() -> void:
	var content := ContentFixture.build_content()
	content.dungeon = null

	var problems := content.validate()

	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	assert_string_contains(problems[0], "dungeon fehlt")


func test_a_problem_of_the_dungeon_is_reported_with_its_prefix() -> void:
	var content := ContentFixture.build_content()
	content.dungeon.dungeon_config.upgrade_choices_per_level_up = 0

	var problems := content.validate()

	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	assert_string_contains(problems[0], "dungeon: dungeon_config: upgrade_choices_per_level_up")


func test_an_unreachable_enemy_of_a_wave_is_reported_through_the_game_content() -> void:
	var content := ContentFixture.build_content()
	content.dungeon.dungeons[0].scripted_waves[0].spawns[0].enemy_id = "ghost"

	var problems := content.validate()

	assert_eq(problems.size(), 1, "Probleme: %s" % [problems])
	assert_string_contains(problems[0], 'Gegner "ghost" ist unbekannt')


func test_a_missing_drop_or_one_without_an_item_is_left_to_the_enemy_check() -> void:
	# Die Verweisprüfung überspringt sie; gemeldet wird je ein Problem aus `EnemyDef.validate()`.
	var no_item_drop := EnemyFixture.build_drop("")
	var content := _content_with_drops([null, no_item_drop] as Array[ItemDropDef])

	var problems := content.validate()

	assert_eq(problems.size(), 2, "Probleme: %s" % [problems])
	assert_string_contains(problems[0], "drops[0] fehlt")
	assert_string_contains(problems[1], "drops[1]: item_id fehlt")
