extends DungeonWorldTestCase

# Neu, ohne TS-Vorlage (PRD Crafting-Qualität 5.2, Etappe 8): Im Dungeon nimmt das Funkenschild
# die ersten 5 Treffer auf (kein Schaden), und die Phönixfeder fängt den ersten Tod ab (30 % Leben,
# Unverwundbarkeit, Explosion). Mit Phönixasche zusammen gibt es zwei Wiederbelebungen, erst die
# Feder, dann die Asche.


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]


func after_each() -> void:
	Engine.time_scale = 1.0
	super.after_each()


func _start_with_effects(effect_ids: Array[String]) -> void:
	var entries: Array[GridItemEntry] = []
	var qualities: Dictionary[String, int] = {}
	var assigned: Dictionary[String, String] = {}
	for index in effect_ids.size():
		var instance_id := "crafted-%d" % index
		entries.append(GridItemEntry.create(instance_id, "copper_ring", index, 0, 0))
		qualities[instance_id] = ItemQuality.Tier.ARTWORK
		assigned[instance_id] = effect_ids[index]
	var save := SaveData.create_new(game_content)
	save = save.with_active_grid(entries)
	save = save.with_storage_grid([] as Array[GridItemEntry])
	start_game_with(save.with_quality_data(qualities, assigned, save.quality_pity))


func _deadly_hit(world: DungeonWorld) -> void:
	world._damage_player(world.get_player_vitals().max_hp * 10.0)


func _with_phoenix_ash(world: DungeonWorld) -> void:
	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
	world.choose_upgrade("phoenix_ash")


func test_the_shield_absorbs_the_first_hits_without_damage() -> void:
	_start_with_effects(["spark_shield"] as Array[String])
	var world := build_world()
	var vitals := world.get_player_vitals()

	for hit in 5:
		world._damage_player(20.0)
		world._behaviors.defense.tick(400.0)

	assert_eq(vitals.hp, vitals.max_hp, "fünf Treffer ohne Schaden")
	assert_eq(world._behaviors.defense.get_charges(), 0)


func test_after_the_charges_a_hit_does_damage() -> void:
	_start_with_effects(["spark_shield"] as Array[String])
	var world := build_world()
	for hit in 5:
		world._damage_player(20.0)
		world._behaviors.defense.tick(400.0)

	world._damage_player(20.0)

	var vitals := world.get_player_vitals()
	assert_eq(vitals.hp, vitals.max_hp - 20.0)


func test_a_swarm_in_one_frame_costs_only_one_charge() -> void:
	_start_with_effects(["spark_shield"] as Array[String])
	var world := build_world()

	for hit in 4:
		world._damage_player(20.0)

	assert_eq(world._behaviors.defense.get_charges(), 4)
	var vitals := world.get_player_vitals()
	assert_eq(vitals.hp, vitals.max_hp)


func test_without_the_effect_a_hit_does_damage() -> void:
	var world := build_world()

	world._damage_player(20.0)

	var vitals := world.get_player_vitals()
	assert_eq(vitals.hp, vitals.max_hp - 20.0)


func test_the_feather_revives_with_30_percent_and_explodes() -> void:
	_start_with_effects(["phoenix_feather"] as Array[String])
	var world := build_world()
	var near := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	near.position = world.get_player().position + Vector2(100.0, 0.0)
	near.hp = 1000000.0
	var far := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	far.position = world.get_player().position + Vector2(900.0, 0.0)
	far.hp = 1000000.0
	var max_hp := world.get_player_vitals().max_hp

	_deadly_hit(world)

	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)
	assert_almost_eq(world.get_player_vitals().hp, max_hp * 0.3, 0.001)
	assert_true(world.get_player_vitals().is_invulnerable())
	assert_lt(near.hp, 1000000.0)
	assert_eq(far.hp, 1000000.0)


func test_the_feather_works_only_once() -> void:
	_start_with_effects(["phoenix_feather"] as Array[String])
	var world := build_world()
	_deadly_hit(world)
	world.get_player_vitals().tick(5000.0)

	_deadly_hit(world)

	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.DYING)


func test_feather_and_ash_together_give_two_revivals() -> void:
	_start_with_effects(["phoenix_feather"] as Array[String])
	var world := build_world()
	_with_phoenix_ash(world)
	var max_hp := world.get_player_vitals().max_hp

	_deadly_hit(world)
	assert_almost_eq(world.get_player_vitals().hp, max_hp * 0.3, 0.001, "erst die Feder")
	world.get_player_vitals().tick(5000.0)
	_deadly_hit(world)
	assert_almost_eq(world.get_player_vitals().hp, max_hp * 0.5, 0.001, "dann die Asche")
	world.get_player_vitals().tick(5000.0)
	_deadly_hit(world)

	assert_eq(
		world.get_run().get_phase(), DungeonRun.Phase.DYING, "die dritte Chance gibt es nicht"
	)
