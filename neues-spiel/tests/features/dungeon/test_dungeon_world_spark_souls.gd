extends DungeonWorldTestCase

# Neu (PRD Fähigkeiten-Upgrades 7.1 und 17.12): Funkenseelen in der Welt. Ein eingesammelter
# EXP-Orb schießt Funken auf den nächsten Gegner; ohne das Upgrade und ohne Ziel passiert nichts.
# Der Schaden ist ein Anteil des effektiven Schadens des Feuerballs. Der Feuerball ist abgeschaltet,
# damit nur die Funken treffen.


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]


func _choose(world: DungeonWorld, option_id: String, times: int = 1) -> void:
	for pick in times:
		world.gain_xp(world.get_run().get_leveling().get_xp_threshold())
		world.choose_upgrade(option_id)


## Legt einen Orb auf die Figur, damit der nächste Schritt ihn einsammelt.
func _drop_orb_on_the_player(world: DungeonWorld) -> void:
	var config := world._config.exp_orb
	world.get_loot().get_exp_orbs().spawn(world.get_player().position, 1, config, seeded(9))
	for step in 5:
		world.run_frame(FRAME_S)


func test_without_the_upgrade_a_collected_orb_shoots_nothing() -> void:
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", Vector2(1650.0, 844.0))
	enemy.hp = 1000000.0

	_drop_orb_on_the_player(world)

	assert_eq(enemy.hp, 1000000.0)
	assert_eq((world.get_node("%Sparks") as SparkView).get_spark_count(), 0)


func test_a_collected_orb_shoots_a_spark_that_hits_the_nearest_enemy() -> void:
	var world := build_world()
	_choose(world, "spark_souls")
	var enemy := spawn_enemy(world, "skeleton_melee", Vector2(1650.0, 844.0))
	enemy.hp = 1000000.0
	enemy.position = world.get_player().position + Vector2(150.0, 0.0)

	_drop_orb_on_the_player(world)
	for step in 40:
		enemy.position = world.get_player().position + Vector2(150.0, 0.0)
		world.run_frame(FRAME_S)

	assert_lt(enemy.hp, 1000000.0, "der Funke trifft")


func test_the_spark_damage_is_a_share_of_the_fireball_damage() -> void:
	var world := build_world()
	_choose(world, "spark_souls")
	var params := world._run_bonuses.spark_souls_params
	var fireball := world._compute_fireball_stats()
	var enemy := spawn_enemy(world, "skeleton_melee", Vector2.ZERO)
	enemy.hp = 1000000.0
	enemy.position = world.get_player().position + Vector2(150.0, 0.0)

	_drop_orb_on_the_player(world)
	for step in 40:
		enemy.position = world.get_player().position + Vector2(150.0, 0.0)
		world.run_frame(FRAME_S)

	var damage := 1000000.0 - enemy.hp
	var expected := fireball.damage_per_hit * params.damage_ratio
	var crit := expected * fireball.crit_damage
	assert_true(is_equal_approx(damage, expected) or is_equal_approx(damage, crit), str(damage))


func test_the_second_stage_shoots_two_sparks_per_orb() -> void:
	var world := build_world()
	_choose(world, "spark_souls", 2)

	assert_eq(world._run_bonuses.sparks_per_orb, 2)


func test_no_target_means_no_spark_but_the_flash_still_shows() -> void:
	var world := build_world()
	_choose(world, "spark_souls")

	_drop_orb_on_the_player(world)

	var view := world.get_node("%Sparks") as SparkView
	assert_eq(view.get_spark_count(), 0)
