extends DungeonWorldTestCase
## Ausrüstung fällt im Dungeon (PRD Item-Affixe 4.6), der ganze Weg in der Welt: Die ersten zwei
## Toten einer neuen Figur lassen die sicheren Start-Teile fallen, eingesammelt zählen sie zum Lauf
## und liegen nach dem Ende mit gewürfelten Werten im Lager. Was liegen bleibt, schuldet der nächste
## Lauf wieder. Feuerball aus, keine Wellen, der Test tötet selbst; der Dungeon des Tests bekommt
## die Ausrüstungs-Beute der Krypta.

const CRYPT_GEAR_PATH: String = "res://src/config/loot/crypt/crypt_gear.tres"
const FAR_AWAY: Vector2 = Vector2(2600.0, 1400.0)


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	dungeon.loot = DungeonLootConfig.new()
	dungeon.loot.gear = load(CRYPT_GEAR_PATH) as GearDropConfig


func _kill_one(world: DungeonWorld) -> void:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.drops = [] as Array[ItemDropDef]
	# Ohne EXP: Ein Level-Aufstieg würde die Karten-Auswahl öffnen, und Aufgeben ginge nicht.
	enemy_def.xp_reward = 0
	var enemy := world.get_horde().spawn(enemy_def, FAR_AWAY, seeded(2))
	enemy.has_entered_world = true
	world.get_horde().apply_damage(enemy.id, 100000.0)
	world.run_frame(FRAME_S)


func _gear_drops(world: DungeonWorld) -> Array[ItemPickup]:
	var gear_drops: Array[ItemPickup] = []
	for drop in world.get_loot().get_item_drops().get_drops():
		if drop.drop.gear != null:
			gear_drops.append(drop)
	return gear_drops


func _pick_up_everything(world: DungeonWorld) -> void:
	play_frames(world, 30)
	for drop in _gear_drops(world):
		world.get_player().place_at(drop.pickup.rest_position)
		play_frames(world, 60)


## Die im Lauf gefundenen Stücke im Lager. Die Starter-Items des Test-Inhalts
## (`SaveFixture.load_content`: starter-0-gear_head, starter-1-gear_hands, starter-2-gear_feet)
## liegen schon vorher dort und tragen keine gewürfelten Werte; sie zählen nicht mit.
func _found_entries() -> Array[GridItemEntry]:
	var found: Array[GridItemEntry] = []
	for grid_entry in GameState.save_data.storage_grid:
		if not grid_entry.instance_id.begins_with("starter-"):
			found.append(grid_entry)
	return found


func test_the_first_two_kills_of_a_new_character_drop_the_starter_pieces() -> void:
	var world := build_world()

	_kill_one(world)
	_kill_one(world)
	_kill_one(world)

	var starters: Array[String] = []
	for drop in _gear_drops(world):
		if drop.drop.gear.is_starter:
			starters.append(drop.drop.item_id)
	assert_eq(starters, ["gear_hands", "gear_chest"] as Array[String])


func test_collected_starter_pieces_lie_in_the_storage_after_the_run() -> void:
	var world := build_world()
	_kill_one(world)
	_kill_one(world)

	_pick_up_everything(world)
	assert_gte(world.get_run().get_gear().size(), 2, "eingesammelt zählt zum Lauf")
	assert_eq(GameState.save_data.meta_progression.gear.pieces.size(), 0, "vor dem Ende nichts")
	give_up(world)
	assert_ne(world.get_run().get_phase(), DungeonRun.Phase.RUNNING, "der Lauf ist zu Ende")

	var gear := GameState.save_data.meta_progression.gear
	assert_eq(gear.starter_granted, 2)
	assert_eq(GameState.get_owed_starter_piece_count(), 0)
	var found_item_ids: Array[String] = []
	for grid_entry in _found_entries():
		found_item_ids.append(grid_entry.item_id)
	assert_has(found_item_ids, "gear_hands")
	assert_has(found_item_ids, "gear_chest")
	assert_eq(found_item_ids.size(), gear.pieces.size(), "jedes gefundene Stück trägt Werte")
	for grid_entry in _found_entries():
		var piece := gear.get_affixes(grid_entry.instance_id)
		assert_not_null(piece, grid_entry.item_id)
		if piece != null:
			assert_eq(piece.affixes.size(), GearAffixConfig.AFFIXES_PER_PIECE)
			assert_eq(piece.origin_id, dungeon.id)
	var reloaded := SaveData.from_dict(
		SaveFixture.through_json(GameState.save_data.to_dict()), game_content
	)
	assert_true(reloaded.is_ok, reloaded.message)


func test_a_starter_piece_left_on_the_ground_is_owed_again() -> void:
	var world := build_world()
	_kill_one(world)
	_kill_one(world)

	give_up(world)
	assert_ne(world.get_run().get_phase(), DungeonRun.Phase.RUNNING, "der Lauf ist zu Ende")

	assert_eq(GameState.save_data.meta_progression.gear.starter_granted, 0)
	assert_eq(GameState.get_owed_starter_piece_count(), 2)
	assert_eq(GameState.save_data.meta_progression.gear.pieces.size(), 0)


func test_a_death_books_the_collected_gear_like_the_other_loot() -> void:
	var world := build_world()
	_kill_one(world)
	_pick_up_everything(world)
	var collected := world.get_run().get_gear().size()
	assert_gte(collected, 1)

	kill_the_player(world)
	wait_for_the_death(world)

	var gear := GameState.save_data.meta_progression.gear
	assert_eq(gear.pieces.size() + gear.pending.size(), collected)
	assert_eq(gear.starter_granted, 1)
	assert_eq(GameState.get_owed_starter_piece_count(), 1)
