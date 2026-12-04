extends GutTest

# Neu (PRD Berufungen und Passivbaum 4.2–4.4, Etappe 3): Die Regeln der Berufungen im Dungeon über
# `DungeonHitApplier.attach_player` (das Leben und die Regeln der Figur). Je Kernregel:
# Scheiterhaufen (20 Feuer-Treffer addieren ihren Brand), Feuertod (brennende Tote explodieren mit
# 10 % ihres Lebens im Umkreis 110 und setzen in Brand), Sturmfront (Schock springt auf die 2
# nächsten im Umkreis 180, nicht weiter), Donnerschlag (jeder zehnte Treffer: 150 % als Blitzschaden
# im Umkreis 70, höchstens 2 je Sekunde, Schläge zählen nicht), Schmerzrausch (mehr Schaden mit
# fehlendem Leben), Überfluss (siehe `test_player_vitals_vocation_rules.gd`). Dazu die Knoten der
# Äste. Werte aus der echten Config der Zustände.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const TOLERANCE: float = 0.0001
const ENEMY_HP: float = 10000.0

var _content: DungeonContent
var _horde: EnemyHorde
var _budget: LifestealBudget
var _applier: DungeonHitApplier
var _run: DungeonRun
var _unlocked: UnlockedAbilities
var _rng: RandomNumberGenerator


func before_all() -> void:
	_content = load(CONTENT_PATH) as DungeonContent


func before_each() -> void:
	_horde = EnemyHorde.new()
	_budget = LifestealBudget.new()
	_budget.refill(0.0, 1000000.0, _content.lifesteal_rules)
	_applier = DungeonHitApplier.create(_horde, HitNumberDisplay.new(), _budget, _content)
	_run = DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	_unlocked = UnlockedAbilities.create(_content.abilities, UpgradeLimits.new())
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


## Die Figur mit diesen Regeln und so viel Leben (von 100).
func _attach(rules: Array[PassiveRuleDef], hp: float = 100.0) -> PlayerVitals:
	var vitals := PlayerVitals.create(100.0, null, CharacterRules.create(rules))
	vitals.hp = hp
	_applier.attach_player(vitals)
	return vitals


func _spawn(position: Vector2) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	enemy_def.resistances = ElementResistances.create(0.0, 0.0, 0.0)
	var enemy := _horde.spawn(enemy_def, position, _rng)
	enemy.has_entered_world = true
	return enemy


func _hit(enemy: DungeonEnemy, kind: Element.Kind, amount: float = 100.0) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), amount)
	hit.element = kind
	hit.source_ability_id = &"firewave"
	return hit


## Wendet die Treffer an; gibt die Heilung durch Lebensraub zurück (Lebensraub 10 %).
func _apply(hits: Array[AbilityHit]) -> float:
	return _applier.apply(
		hits,
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.1, 1.0),
		_unlocked,
		_run
	)


func _apply_one(hit: AbilityHit) -> float:
	return _apply([hit] as Array[AbilityHit])


func _damage_taken(enemy: DungeonEnemy) -> float:
	return ENEMY_HP - enemy.hp


func _base_tick(hit_damage: float) -> float:
	var config := _content.status_effects
	return hit_damage * config.burn_base_damage_per_s_percent / 100.0 * config.burn_tick_ms / 1000.0


func test_pyre_adds_up_twenty_fire_hits() -> void:
	_attach([BurnStackRule.new()] as Array[PassiveRuleDef])
	var enemy := _spawn(Vector2(500.0, 500.0))

	for _index in 20:
		_apply_one(_hit(enemy, Element.Kind.FIRE))

	assert_almost_eq(enemy.conditions.burn.damage_per_tick, 20.0 * _base_tick(100.0), TOLERANCE)
	assert_eq(enemy.conditions.burn.source_ability_id, &"firewave")


func test_without_pyre_the_stronger_burn_stays() -> void:
	_attach([] as Array[PassiveRuleDef])
	var enemy := _spawn(Vector2(500.0, 500.0))

	for _index in 20:
		_apply_one(_hit(enemy, Element.Kind.FIRE))

	assert_almost_eq(enemy.conditions.burn.damage_per_tick, _base_tick(100.0), TOLERANCE)


func test_a_pyre_is_gone_once_the_burn_goes_out() -> void:
	_attach([BurnStackRule.new()] as Array[PassiveRuleDef])
	var enemy := _spawn(Vector2(500.0, 500.0))
	for _index in 5:
		_apply_one(_hit(enemy, Element.Kind.FIRE))

	enemy.conditions.burn.advance(_content.status_effects.burn_duration_ms + 1.0)
	_apply_one(_hit(enemy, Element.Kind.FIRE))

	assert_almost_eq(enemy.conditions.burn.damage_per_tick, _base_tick(100.0), TOLERANCE)


func test_dry_wood_and_ember_nest_lengthen_and_strengthen_the_burn() -> void:
	var wood := ConditionBoostRule.new()
	wood.burn_duration_bonus_ms = 1000.0
	var nest := ConditionBoostRule.new()
	nest.burn_damage_bonus_percent = 15.0
	_attach([wood, nest] as Array[PassiveRuleDef])
	var enemy := _spawn(Vector2(500.0, 500.0))

	_apply_one(_hit(enemy, Element.Kind.FIRE))

	var burn := enemy.conditions.burn
	assert_eq(burn.remaining_ms, _content.status_effects.burn_duration_ms + 1000.0)
	assert_almost_eq(burn.damage_per_tick, _base_tick(100.0) * 1.15, TOLERANCE)


func test_fire_death_makes_a_burning_enemy_explode() -> void:
	_attach([BurningDeathExplosionRule.new()] as Array[PassiveRuleDef])
	var dead := _spawn(Vector2(500.0, 500.0))
	var near := _spawn(Vector2(580.0, 500.0))
	var far := _spawn(Vector2(900.0, 500.0))
	_apply_one(_hit(dead, Element.Kind.FIRE))
	dead.hp = 50.0

	_apply_one(_hit(dead, Element.Kind.NONE))

	assert_true(dead.is_dying())
	assert_almost_eq(_damage_taken(near), ENEMY_HP * 0.1, TOLERANCE, "10 % des Lebens des Toten")
	assert_true(near.conditions.burn.is_burning(), "die Explosion setzt in Brand")
	assert_eq(near.conditions.burn.catch_count, 1, "Flammenzunge vom Toten")
	assert_eq(near.conditions.burn.caught_from, Vector2(500.0, 500.0))
	assert_eq(_damage_taken(far), 0.0)


func test_a_dead_enemy_without_burn_does_not_explode() -> void:
	_attach([BurningDeathExplosionRule.new()] as Array[PassiveRuleDef])
	var dead := _spawn(Vector2(500.0, 500.0))
	var near := _spawn(Vector2(580.0, 500.0))
	dead.hp = 50.0

	_apply_one(_hit(dead, Element.Kind.NONE))

	assert_true(dead.is_dying())
	assert_eq(_damage_taken(near), 0.0)


func test_storm_front_shocks_the_two_nearest_and_does_not_jump_further() -> void:
	_attach([ShockSpreadRule.new()] as Array[PassiveRuleDef])
	var target := _spawn(Vector2(1000.0, 1000.0))
	var first := _spawn(Vector2(1050.0, 1000.0))
	var second := _spawn(Vector2(1000.0, 1100.0))
	var third := _spawn(Vector2(1150.0, 1000.0))
	var far := _spawn(Vector2(1400.0, 1000.0))

	_apply_one(_hit(target, Element.Kind.LIGHTNING))

	assert_true(target.conditions.shock.is_shocked())
	assert_true(first.conditions.shock.is_shocked())
	assert_true(second.conditions.shock.is_shocked())
	assert_false(third.conditions.shock.is_shocked(), "nur die 2 nächsten, kein Weiterspringen")
	assert_false(far.conditions.shock.is_shocked())


func test_without_storm_front_only_the_target_is_shocked() -> void:
	_attach([] as Array[PassiveRuleDef])
	var target := _spawn(Vector2(1000.0, 1000.0))
	var near := _spawn(Vector2(1050.0, 1000.0))

	_apply_one(_hit(target, Element.Kind.LIGHTNING))

	assert_false(near.conditions.shock.is_shocked())


func test_long_current_and_overcharge_strengthen_the_shock() -> void:
	var current := ConditionBoostRule.new()
	current.shock_duration_bonus_ms = 2000.0
	var overcharge := ConditionBoostRule.new()
	overcharge.shock_crit_damage_bonus_percent = 10.0
	_attach([current, overcharge] as Array[PassiveRuleDef])
	var enemy := _spawn(Vector2(500.0, 500.0))

	_apply_one(_hit(enemy, Element.Kind.LIGHTNING))

	var config := _content.status_effects
	assert_eq(enemy.conditions.shock.remaining_ms, config.shock_duration_ms + 2000.0)
	assert_almost_eq(
		enemy.conditions.shock.crit_damage_bonus_percent,
		config.shock_crit_damage_bonus_percent + 10.0,
		TOLERANCE
	)


func test_thunder_strike_on_every_tenth_hit() -> void:
	_attach([ThunderStrikeRule.new()] as Array[PassiveRuleDef])
	var target := _spawn(Vector2(1000.0, 1000.0))
	var near := _spawn(Vector2(1050.0, 1000.0))
	var far := _spawn(Vector2(1300.0, 1000.0))

	for _index in 9:
		_apply_one(_hit(target, Element.Kind.NONE))
	assert_eq(_damage_taken(near), 0.0, "neun Treffer: kein Schlag")
	_apply_one(_hit(target, Element.Kind.NONE))

	assert_almost_eq(_damage_taken(near), 150.0, TOLERANCE, "150 % des Treffers")
	assert_almost_eq(_damage_taken(target), 1000.0 + 150.0, TOLERANCE)
	assert_true(near.conditions.shock.is_shocked(), "Blitzschaden schockt")
	assert_eq(target.conditions.shock.crits_taken, 1, "Blitzeinschlag der Ansicht")
	assert_eq(_damage_taken(far), 0.0)


func test_strikes_do_not_count_as_hits() -> void:
	_attach([ThunderStrikeRule.new()] as Array[PassiveRuleDef])
	var target := _spawn(Vector2(1000.0, 1000.0))
	var near := _spawn(Vector2(1050.0, 1000.0))

	for _index in 19:
		_apply_one(_hit(target, Element.Kind.NONE))

	assert_almost_eq(_damage_taken(near), 150.0, TOLERANCE, "nur ein Schlag nach 19 Treffern")


func test_thunder_strikes_at_most_twice_a_second() -> void:
	_attach([ThunderStrikeRule.new()] as Array[PassiveRuleDef])
	var target := _spawn(Vector2(1000.0, 1000.0))
	var near := _spawn(Vector2(1050.0, 1000.0))
	var hits: Array[AbilityHit] = []
	for _index in 60:
		hits.append(_hit(target, Element.Kind.NONE, 10.0))

	_apply(hits)

	assert_almost_eq(_damage_taken(near), 2.0 * 15.0, TOLERANCE, "zwei Schläge")


func test_pain_frenzy_and_wound_fever_raise_the_damage_with_low_life() -> void:
	var fever := LowLifeRule.new()
	fever.damage_percent = 10.0
	_attach([MissingLifeDamageRule.new(), fever] as Array[PassiveRuleDef], 40.0)
	var enemy := _spawn(Vector2(500.0, 500.0))

	_apply_one(_hit(enemy, Element.Kind.NONE))

	assert_almost_eq(_damage_taken(enemy), 140.0, TOLERANCE, "+30 % (60 % fehlen) +10 %")


func test_burn_accelerant_hits_burning_enemies_harder_but_not_the_ticks() -> void:
	_attach([BurningTargetDamageRule.new()] as Array[PassiveRuleDef])
	var enemy := _spawn(Vector2(500.0, 500.0))
	_apply_one(_hit(enemy, Element.Kind.FIRE))
	assert_almost_eq(_damage_taken(enemy), 100.0, TOLERANCE, "der erste Treffer: noch kein Brand")

	_apply_one(_hit(enemy, Element.Kind.NONE))
	var tick := _hit(enemy, Element.Kind.FIRE)
	tick.is_burn = true
	tick.has_element_factor = true
	_apply_one(tick)

	assert_almost_eq(_damage_taken(enemy), 100.0 + 110.0 + 100.0, TOLERANCE)


func test_bared_teeth_strengthen_the_lifesteal_below_half_life() -> void:
	var teeth := LowLifeRule.new()
	teeth.lifesteal_bonus_percent = 20.0
	_attach([teeth] as Array[PassiveRuleDef], 60.0)
	var enemy := _spawn(Vector2(500.0, 500.0))
	var heal_high := _apply_one(_hit(enemy, Element.Kind.NONE))
	_attach([teeth] as Array[PassiveRuleDef], 40.0)

	var heal_low := _apply_one(_hit(enemy, Element.Kind.NONE))

	assert_almost_eq(heal_high, 10.0, TOLERANCE)
	assert_almost_eq(heal_low, 12.0, TOLERANCE)
