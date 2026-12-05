extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.8, Etappe 6): der Seelenrufer an den Glutgeistern, im
# Dungeon (`EmberSpiritsStartSpell`) und im Boss-Kampf (`EmberSpiritsArenaSpell`): schnellerer
# Angriff, mehr Reichweite, schnellere Neubildung, Wiederkehr (erlöschende Geister explodieren mit
# 200 % im Umkreis 100 und kehren sofort zurück) und Erbe (Durchbohren, Glutbersten, Schnelle
# Geschosse, Mehrfachprojektile wirken auf die Geister; Abpraller passt nicht). Werte aus der
# echten Config.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_spirits_config.tres"
const FRAME_MS: float = 100.0
const ORIGIN: Vector2 = Vector2(1000, 1000)
const DAMAGE: float = 10.0
const TOLERANCE: float = 0.0001

var _config: EmberSpiritsConfig
var _content: GameContent
var _rng: RandomNumberGenerator


func before_all() -> void:
	_config = load(CONFIG_PATH) as EmberSpiritsConfig
	_content = SaveFixture.load_content()


func before_each() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = 5


func _stats(shape: CompanionShape) -> EffectiveAbilityStats:
	var stats := EffectiveAbilityStats.create(
		DAMAGE,
		_config.base_cooldown_ms,
		_config.base_range_px,
		0.0,
		0.0,
		2.0,
		0.0,
		[AbilityProjectilePlan.create(0.0, 1.0)] as Array[AbilityProjectilePlan],
		0,
		0.0,
		1.0
	)
	stats.element = Element.Kind.FIRE
	stats.companion_shape = shape
	return stats


func _enemy(id: String, offset: Vector2) -> TargetCandidate:
	return TargetCandidate.create(id, ORIGIN + offset, 10.0)


func _lead(
	spell: EmberSpiritsStartSpell,
	frames: int,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for _frame in frames:
		hits.append_array(spell.lead(FRAME_MS, ORIGIN, enemies, stats, _rng))
	return hits


func _rune_effect(rune_id: StringName, level: int = 1) -> AbilityUpgradeEffect:
	return _content.runes.get_support_rune(rune_id).get_effect(level)


func _inherited(effects: Array[AbilityUpgradeEffect]) -> CompanionShape:
	var all: Array[AbilityUpgradeEffect] = [CompanionInheritEffect.create()]
	all.append_array(effects)
	return AbilityEffectTally.from_effects(all).companion_shape


func _erbe_rules() -> StaffRuneRules:
	var rule := (
		_content
		. meta_progression
		. vocations
		. find_vocation(&"seelenrufer")
		. find_node_def(&"erbe")
		. get_rules()[0]
	)
	return StaffRuneRules.create([rule] as Array[PassiveRuleDef])


func test_the_shape_of_the_soul_caller() -> void:
	var shape := CompanionShape.new()
	shape.attack_speed_percent = 10.0
	shape.range_percent = 20.0
	shape.reform_faster_ms = 1000.0

	assert_almost_eq(shape.get_attack_interval_ms(1100.0), 1000.0, TOLERANCE)
	assert_almost_eq(shape.get_range_px(100.0), 120.0, TOLERANCE)
	assert_almost_eq(shape.get_reform_ms(3000.0), 2000.0, TOLERANCE)
	assert_eq(shape.get_reform_ms(500.0), 0.0, "nie unter 0")
	shape.return_percent = 200.0
	assert_eq(shape.get_reform_ms(3000.0), 0.0, "Wiederkehr: sofort")


func test_the_boost_effects_add_up_in_the_tally() -> void:
	var faster := CompanionBoostEffect.new()
	faster.attack_speed_percent = 10.0
	var wider := CompanionBoostEffect.new()
	wider.range_percent = 20.0
	var back := CompanionReturnEffect.new()

	var shape := (
		AbilityEffectTally
		. from_effects([faster, faster, wider, back] as Array[AbilityUpgradeEffect])
		. companion_shape
	)

	assert_eq([shape.attack_speed_percent, shape.range_percent], [20.0, 20.0])
	assert_eq([shape.return_percent, shape.return_radius_px], [200.0, 100.0])


func test_faster_attacks_strike_more_often() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	var faster := CompanionShape.new()
	faster.attack_speed_percent = 50.0

	var plain := _lead(
		EmberSpiritsStartSpell.create(_config, 0), 33, enemies, _stats(CompanionShape.new())
	)
	var quick := _lead(EmberSpiritsStartSpell.create(_config, 0), 33, enemies, _stats(faster))

	assert_eq(plain.size(), 6, "Takte bei 0, 1,2 und 2,4 s")
	assert_eq(quick.size(), 10, "Takte alle 0,8 s")


func test_more_range_reaches_an_enemy_further_away() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(_config.base_range_px * 1.1, 0))]
	var wider := CompanionShape.new()
	wider.range_percent = 20.0

	assert_eq(
		(
			_lead(
				EmberSpiritsStartSpell.create(_config, 0), 1, enemies, _stats(CompanionShape.new())
			)
			. size()
		),
		0
	)
	assert_eq(_lead(EmberSpiritsStartSpell.create(_config, 0), 1, enemies, _stats(wider)).size(), 2)


func test_return_makes_a_burning_out_spirit_explode_and_come_back_at_once() -> void:
	var back := CompanionShape.new()
	back.return_percent = 200.0
	back.return_radius_px = 100.0
	var enemies: Array[TargetCandidate] = [
		_enemy("near", Vector2(100, 0)),
		_enemy("beside", Vector2(180, 0)),
		_enemy("far", Vector2(250, 0))
	]
	var spell := EmberSpiritsStartSpell.create(_config, 0)

	var hits := _lead(
		spell, roundi((_config.lifetime_ms + 2000.0) / FRAME_MS), enemies, _stats(back)
	)

	var bursts: Array[String] = []
	for hit in hits:
		if is_equal_approx(hit.amount, DAMAGE * 2.0):
			bursts.append(hit.target_id)
	assert_true(bursts.has("near") and bursts.has("beside"), "im Umkreis 100 um den nächsten")
	assert_false(bursts.has("far"))
	assert_eq(
		spell.get_pack().get_alive_indices().size(), _config.spirit_count, "sofort wieder alle da"
	)


func test_the_area_factor_widens_the_explosions() -> void:
	var back := CompanionShape.new()
	back.return_percent = 200.0
	back.return_radius_px = 100.0
	var stats := _stats(back)
	stats.area_factor = 2.0
	var enemies: Array[TargetCandidate] = [
		_enemy("near", Vector2(100, 0)), _enemy("far", Vector2(250, 0))
	]

	var hits := _lead(
		EmberSpiritsStartSpell.create(_config, 0),
		roundi((_config.lifetime_ms + 2000.0) / FRAME_MS),
		enemies,
		stats
	)

	var reached := hits.any(
		func(hit: AbilityHit) -> bool:
			return hit.target_id == "far" and is_equal_approx(hit.amount, DAMAGE * 2.0)
	)
	assert_true(reached, "Umkreis 200 statt 100")


func test_heritage_takes_over_the_projectile_runes() -> void:
	var shape := _inherited(
		(
			[
				_rune_effect(&"pierce"),
				_rune_effect(&"burst"),
				_rune_effect(&"swift_projectiles"),
				_rune_effect(&"multi_projectile", 3),
			]
			as Array[AbilityUpgradeEffect]
		)
	)
	var tally := AbilityEffectTally.from_effects(
		(
			[
				_rune_effect(&"pierce"),
				_rune_effect(&"burst"),
				_rune_effect(&"swift_projectiles"),
				_rune_effect(&"multi_projectile", 3)
			]
			as Array[AbilityUpgradeEffect]
		)
	)

	assert_eq(shape.strike_pierce, tally.pierce_hit_limit)
	assert_gt(shape.strike_pierce, 0)
	assert_eq(shape.strike_burst_radius_px, tally.explosion_radius_px)
	assert_eq(shape.strike_burst_multiplier, tally.explosion_damage_multiplier)
	assert_eq(shape.dive_speed_percent, tally.projectile_speed_bonus_percent)
	assert_eq(
		shape.projectile_spirits,
		(
			(AbilityStats.build_projectile_plans(tally).size() - 1)
			/ CompanionShape.PROJECTILES_PER_SPIRIT
		)
	)
	assert_eq(tally.companion_shape.strike_pierce, 0, "ohne Erbe übernehmen die Geister nichts")


func test_inherited_pierce_and_burst_hit_more_enemies() -> void:
	var shape := CompanionShape.new()
	shape.strike_pierce = 1
	var enemies: Array[TargetCandidate] = [
		_enemy("a", Vector2(100, 0)), _enemy("b", Vector2(130, 0)), _enemy("c", Vector2(400, 0))
	]
	var spell := EmberSpiritsStartSpell.create(_config, 0)

	var pierced := spell.lead(
		FRAME_MS, ORIGIN, [enemies[0]] as Array[TargetCandidate], _stats(shape), _rng
	)
	assert_eq(pierced.size(), 2, "ein Gegner: kein zweiter zum Durchbohren")
	spell = EmberSpiritsStartSpell.create(_config, 0)
	var hits := spell.lead(FRAME_MS, ORIGIN, enemies.slice(0, 2), _stats(shape), _rng)
	assert_eq(hits.size(), 4, "zwei Geister, je Stoß ein weiterer Gegner")

	var burst := CompanionShape.new()
	burst.strike_burst_radius_px = 50.0
	burst.strike_burst_multiplier = 0.5
	spell = EmberSpiritsStartSpell.create(_config, 0)
	var exploded := spell.lead(
		FRAME_MS, ORIGIN, [enemies[0], enemies[1]] as Array[TargetCandidate], _stats(burst), _rng
	)
	var splash := exploded.filter(
		func(hit: AbilityHit) -> bool: return is_equal_approx(hit.amount, DAMAGE * 0.5)
	)
	assert_eq(splash.size(), 2, "jeder Stoß explodiert und trifft den anderen")


func test_heritage_lets_the_listed_runes_fit_the_spirits() -> void:
	var supports: Dictionary[int, SocketedRune] = {
		0: SocketedRune.create(&"pierce", 1), 1: SocketedRune.create(&"ricochet", 1)
	}
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	var build := func(rules: StaffRuneRules) -> StaffLoadout:
		return (
			StaffLoadout.build(
				staff,
				ItemQuality.Tier.MASTERWORK,
				StaffRuneSet.create(&"ember_spirits", supports),
				_content,
				"",
				null,
				rules
			)
			as StaffLoadout
		)

	var plain: StaffLoadout = build.call(null)
	var heir: StaffLoadout = build.call(_erbe_rules())

	assert_eq(plain.get_active_runes().size(), 0, "ohne Erbe passt Durchbohren nicht")
	assert_eq(heir.get_active_runes().size(), 1, "mit Erbe Durchbohren, Abpraller weiter nicht")
	assert_eq(heir.get_active_runes()[0].rune.id, &"pierce")
	assert_gt(AbilityEffectTally.from_effects(heir.effects).companion_shape.strike_pierce, 0)


# Boss-Kampf


func _arena(shape_effects: Array[AbilityUpgradeEffect]) -> EmberSpiritsArenaSpell:
	var boost := BossFireballBoost.from_effects(shape_effects, null, 0.0, Element.Kind.FIRE)
	return EmberSpiritsArenaSpell.create(_config, boost)


func _target(id: int, center: Vector2, kind: CombatTarget.Kind) -> CombatTarget:
	return CombatTarget.create(id, CircleHitbox.create(center, 40.0), kind)


func test_in_the_arena_inherited_pierce_hits_the_next_target_as_an_effect_hit() -> void:
	var spell := _arena(
		[CompanionInheritEffect.create(), _rune_effect(&"pierce")] as Array[AbilityUpgradeEffect]
	)
	var targets: Array[CombatTarget] = [
		_target(1, ORIGIN + Vector2(200, 0), CombatTarget.Kind.BOSS),
		_target(2, ORIGIN + Vector2(260, 0), CombatTarget.Kind.ADD),
	]

	var impacts := spell.lead(
		FRAME_MS,
		ORIGIN,
		Vector2.ZERO,
		false,
		targets,
		SpellCombatStats.create(100.0, 0.0, 2.0, 0.0),
		_rng
	)

	var first := impacts.filter(func(impact: SpellImpact) -> bool: return not impact.is_repeat)
	assert_eq(first.size(), 1, "nur der erste Stoß zählt für Boss-Mechaniken")
	assert_gt(impacts.size(), 2, "Durchbohren trifft weitere")


func test_in_the_arena_return_explodes_and_brings_the_spirit_back() -> void:
	var back := CompanionReturnEffect.new()
	var spell := _arena([back] as Array[AbilityUpgradeEffect])
	var targets: Array[CombatTarget] = [
		_target(1, ORIGIN + Vector2(200, 0), CombatTarget.Kind.BOSS)
	]
	var stats := SpellCombatStats.create(100.0, 0.0, 2.0, 0.0)

	var impacts: Array[SpellImpact] = []
	for _frame in roundi((_config.lifetime_ms + 2000.0) / FRAME_MS):
		impacts.append_array(
			spell.lead(FRAME_MS, ORIGIN, Vector2.ZERO, false, targets, stats, _rng)
		)

	var strike := 100.0 * _config.base_damage_factor
	var bursts := impacts.filter(
		func(impact: SpellImpact) -> bool:
			return is_equal_approx(impact.damage_roll.damage, strike * 2.0)
	)
	assert_gt(bursts.size(), 0, "200 % eines Stoßes")
	for impact: SpellImpact in bursts:
		assert_true(impact.is_repeat, "Effekt-Treffer")
	assert_eq(spell.get_pack().get_alive_indices().size(), _config.spirit_count)
