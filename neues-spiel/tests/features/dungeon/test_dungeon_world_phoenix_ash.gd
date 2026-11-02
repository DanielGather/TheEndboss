extends DungeonWorldTestCase

# Neu (PRD Fähigkeiten-Upgrades 8.1 und 17.13): Phönixasche in der Welt. Der erste Tod wird
# abgefangen (Leben, Unverwundbarkeit, Explosion, Zeitlupe), das Upgrade ist danach verbraucht und
# in der Leiste ausgegraut, der zweite Tod beendet den Lauf wie immer.


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]


func after_each() -> void:
	Engine.time_scale = 1.0
	super.after_each()


func _with_phoenix(world: DungeonWorld) -> void:
	world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
	world.choose_upgrade("phoenix_ash")


func _deadly_hit(world: DungeonWorld) -> void:
	world._damage_player(world.get_player_vitals().max_hp * 10.0)


func test_without_the_upgrade_a_deadly_hit_starts_the_death() -> void:
	var world := build_world()

	_deadly_hit(world)

	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.DYING)


func test_with_the_upgrade_the_first_deadly_hit_revives_the_player() -> void:
	var world := build_world()
	_with_phoenix(world)
	var max_hp := world.get_player_vitals().max_hp

	_deadly_hit(world)

	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.RUNNING)
	assert_true(world.get_player_vitals().is_alive())
	assert_almost_eq(world.get_player_vitals().hp, max_hp * 0.5, 0.001)
	assert_true(world.get_player_vitals().is_invulnerable())


func test_the_explosion_hits_enemies_around_the_player() -> void:
	var world := build_world()
	_with_phoenix(world)
	var near := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	near.position = world.get_player().position + Vector2(100.0, 0.0)
	near.hp = 1000000.0
	var far := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	far.position = world.get_player().position + Vector2(900.0, 0.0)
	far.hp = 1000000.0

	_deadly_hit(world)

	assert_lt(near.hp, 1000000.0)
	assert_eq(far.hp, 1000000.0)


func test_the_slow_motion_starts_and_the_speed_is_normal_again_when_the_world_leaves() -> void:
	var world := build_world()
	_with_phoenix(world)

	_deadly_hit(world)

	assert_lt(Engine.time_scale, 1.0)
	world.get_parent().remove_child(world)
	assert_eq(Engine.time_scale, 1.0)
	world.free()


func test_the_figure_cannot_be_hurt_while_invulnerable() -> void:
	var world := build_world()
	_with_phoenix(world)
	_deadly_hit(world)
	var hp_after_revival := world.get_player_vitals().hp

	world._damage_player(50.0)

	assert_eq(world.get_player_vitals().hp, hp_after_revival)


func test_after_the_invulnerability_the_figure_can_be_hurt_again() -> void:
	var world := build_world()
	_with_phoenix(world)
	_deadly_hit(world)
	world.get_player_vitals().tick(5000.0)
	var hp_before := world.get_player_vitals().hp

	world._damage_player(10.0)

	assert_lt(world.get_player_vitals().hp, hp_before)


func test_the_second_deadly_hit_ends_the_run() -> void:
	var world := build_world()
	_with_phoenix(world)
	_deadly_hit(world)
	world.get_player_vitals().tick(5000.0)

	_deadly_hit(world)

	assert_eq(world.get_run().get_phase(), DungeonRun.Phase.DYING)


func test_the_used_up_upgrade_is_greyed_out_in_the_bar() -> void:
	var world := build_world()
	_with_phoenix(world)
	var bar := world.get_node("%UpgradeBar") as UpgradeBar
	assert_eq(bar.get_entries()[0].modulate.a, 1.0, "vor dem Tod voll sichtbar")

	_deadly_hit(world)
	world._refresh_ability_list()

	assert_lt(bar.get_entries()[0].modulate.a, 1.0, "verbraucht = ausgegraut")


func test_the_phoenix_is_not_offered_again_after_it_was_chosen() -> void:
	var world := build_world()
	_with_phoenix(world)

	var state := world.get_run().get_leveling().get_upgrades()
	var option := game_content.dungeon.abilities.get_upgrade("phoenix_ash")

	assert_true(state.is_maxed("phoenix_ash"))
	assert_eq(option.rarity, UpgradeRarity.Rarity.LEGENDARY)
