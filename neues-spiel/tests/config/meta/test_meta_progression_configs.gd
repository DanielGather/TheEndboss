extends GutTest

# Neu (PRD Account-Meilensteine 4.2, 4.3, 5): die Configs der Meilensteine prüfen sich selbst
# (Regel 8), alle .tres im Ordner sind gültig und tragen die Startwerte der PRD.

const META_DIR: String = "res://src/config/meta"
const CONFIG_PATH: String = "res://src/config/meta/meta_progression_config.tres"


func _milestone(kills: int, points: int) -> MilestoneDef:
	var milestone := MilestoneDef.new()
	milestone.required_kills = kills
	milestone.points_awarded = points
	return milestone


func _bonus(stat: Stats.StatKey) -> MetaBonusDef:
	var bonus := MetaBonusDef.new()
	bonus.stat = stat
	bonus.display_name = "Bonus"
	bonus.icon = "⚔️"
	bonus.value_per_point = 1.0
	return bonus


func test_every_meta_resource_is_valid() -> void:
	var resources: Array[Resource] = []
	for resource_script: Script in [
		MetaProgressionConfig, MilestoneConfig, MetaBonusPoolConfig, MetaProgressionResetConfig
	]:
		resources.append_array(ResourceScan.load_all_of_class(META_DIR, resource_script))
	assert_eq(resources.size(), 4)
	for resource in resources:
		var problems: Array[String] = resource.call("validate")
		assert_eq(problems, [] as Array[String], resource.resource_path)


func test_the_milestones_have_the_start_values_of_the_prd() -> void:
	var milestones := (load(CONFIG_PATH) as MetaProgressionConfig).milestones.milestones
	var kills: Array[int] = []
	var points: Array[int] = []
	for milestone in milestones:
		kills.append(milestone.required_kills)
		points.append(milestone.points_awarded)

	assert_eq(
		kills,
		(
			[10, 50, 200, 1000, 5000, 10000, 25000, 50000, 100000, 250000, 625000, 1562500]
			as Array[int]
		)
	)
	assert_eq(points, [1, 1, 1, 2, 2, 3, 3, 4, 5, 5, 6, 6] as Array[int])


func test_the_bonus_pool_has_exactly_the_six_bonuses_of_the_prd() -> void:
	var pool := (load(CONFIG_PATH) as MetaProgressionConfig).bonus_pool
	var expected: Dictionary[Stats.StatKey, float] = {
		# PRD Balancing-Leiter 8 (Entscheidung 14.11.): etwa ein Zehntel der PRD-Werte, damit die
		# Meilensteine im Budget bleiben; Krit und Regeneration so, dass die Anzeige sie noch zeigt.
		Stats.StatKey.ATTACK_DAMAGE: 0.01,
		Stats.StatKey.MAX_HP: 5.0,
		Stats.StatKey.HP_REGEN: 0.01,
		Stats.StatKey.MOVE_SPEED: 0.2,
		Stats.StatKey.CRIT_CHANCE: 0.001,
		Stats.StatKey.CRIT_DAMAGE: 0.001,
	}

	assert_eq(pool.bonuses.size(), 6)
	for stat in expected:
		assert_almost_eq(pool.get_bonus(stat).value_per_point, expected[stat], 0.00001)
	assert_null(pool.get_bonus(Stats.StatKey.LIFESTEAL))
	assert_null(pool.get_bonus(Stats.StatKey.COOLDOWN_REDUCTION))


func test_both_resets_keep_the_progress_by_default() -> void:
	var reset := (load(CONFIG_PATH) as MetaProgressionConfig).reset

	assert_true(reset.milestones_survive_soft_reset)
	assert_true(reset.milestones_survive_hard_reset)


func test_unsorted_or_double_thresholds_are_reported() -> void:
	var config := MilestoneConfig.new()
	config.milestones = [_milestone(50, 1), _milestone(10, 1)] as Array[MilestoneDef]
	assert_eq(config.validate().size(), 1, "unsortiert")

	config.milestones = [_milestone(10, 1), _milestone(10, 2)] as Array[MilestoneDef]
	assert_eq(config.validate().size(), 1, "doppelt")

	config.milestones = [_milestone(10, 1), _milestone(50, 1)] as Array[MilestoneDef]
	assert_eq(config.validate(), [] as Array[String])


func test_a_milestone_needs_kills_and_points() -> void:
	assert_eq(_milestone(0, 0).validate().size(), 2)


func test_lifesteal_cooldown_and_double_stats_are_not_allowed_in_the_pool() -> void:
	var pool := MetaBonusPoolConfig.new()
	pool.bonuses = (
		[_bonus(Stats.StatKey.LIFESTEAL), _bonus(Stats.StatKey.COOLDOWN_REDUCTION)]
		as Array[MetaBonusDef]
	)
	assert_eq(pool.validate().size(), 2)

	pool.bonuses = (
		[_bonus(Stats.StatKey.MAX_HP), _bonus(Stats.StatKey.MAX_HP)] as Array[MetaBonusDef]
	)
	assert_eq(pool.validate().size(), 1, "doppelt")


func test_a_bonus_needs_a_name_an_icon_and_a_positive_value() -> void:
	var bonus := MetaBonusDef.new()
	bonus.value_per_point = 0.0

	assert_eq(bonus.validate().size(), 3)
