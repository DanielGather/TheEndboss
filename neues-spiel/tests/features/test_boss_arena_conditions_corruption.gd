extends ArenaCombatTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 6.4, Etappe 7): die gewöhnlichen Zusatzboni verderbter
# Runen im Boss-Kampf (`BossArenaConditions`), nur an Treffern des Zaubers, nie an Kunstwerken.
# Jedes Ziel zählt als Boss; Erstschlag und Gnadenstoß richten sich nach dem Leben des Bosses.
# Elementgeprägt kommt auf den Treffer und legt den fremden Zustand auf; Schildfunke und Blutquell
# zählen jeden Krit. Zahlen aus der echten `rune_corruption_config.tres` nachgerechnet.

const CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const CORRUPTION_PATH: String = "res://src/config/runes/corruption/rune_corruption_config.tres"
const BOSS: int = BossCharacter.BOSS_TARGET_ID
const ADD: int = 5
const TOLERANCE: float = 0.0001

var _rules: StatusEffectConfig
var _corruption: RuneCorruptionConfig


## Ein Boss, dessen Leben der Test setzt.
class LifeBoss:
	extends FakeMultiTargetBoss
	var life_fraction: float = 1.0

	func get_hp_fraction() -> float:
		return life_fraction


func before_all() -> void:
	super.before_all()
	_rules = load(CONFIG_PATH) as StatusEffectConfig
	_corruption = load(CORRUPTION_PATH) as RuneCorruptionConfig


func _boss(life_fraction: float = 1.0) -> LifeBoss:
	var boss := autofree(LifeBoss.new()) as LifeBoss
	boss.life_fraction = life_fraction
	boss.targets = [
		CombatTarget.create(BOSS, boss.get_hitbox(), CombatTarget.Kind.BOSS),
		CombatTarget.create(ADD, boss.get_hitbox(), CombatTarget.Kind.ADD),
	]
	return boss


func _glue(
	bonuses: Dictionary[StringName, Element.Kind], boss: BossCharacter, element := Element.Kind.FIRE
) -> BossArenaConditions:
	var boost := BossFireballBoost.new()
	boost.element = element
	for bonus_id: StringName in bonuses:
		_corruption.get_bonus(bonus_id).add_to(boost.corruption_shape, bonuses[bonus_id])
	return BossArenaConditions.create(_rules, boost, 0.0, boss, null)


func _bonus(bonus_id: StringName) -> CorruptionBonusDef:
	return _corruption.get_bonus(bonus_id)


func _boosted(glue: BossArenaConditions, target_id: int, is_artwork: bool = false) -> float:
	return glue.boost_hit(target_id, DamageRoll.create(100.0, false), is_artwork).damage


func test_first_strike_only_hits_the_boss_at_full_life_harder() -> void:
	var factor := (
		1.0 + (_bonus(&"first_strike") as FirstStrikeBonusDef).damage_bonus_percent / 100.0
	)
	var full := _glue({&"first_strike": Element.Kind.NONE}, _boss(1.0))
	var hurt := _glue({&"first_strike": Element.Kind.NONE}, _boss(0.5))

	assert_almost_eq(_boosted(full, BOSS), 100.0 * factor, TOLERANCE)
	assert_almost_eq(_boosted(hurt, BOSS), 100.0, TOLERANCE)
	assert_almost_eq(_boosted(full, ADD), 100.0, TOLERANCE, "Leben des Dieners unbekannt")


func test_big_game_hunter_counts_every_target_of_the_boss_fight_as_boss() -> void:
	var hunter := _bonus(&"big_game_hunter") as BigGameHunterBonusDef
	var glue := _glue({&"big_game_hunter": Element.Kind.NONE}, _boss(0.5))

	var factor := 1.0 + hunter.strong_damage_bonus_percent / 100.0
	assert_almost_eq(_boosted(glue, BOSS), 100.0 * factor, TOLERANCE)
	assert_almost_eq(_boosted(glue, ADD), 100.0 * factor, TOLERANCE)


func test_coup_de_grace_hits_a_boss_below_the_threshold_harder_instead_of_killing() -> void:
	var grace := _bonus(&"coup_de_grace") as CoupDeGraceBonusDef
	var below := grace.life_threshold_percent / 100.0 / 2.0
	var low := _glue({&"coup_de_grace": Element.Kind.NONE}, _boss(below))
	var high := _glue({&"coup_de_grace": Element.Kind.NONE}, _boss(0.5))

	var factor := 1.0 + grace.boss_damage_bonus_percent / 100.0
	assert_almost_eq(_boosted(low, BOSS), 100.0 * factor, TOLERANCE)
	assert_almost_eq(_boosted(high, BOSS), 100.0, TOLERANCE)


func test_artwork_hits_get_no_bonus() -> void:
	var glue := _glue(
		{&"first_strike": Element.Kind.NONE, &"element_imprint": Element.Kind.FROST}, _boss()
	)

	assert_almost_eq(_boosted(glue, BOSS, true), 100.0, TOLERANCE)


func test_afterburner_makes_burn_and_shock_last_longer_on_the_boss() -> void:
	var factor := (
		1.0 + (_bonus(&"afterburner") as AfterburnerBonusDef).duration_bonus_percent / 100.0
	)
	var fire := _glue({&"afterburner": Element.Kind.NONE}, _boss())
	var lightning := _glue({&"afterburner": Element.Kind.NONE}, _boss(), Element.Kind.LIGHTNING)

	fire.register_hit(BOSS, DamageRoll.create(100.0, false), false)
	lightning.register_hit(BOSS, DamageRoll.create(100.0, false), false)

	var burn := fire.get_conditions().get_target(BOSS).burn
	var shock := lightning.get_conditions().get_target(BOSS).shock
	assert_almost_eq(burn.remaining_ms, _rules.burn_duration_ms * factor, TOLERANCE)
	assert_almost_eq(shock.remaining_ms, _rules.shock_duration_ms * factor, TOLERANCE)


func test_afterburner_makes_the_boss_brittle_for_longer() -> void:
	var factor := (
		1.0 + (_bonus(&"afterburner") as AfterburnerBonusDef).duration_bonus_percent / 100.0
	)
	var boss := _boss()
	var glue := _glue({&"afterburner": Element.Kind.NONE}, boss, Element.Kind.FROST)
	var filling := boss.get_max_hp() / _rules.boss_buildup_factor * BossFrostGauge.MAX_FROST

	glue.register_hit(BOSS, DamageRoll.create(filling, false), false)

	var gauge := glue.get_conditions().get_target(BOSS).frost
	assert_true(gauge.is_brittle())
	assert_almost_eq(gauge.brittle_remaining_ms, _rules.brittle_duration_ms * factor, TOLERANCE)
	assert_almost_eq(gauge.get_shown_fraction(), 1.0, TOLERANCE)


func test_element_imprint_adds_its_share_and_the_foreign_condition() -> void:
	var share := (_bonus(&"element_imprint") as ElementImprintBonusDef).damage_share_percent / 100.0
	var glue := _glue({&"element_imprint": Element.Kind.LIGHTNING}, _boss())

	var dealt := _boosted(glue, BOSS)
	glue.register_hit(BOSS, DamageRoll.create(100.0, false), false)

	assert_almost_eq(dealt, 100.0 * (1.0 + share), TOLERANCE)
	var target := glue.get_conditions().get_target(BOSS)
	assert_true(target.burn.is_burning(), "Feuer des Zaubers")
	assert_true(target.shock.is_shocked(), "Blitz der Prägung")


func test_blood_spring_heals_on_crits_at_most_five_times_a_second() -> void:
	var spring := _bonus(&"blood_spring") as BloodSpringBonusDef
	var boss := _boss()
	boss.healing_multiplier = 0.5
	var glue := _glue({&"blood_spring": Element.Kind.NONE}, boss)
	var vitals := PlayerVitals.create(1000.0)
	vitals.take_damage(500.0)

	glue.register_hit(BOSS, DamageRoll.create(10.0, false), false, vitals)
	assert_eq(vitals.hp, 500.0, "ohne Krit nichts")
	for crit_index in spring.max_triggers_per_second + 2:
		glue.register_hit(BOSS, DamageRoll.create(10.0, true), false, vitals)

	var per_crit := 1000.0 * spring.heal_percent / 100.0 * 0.5
	assert_almost_eq(vitals.hp, 500.0 + per_crit * spring.max_triggers_per_second, TOLERANCE)


func test_shield_spark_returns_barrier_on_a_crit() -> void:
	var spark := _bonus(&"shield_spark") as ShieldSparkBonusDef
	var glue := _glue({&"shield_spark": Element.Kind.NONE}, _boss())
	var vitals := PlayerVitals.create(1000.0)
	vitals.set_maximums(1000.0, 400.0)
	vitals.take_damage(300.0)

	glue.register_hit(BOSS, DamageRoll.create(10.0, true), false, vitals)

	assert_almost_eq(vitals.barrier, 100.0 + 400.0 * spark.barrier_percent / 100.0, TOLERANCE)


func test_gold_vein_does_nothing_in_the_boss_fight() -> void:
	var glue := _glue({&"gold_vein": Element.Kind.NONE}, _boss())
	var vitals := PlayerVitals.create(1000.0)

	glue.register_hit(BOSS, DamageRoll.create(10.0, true), false, vitals)

	assert_almost_eq(_boosted(glue, BOSS), 100.0, TOLERANCE)
	assert_eq(vitals.hp, 1000.0)
