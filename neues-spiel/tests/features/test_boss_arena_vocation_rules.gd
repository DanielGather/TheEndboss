extends ArenaCombatTestCase

# Neu (PRD Berufungen und Passivbaum 4.2–4.4, Etappe 3): Die Kernregeln der Berufungen im Boss-Kampf
# über `BossArenaConditions.attach_player` (Leben und Regeln der Figur). Scheiterhaufen: 20 Feuer-
# Treffer addieren ihren Brand. Feuertod: Ein brennendes Ziel (nicht der Boss), das verschwindet,
# explodiert mit seinem restlichen Brand im Umkreis 110 und setzt dort in Brand. Sturmfront: Schock
# springt auf die 2 nächsten Ziele im Umkreis 180. Donnerschlag: jeder zehnte Treffer schlägt mit
# 150 % im Umkreis 70 ein. Schmerzrausch: mehr Schaden mit fehlendem Leben. Explosionen und Schläge
# kommen mit den Brand-Takten zurück. Werte aus der echten Config der Zustände.

const CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const BOSS: int = BossCharacter.BOSS_TARGET_ID
const TOLERANCE: float = 0.0001

var _status: StatusEffectConfig


func before_all() -> void:
	super.before_all()
	_status = load(CONFIG_PATH) as StatusEffectConfig


func _boss_with_adds(offsets: Array[Vector2]) -> FakeMultiTargetBoss:
	var boss := autofree(FakeMultiTargetBoss.new()) as FakeMultiTargetBoss
	boss.targets = [CombatTarget.create(BOSS, boss.get_hitbox(), CombatTarget.Kind.BOSS)]
	for index in offsets.size():
		var hitbox := CircleHitbox.create(boss.get_hitbox().center + offsets[index], 20.0)
		boss.targets.append(CombatTarget.create(10 + index, hitbox, CombatTarget.Kind.ADD))
	return boss


func _glue(
	element: Element.Kind, boss: BossCharacter, rules: Array[PassiveRuleDef], hp: float = 100.0
) -> BossArenaConditions:
	var boost := BossFireballBoost.new()
	boost.element = element
	var glue := BossArenaConditions.create(_status, boost, 0.0, boss, null)
	var vitals := PlayerVitals.create(100.0, null, CharacterRules.create(rules))
	vitals.hp = hp
	glue.attach_player(vitals)
	return glue


func _tick_of(hit_damage: float) -> float:
	return (
		hit_damage * _status.burn_base_damage_per_s_percent / 100.0 * _status.burn_tick_ms / 1000.0
	)


func _sum_on(ticks: Array[BossConditions.BurnTick], target_id: int) -> float:
	var total := 0.0
	for tick in ticks:
		total += tick.damage if tick.target_id == target_id else 0.0
	return total


func test_pyre_adds_up_twenty_fire_hits_on_the_boss() -> void:
	var boss := _boss_with_adds([] as Array[Vector2])
	var glue := _glue(Element.Kind.FIRE, boss, [BurnStackRule.new()] as Array[PassiveRuleDef])

	for _index in 20:
		glue.register_hit(BOSS, DamageRoll.create(100.0, false), false)

	var ticks := glue.advance(_status.burn_tick_ms, boss.targets)
	assert_almost_eq(_sum_on(ticks, BOSS), 20.0 * _tick_of(100.0), TOLERANCE)


func test_fire_death_a_burning_add_that_vanishes_explodes() -> void:
	var boss := _boss_with_adds([Vector2(100.0, 0.0), Vector2(400.0, 0.0)] as Array[Vector2])
	var glue := _glue(
		Element.Kind.FIRE, boss, [BurningDeathExplosionRule.new()] as Array[PassiveRuleDef]
	)
	glue.advance(16.0, boss.targets)
	glue.register_hit(10, DamageRoll.create(100.0, false), false)
	var remaining := glue.get_conditions().get_target(10).burn.get_remaining_damage()

	boss.targets = [boss.targets[0], boss.targets[2]]
	var ticks := glue.advance(1.0, boss.targets)

	assert_gt(remaining, 0.0)
	assert_almost_eq(_sum_on(ticks, BOSS), remaining, TOLERANCE, "der Rest des Brands")
	assert_true(glue.get_conditions().get_target(BOSS).burn.is_burning(), "setzt in Brand")
	assert_eq(_sum_on(ticks, 11), 0.0, "zu weit weg")


func test_without_fire_death_a_vanished_add_does_nothing() -> void:
	var boss := _boss_with_adds([Vector2(100.0, 0.0)] as Array[Vector2])
	var glue := _glue(Element.Kind.FIRE, boss, [] as Array[PassiveRuleDef])
	glue.advance(16.0, boss.targets)
	glue.register_hit(10, DamageRoll.create(100.0, false), false)

	boss.targets = [boss.targets[0]]

	assert_eq(glue.advance(1.0, boss.targets).size(), 0)


func test_storm_front_shocks_the_two_nearest_targets() -> void:
	var offsets: Array[Vector2] = [Vector2(100.0, 0.0), Vector2(0.0, 150.0), Vector2(170.0, 0.0)]
	var boss := _boss_with_adds(offsets)
	var glue := _glue(
		Element.Kind.LIGHTNING, boss, [ShockSpreadRule.new()] as Array[PassiveRuleDef]
	)
	glue.advance(16.0, boss.targets)

	glue.register_hit(BOSS, DamageRoll.create(10.0, false), false)

	var conditions := glue.get_conditions()
	assert_true(conditions.get_target(10).shock.is_shocked())
	assert_true(conditions.get_target(11).shock.is_shocked())
	assert_null(conditions.get_target(12), "nur die 2 nächsten")


func test_thunder_strike_on_every_tenth_hit() -> void:
	var boss := _boss_with_adds([Vector2(60.0, 0.0)] as Array[Vector2])
	var glue := _glue(Element.Kind.FIRE, boss, [ThunderStrikeRule.new()] as Array[PassiveRuleDef])
	glue.advance(16.0, boss.targets)

	for _index in 9:
		glue.register_hit(BOSS, DamageRoll.create(100.0, false), false)
	var before := glue.advance(1.0, boss.targets)
	glue.register_hit(BOSS, DamageRoll.create(100.0, false), false)
	var after := glue.advance(1.0, boss.targets)

	assert_eq(_sum_on(before, 10), 0.0, "neun Treffer: kein Schlag")
	assert_almost_eq(_sum_on(after, 10), 150.0, TOLERANCE, "150 % des Treffers")
	assert_true(glue.get_conditions().get_target(BOSS).shock.is_shocked(), "Blitzschaden schockt")


func test_thunder_strikes_at_most_twice_a_second() -> void:
	var boss := _boss_with_adds([Vector2(60.0, 0.0)] as Array[Vector2])
	var glue := _glue(Element.Kind.FIRE, boss, [ThunderStrikeRule.new()] as Array[PassiveRuleDef])
	glue.advance(16.0, boss.targets)

	for _index in 60:
		glue.register_hit(BOSS, DamageRoll.create(10.0, false), false)
	var first_second := glue.advance(500.0, boss.targets)
	for _index in 60:
		glue.register_hit(BOSS, DamageRoll.create(10.0, false), false)
	var same_second := glue.advance(600.0, boss.targets)
	for _index in 10:
		glue.register_hit(BOSS, DamageRoll.create(10.0, false), false)
	var next_second := glue.advance(1.0, boss.targets)

	assert_almost_eq(_sum_on(first_second, 10), 2.0 * 15.0, TOLERANCE, "zwei Schläge")
	assert_eq(_sum_on(same_second, 10), 0.0, "noch in derselben Sekunde")
	assert_almost_eq(_sum_on(next_second, 10), 15.0, TOLERANCE, "nach 1000 ms wieder")


func test_a_deflecting_target_takes_no_strike() -> void:
	var boss := _boss_with_adds([Vector2(60.0, 0.0)] as Array[Vector2])
	boss.deflection_text = "Immun"
	var glue := _glue(Element.Kind.FIRE, boss, [ThunderStrikeRule.new()] as Array[PassiveRuleDef])
	glue.advance(16.0, boss.targets)

	for _index in 10:
		glue.register_hit(10, DamageRoll.create(100.0, false), false)

	assert_eq(glue.advance(1.0, boss.targets).size(), 0, "kein Schlag am abwehrenden Ziel")


func test_pain_frenzy_raises_the_damage_with_missing_life() -> void:
	var boss := _boss_with_adds([] as Array[Vector2])
	var glue := _glue(
		Element.Kind.FIRE, boss, [MissingLifeDamageRule.new()] as Array[PassiveRuleDef], 40.0
	)

	assert_almost_eq(glue.boost_hit(BOSS, DamageRoll.create(100.0, false)).damage, 130.0, TOLERANCE)
