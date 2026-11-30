extends GutTest

# Zu den Verweisprüfungen (`validateEnemyDrops` und der Verweis der Wellen auf `DUNGEON_ENEMY_DEFS`)
# gibt es in der Referenz nur die Drop-Tests (siehe `test_dungeon_content_references.gd`); alle
# Tests hier sind neu. `DungeonContent` bündelt Dungeon-Config, Fähigkeiten, Gegner und Dev-Schalter
# (wie `GameContent` das ganze Spiel) und prüft, was die einzelnen Teile nicht wissen können: die
# Gegner der Wellen existieren, Gegner-IDs sind eindeutig. Die Items prüft `GameContent`.

const CONTENT_DIRECTORY: String = "res://src/config/dungeon"
const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"


func _problems_of(content: DungeonContent) -> String:
	return " ".join(content.validate())


func test_all_dungeon_content_files_are_valid() -> void:
	var all_contents := ResourceScan.load_all_of_class(CONTENT_DIRECTORY, DungeonContent)

	assert_gt(all_contents.size(), 0, "Keine DungeonContent-.tres unter %s" % CONTENT_DIRECTORY)
	for content in all_contents:
		assert_eq(
			(content as DungeonContent).validate(), [] as Array[String], content.resource_path
		)


func test_the_real_content_bundles_everything_of_the_dungeon() -> void:
	var content := load(CONTENT_PATH) as DungeonContent
	assert_not_null(content, "%s lässt sich nicht als DungeonContent laden" % CONTENT_PATH)
	if content == null:
		return

	assert_not_null(content.dungeon_config)
	assert_not_null(content.abilities)
	assert_not_null(content.dev_config)
	var enemy_ids: Array[String] = []
	for enemy_def in content.enemies:
		enemy_ids.append(enemy_def.id)
	assert_eq(
		enemy_ids,
		(
			["skeleton_melee", "goblin_ranged", "cultist_mage", "ghoul", "plague_ghoul"]
			as Array[String]
		)
	)


func test_the_fixture_content_is_valid() -> void:
	assert_eq(DungeonContentFixture.build_content().validate(), [] as Array[String])


func test_a_fresh_content_is_invalid() -> void:
	assert_false(DungeonContent.new().validate().is_empty())


func test_missing_parts_are_reported_by_name() -> void:
	for property_name: String in ["dungeon_config", "abilities", "dev_config"]:
		var content := DungeonContentFixture.build_content()
		content.set(property_name, null)

		assert_string_contains(_problems_of(content), "%s fehlt" % property_name)


func test_problems_of_a_part_are_reported_with_its_name() -> void:
	var content := DungeonContentFixture.build_content()
	content.upgrade_pool.choices_per_level_up = 0
	content.abilities.fireball.base_range_px = 0.0
	content.dev_config.starting_xp = -1

	var problems := _problems_of(content)

	assert_string_contains(problems, "upgrade_pool: choices_per_level_up")
	assert_string_contains(problems, "abilities: fireball: base_range_px")
	assert_string_contains(problems, "dev_config: starting_xp")


func test_a_problem_of_an_enemy_is_reported_with_its_id() -> void:
	var content := DungeonContentFixture.build_content()
	content.enemies[0].hp = 0.0

	assert_string_contains(_problems_of(content), 'Gegner "skeleton_melee": hp')


func test_a_missing_enemy_entry_is_reported() -> void:
	var content := DungeonContentFixture.build_content()
	content.enemies = [null] as Array[EnemyDef]

	assert_string_contains(_problems_of(content), "enemies[0]")


func test_a_duplicate_enemy_id_is_reported() -> void:
	var content := DungeonContentFixture.build_content()
	content.enemies = (
		[EnemyFixture.build_melee("skeleton_melee"), EnemyFixture.build_ranged("skeleton_melee")]
		as Array[EnemyDef]
	)

	assert_string_contains(_problems_of(content), 'doppelte Gegner-ID "skeleton_melee"')


func test_a_wave_that_names_an_unknown_enemy_is_reported_with_wave_and_entry() -> void:
	var content := DungeonContentFixture.build_content()
	content.dungeons[0].scripted_waves[1].spawns[0].enemy_id = "goblin_ranged"

	var problems := _problems_of(content)

	assert_string_contains(problems, 'waves[1].spawns[0]: Gegner "goblin_ranged" ist unbekannt')


func test_waves_may_name_every_enemy_of_the_content() -> void:
	var content := DungeonContentFixture.build_content()
	content.enemies = (
		[EnemyFixture.build_melee("skeleton_melee"), EnemyFixture.build_ranged("goblin_ranged")]
		as Array[EnemyDef]
	)
	content.dungeons[0].scripted_waves[1].spawns[0].enemy_id = "goblin_ranged"

	assert_eq(content.validate(), [] as Array[String])


func test_get_enemy_finds_an_enemy_by_id_and_gives_null_for_an_unknown_one() -> void:
	var content := DungeonContentFixture.build_content()

	assert_same(content.get_enemy("skeleton_melee"), content.enemies[0])
	assert_null(content.get_enemy("does_not_exist"))


func test_an_enemy_without_a_wave_is_valid() -> void:
	# Ein Gegner darf in der Config stehen, ohne dass eine Welle ihn nennt (Vorrat zum Ausprobieren).
	var content := DungeonContentFixture.build_content()
	content.enemies.append(EnemyFixture.build_ranged("goblin_ranged"))

	assert_eq(content.validate(), [] as Array[String])


func test_a_missing_wave_does_not_stop_the_check_of_the_others() -> void:
	var content := DungeonContentFixture.build_content()
	content.dungeons[0].scripted_waves[0] = null
	content.dungeons[0].scripted_waves[1].spawns[0].enemy_id = "ghost"

	var problems := _problems_of(content)

	assert_string_contains(problems, "waves[0] fehlt")
	assert_string_contains(problems, 'waves[1].spawns[0]: Gegner "ghost" ist unbekannt')
