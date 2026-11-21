extends GutTest

# Neu (Wunsch von Daniel vom 21.11.2026): Dungeons lassen sich ohne Ende hochstufen, und die
# Steigerung der Stufen geht einfach weiter. Die Credits, die der Wellen-Director je Sekunde
# bekommt, wachsen mit jeder Stufe weiter (vorher bei ×2,5 gedeckelt, also ab Stufe 51 nicht mehr),
# Leben und Schaden der Gegner ebenso. Bewusst gedeckelt bleiben Lauf-, Angriffs- und Geschosstempo,
# damit das Ausweichen spielbar bleibt (`ScalingCurve.max_multiplier`, `EnemyScalingLimits`).

const DIRECTOR_PATH: String = "res://src/config/dungeon/scaling/director.tres"
const ENEMY_SCALING_PATH: String = "res://src/config/dungeon/scaling/enemy_scaling.tres"


func test_the_director_gets_more_credits_on_every_higher_tier() -> void:
	var director := load(DIRECTOR_PATH) as DirectorConfig
	var curve := director.credits_per_tier

	assert_eq(curve.max_multiplier, INF, "keine Obergrenze")
	var previous := curve.evaluate(0)
	for tier: int in [2, 10, 51, 52, 100, 200, 1000]:
		var multiplier := curve.evaluate(tier - 1)
		assert_gt(multiplier, previous, "Stufe %d" % tier)
		previous = multiplier


func test_enemy_life_and_damage_keep_growing_with_the_tier() -> void:
	var scaling := load(ENEMY_SCALING_PATH) as EnemyScalingConfig

	for stat: StatScaling in [scaling.hp, scaling.damage]:
		assert_gt(stat.get_tier_multiplier(100), stat.get_tier_multiplier(50))
		assert_gt(stat.get_tier_multiplier(50), stat.get_tier_multiplier(5))


func test_the_speed_of_enemies_stays_capped_so_dodging_stays_possible() -> void:
	var scaling := load(ENEMY_SCALING_PATH) as EnemyScalingConfig

	for stat: StatScaling in [scaling.move_speed, scaling.attack_speed, scaling.projectile_speed]:
		assert_lte(stat.get_tier_multiplier(1000), 1.5)
