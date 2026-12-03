extends GutTest

# Neu (PRD Elemente und Zustände 8.1, Etappe 5): Der Wirkungsbereich vergrößert den Radius jeder
# Fähigkeit mit Tag Fläche oder Aura (addiert zu den Radius-Zuschlägen der Effekte) und die
# Explosion des Glutbersten, auch im Boss-Kampf. Erwartet: Radius der Config mal (1 + Zuschläge +
# Wirkungsbereich); 20 % Wirkungsbereich = Faktor 1,2.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const TOLERANCE: float = 0.0001
const AREA: float = 0.2

var _content: DungeonContent


func before_all() -> void:
	_content = load(CONTENT_PATH) as DungeonContent


func _character(area_of_effect: float = AREA) -> AbilityCharacterStats:
	var stats := AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0)
	stats.area_of_effect = area_of_effect
	return stats


func _explosion(radius_px: float) -> ExplosionOnImpactEffect:
	var effect := ExplosionOnImpactEffect.new()
	effect.radius_px = radius_px
	effect.damage_multiplier = 0.5
	return effect


func test_the_firewave_grows_by_twenty_percent() -> void:
	var config := _content.abilities.firewave

	var stats := FirewaveStats.compute(config, _character())

	assert_almost_eq(stats.radius_px, config.radius_px * 1.2, TOLERANCE)


func test_area_of_effect_adds_to_the_area_cards() -> void:
	var config := _content.abilities.firewave
	var card := AreaBonusEffect.new()
	card.percent = 10.0

	var stats := FirewaveStats.compute(config, _character(), [card] as Array[AbilityUpgradeEffect])

	assert_almost_eq(stats.radius_px, config.radius_px * (1.0 + 0.1 + 0.2), TOLERANCE)


func test_flame_cloak_meteor_shower_and_firestorm_grow_as_well() -> void:
	var abilities := _content.abilities

	var none: Array[AbilityUpgradeEffect] = []
	var cloak := FlameCloakStats.compute(abilities.flame_cloak, _character(), none)
	var meteors := MeteorShowerStats.compute(abilities.meteor_shower, _character(), none)
	var storm := FirestormStats.compute(
		abilities.firestorm,
		abilities,
		_character(),
		[] as Array[AbilityUpgradeEffect],
		[] as Array[AbilityUpgradeEffect],
		[] as Array[AbilityUpgradeEffect]
	)

	assert_almost_eq(cloak.radius_px, abilities.flame_cloak.radius_px * 1.2, TOLERANCE)
	assert_almost_eq(meteors.radius_px, abilities.meteor_shower.radius_px * 1.2, TOLERANCE)
	assert_almost_eq(storm.radius_px, abilities.firestorm.radius_px * 1.2, TOLERANCE)


func test_the_ember_quake_ring_counts_the_area_only_once() -> void:
	var abilities := _content.abilities
	var none: Array[AbilityUpgradeEffect] = []

	var quake := EmberQuakeStats.compute(
		abilities.ember_quake, abilities, _character(), none, none, none
	)

	assert_almost_eq(
		quake.ring_radius_px,
		abilities.firewave.radius_px * 1.2 * abilities.ember_quake.ring_radius_ratio,
		TOLERANCE
	)


func test_the_ember_burst_explosion_grows_in_the_dungeon() -> void:
	var effects: Array[AbilityUpgradeEffect] = [_explosion(80.0)]

	var stats := AbilityStats.compute(_content.abilities.fireball, _character(), effects)

	assert_almost_eq(stats.explosion_radius_px, 80.0 * 1.2, TOLERANCE)


func test_the_ember_burst_explosion_grows_in_the_boss_fight() -> void:
	var effects: Array[AbilityUpgradeEffect] = [_explosion(80.0)]

	assert_almost_eq(
		BossFireballBoost.from_effects(effects, null, AREA).explosion_radius, 96.0, TOLERANCE
	)
	assert_almost_eq(BossFireballBoost.from_effects(effects).explosion_radius, 80.0, TOLERANCE)


func test_without_area_of_effect_nothing_changes() -> void:
	var config := _content.abilities.firewave

	assert_almost_eq(
		FirewaveStats.compute(config, _character(0.0)).radius_px, config.radius_px, TOLERANCE
	)


func test_the_values_come_from_the_final_stats_and_survive_the_run_bonuses() -> void:
	var final_stats := FinalStats.new()
	final_stats.attack_damage = StatBreakdown.create(1.0, 0.0, 0.0, 1.0)
	final_stats.crit_damage = StatBreakdown.create(2.0, 0.0, 0.0, 2.0)
	final_stats.area_of_effect = StatBreakdown.create(0.0, 0.3, 0.0, 0.3)
	final_stats.status_power = StatBreakdown.create(0.0, 0.5, 0.0, 0.5)
	var character_config := load("res://src/config/character_config.tres") as CharacterConfig

	var stats := AbilityCharacterStats.from_final_stats(final_stats, character_config)
	var in_run := stats.with_run_bonuses(AbilityEffectTally.new())

	assert_almost_eq(in_run.area_of_effect, 0.3, TOLERANCE)
	assert_almost_eq(in_run.status_power, 0.5, TOLERANCE)
