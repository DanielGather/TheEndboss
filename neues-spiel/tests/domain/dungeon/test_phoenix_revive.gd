extends GutTest

# Neu (PRD Fähigkeiten-Upgrades 8.1 und 17.13): Phönixasche fängt den ersten Tod ab. Die
# Entscheidung
# ist rein: Das Upgrade muss gewählt und unverbraucht sein, die Figur tot; dann Leben auf einen
# Anteil, Unverwundbarkeit und eine Explosion um die Figur; danach ist es verbraucht.

const TOLERANCE: float = 0.001

var _effect: PhoenixAshEffect
var _bonuses: AbilityEffectTally
var _upgrades: RunUpgradeState
var _vitals: PlayerVitals


func before_each() -> void:
	_effect = PhoenixAshEffect.new()
	_bonuses = AbilityEffectTally.from_effects([_effect] as Array[AbilityUpgradeEffect])
	_upgrades = RunUpgradeState.new()
	_vitals = PlayerVitals.create(200.0)
	_vitals.hp = 0.0


func test_a_dead_figure_with_the_upgrade_is_revived_with_half_its_life() -> void:
	var revive := PhoenixRevive.try_revive(_bonuses, _upgrades, _vitals, 40.0)

	assert_not_null(revive)
	assert_almost_eq(_vitals.hp, 100.0, TOLERANCE)
	assert_true(_vitals.is_invulnerable())
	assert_almost_eq(_vitals.get_invulnerability_remaining_ms(), 1500.0, TOLERANCE)


func test_the_explosion_has_the_radius_and_three_times_the_start_ability_damage() -> void:
	var revive := PhoenixRevive.try_revive(_bonuses, _upgrades, _vitals, 40.0)

	assert_eq(revive.explosion_radius_px, 250.0)
	assert_almost_eq(revive.explosion_damage, 120.0, TOLERANCE)


func test_the_explosion_hits_every_enemy_in_the_radius_without_crit() -> void:
	var revive := PhoenixRevive.try_revive(_bonuses, _upgrades, _vitals, 40.0)
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("near", Vector2(200.0, 0.0), 20.0),
		TargetCandidate.create("edge", Vector2(270.0, 0.0), 20.0),
		TargetCandidate.create("far", Vector2(300.0, 0.0), 20.0),
	]

	var hits := revive.create_hits(Vector2.ZERO, enemies)

	assert_eq(hits.size(), 2)
	assert_eq(hits[0].target_id, "near")
	assert_eq(hits[1].target_id, "edge")
	assert_false(hits[0].is_crit)


func test_it_works_only_once() -> void:
	PhoenixRevive.try_revive(_bonuses, _upgrades, _vitals, 40.0)
	_vitals.hp = 0.0

	var second := PhoenixRevive.try_revive(_bonuses, _upgrades, _vitals, 40.0)

	assert_null(second)
	assert_eq(_vitals.hp, 0.0)
	assert_true(_upgrades.is_effect_consumed(_effect))


func test_without_the_upgrade_nothing_happens() -> void:
	var none := AbilityEffectTally.from_effects([] as Array[AbilityUpgradeEffect])

	assert_null(PhoenixRevive.try_revive(none, _upgrades, _vitals, 40.0))
	assert_eq(_vitals.hp, 0.0)


func test_a_living_figure_is_not_revived_and_the_upgrade_is_kept() -> void:
	_vitals.hp = 10.0

	assert_null(PhoenixRevive.try_revive(_bonuses, _upgrades, _vitals, 40.0))
	assert_false(_upgrades.is_effect_consumed(_effect))


func test_the_revival_is_not_a_heal() -> void:
	_vitals.revive(0.25)

	assert_almost_eq(_vitals.hp, 50.0, TOLERANCE)
	assert_eq(_vitals.max_hp, 200.0)


func test_the_effect_is_valid_and_rejects_nonsense() -> void:
	assert_eq(_effect.validate(), [] as Array[String])
	_effect.revive_hp_ratio = 0.0
	_effect.explosion_radius_px = 0.0
	_effect.slowmo_time_scale = 0.0

	var problems := " ".join(_effect.validate())

	assert_string_contains(problems, "revive_hp_ratio")
	assert_string_contains(problems, "explosion_radius_px")
	assert_string_contains(problems, "slowmo_time_scale")
