extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 6, Etappe 8): die Flächen-Runen Sammellinse, Ausdehnung,
# Verweilen, Pulsieren und Strudel, je Stufe im Dungeon und im Boss-Kampf. Die Runen stecken in
# einem Stab mit dem Pulsschlag (`StaffLoadout`, derselbe Weg wie im Spiel); erwartete Werte aus der
# Runen-Config und der Pulsschlag-Config nachgerechnet.

const BOSS_ID: int = 0
const AREA_RUNE_IDS: Array[StringName] = [
	&"lens", &"expansion", &"lingering", &"pulsing", &"vortex"
]
## Schrittweite, mit der der liegende Boden läuft (ms).
const STEP_MS: float = 100.0

var _content: GameContent
var _config: PulseConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_config = _content.dungeon.abilities.pulse


func _rune(rune_id: StringName) -> SupportRuneDef:
	return _content.runes.get_support_rune(rune_id)


## Der Teil einer Stufe mit dieser Klasse (eine Stufe kann mehrere Effekte bündeln).
func _part(rune_id: StringName, level: int, effect_class: Script) -> AbilityUpgradeEffect:
	var effect := _rune(rune_id).get_effect(level)
	if is_instance_of(effect, effect_class):
		return effect
	var combined := effect as CombinedUpgradeEffect
	if combined == null:
		return null
	for part in combined.effects:
		if is_instance_of(part, effect_class):
			return part
	return null


## Der Aufbau des Knochenzepters (3 Plätze, ohne Eigenschaft) mit dieser Fertigkeit und den Runen
## ([Kennung, Stufe] je Platz).
func _loadout(runes: Array, skill_id: StringName = &"pulse") -> StaffLoadout:
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	staff.support_slot_count = 3
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(
			StringName(runes[slot_index][0]), runes[slot_index][1]
		)
	var outcome := StaffLoadout.build(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(skill_id, supports), _content
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


func _limits() -> UpgradeLimits:
	return _content.dungeon.dungeon_config.upgrade_limits


## Die Werte des Pulsschlags im Dungeon: Angriffsschaden 10 bei Basiswert 10, ohne Krit.
func _dungeon_stats(runes: Array) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect],
		_limits(),
		_loadout(runes).effects
	)


func _arena_spell(runes: Array) -> PulseArenaSpell:
	var boost := BossFireballBoost.from_effects(
		_loadout(runes).effects, _limits(), 0.0, Element.Kind.FIRE
	)
	return PulseArenaSpell.create(_config, boost)


func _arena_stats() -> SpellCombatStats:
	return SpellCombatStats.create(100.0, 0.0, 2.0, 0.0)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return rng


func _enemy(enemy_id: String, at: Vector2, radius: float = 0.0) -> Array[TargetCandidate]:
	return [TargetCandidate.create(enemy_id, at, radius)] as Array[TargetCandidate]


func _boss(center: Vector2, radius: float = 40.0) -> CombatTarget:
	return CombatTarget.create(BOSS_ID, CircleHitbox.create(center, radius), CombatTarget.Kind.BOSS)


## Der Schaden in der Mitte (ohne Krit): im Dungeon 10 mal der Faktor, in der Arena 100 mal.
func _dungeon_center() -> float:
	return 10.0 * _config.base_damage_factor


func _arena_center() -> float:
	return 100.0 * _config.base_damage_factor


func test_the_area_runes_only_work_with_an_area() -> void:
	for rune_id in AREA_RUNE_IDS:
		assert_eq(_rune(rune_id).required_tags, AbilityTag.Tag.AREA, rune_id)
		assert_eq(_loadout([[rune_id, 1]]).get_active_runes().size(), 1, rune_id)
		assert_eq(_loadout([[rune_id, 1]], &"fireball").get_active_runes().size(), 0, rune_id)
		var chain := _loadout([[rune_id, 1]], &"chain_lightning")
		assert_eq(chain.get_active_runes().size(), 0, rune_id)


func test_lens_gives_damage_and_costs_radius_in_the_dungeon_and_the_arena() -> void:
	for level: int in [1, 2, 3]:
		var bonus := (_part(&"lens", level, DamageBonusEffect) as DamageBonusEffect).percent
		var shrink := (_part(&"lens", level, AreaBonusEffect) as AreaBonusEffect).percent
		assert_gt(bonus, 0.0)
		assert_lt(shrink, 0.0)
		var radius := _config.base_radius_px * (1.0 + shrink / 100.0)
		var stats := _dungeon_stats([[&"lens", level]])
		var spell := PulseStartSpell.create(_config, 0)
		assert_almost_eq(spell.get_radius(stats), radius, 0.001, "Stufe %d" % level)
		var hits := spell.strike(stats, Vector2.ZERO, "e0", _enemy("e0", Vector2.ZERO), _rng())
		assert_almost_eq(hits[0].amount, _dungeon_center() * (1.0 + bonus / 100.0), 0.0001)

		var arena := _arena_spell([[&"lens", level]])
		assert_almost_eq(arena.get_radius(), radius, 0.001)
		var targets: Array[CombatTarget] = [_boss(Vector2(10.0, 0.0))]
		var impacts := arena.strike(Vector2.ZERO, Vector2.ZERO, targets, _arena_stats(), _rng())
		var expected := _arena_center() * (1.0 + bonus / 100.0)
		assert_almost_eq(impacts[0].damage_roll.damage, expected, 0.0001)


func test_expansion_grows_the_radius_and_costs_damage_in_the_dungeon_and_the_arena() -> void:
	for level: int in [1, 2, 3]:
		var grow := (_part(&"expansion", level, AreaBonusEffect) as AreaBonusEffect).percent
		var cost := _rune(&"expansion").get_damage_cost_percent(level)
		assert_gt(grow, 0.0)
		assert_gt(cost, 0.0)
		var radius := _config.base_radius_px * (1.0 + grow / 100.0)
		var stats := _dungeon_stats([[&"expansion", level]])
		var spell := PulseStartSpell.create(_config, 0)
		assert_almost_eq(spell.get_radius(stats), radius, 0.001, "Stufe %d" % level)
		# Ein Gegner außerhalb des alten Kreises, aber im neuen, wird getroffen.
		var outer := (_config.base_radius_px + radius) / 2.0
		var hits := spell.strike(
			stats, Vector2.ZERO, "e0", _enemy("e0", Vector2(outer, 0.0)), _rng()
		)
		assert_eq(hits.size(), 1, "Stufe %d" % level)
		var factor := PulseWave.get_damage_factor(outer, radius, _config.edge_damage_percent)
		var expected := _dungeon_center() * (1.0 - cost / 100.0) * factor
		assert_almost_eq(hits[0].amount, expected, 0.0001)

		var arena := _arena_spell([[&"expansion", level]])
		assert_almost_eq(arena.get_radius(), radius, 0.001)
		var targets: Array[CombatTarget] = [_boss(Vector2(outer + 40.0, 0.0))]
		var impacts := arena.strike(Vector2.ZERO, Vector2.ZERO, targets, _arena_stats(), _rng())
		assert_eq(impacts.size(), 1, "Stufe %d" % level)
		var arena_expected := _arena_center() * (1.0 - cost / 100.0) * factor
		assert_almost_eq(impacts[0].damage_roll.damage, arena_expected, 0.0001)


func test_pulsing_shortens_the_cooldown_and_costs_radius_in_the_dungeon_and_the_arena() -> void:
	var base_ms := Cooldown.calculate_cooldown_ms(_config.base_cooldown_ms / 1000.0, 0.0)
	for level: int in [1, 2, 3]:
		var faster := (
			(_part(&"pulsing", level, CooldownReductionEffect) as CooldownReductionEffect).percent
		)
		var shrink := (_part(&"pulsing", level, AreaBonusEffect) as AreaBonusEffect).percent
		assert_lt(shrink, 0.0)
		var cooldown := base_ms * (1.0 - faster / 100.0)
		var radius := _config.base_radius_px * (1.0 + shrink / 100.0)
		var stats := _dungeon_stats([[&"pulsing", level]])
		assert_almost_eq(stats.cooldown_ms, cooldown, 0.001, "Stufe %d" % level)
		assert_almost_eq(PulseStartSpell.create(_config, 0).get_radius(stats), radius, 0.001)

		var arena := _arena_spell([[&"pulsing", level]])
		assert_almost_eq(arena.get_cooldown_duration_ms(0.0), cooldown, 0.001)
		assert_almost_eq(arena.get_radius(), radius, 0.001)


func test_lingering_leaves_burning_ground_for_its_duration_in_the_dungeon() -> void:
	for level: int in [1, 2, 3]:
		var ground := (_rune(&"lingering").get_effect(level) as LingeringAreaEffect).ground
		assert_almost_eq(ground.duration_ms, 1000.0 * (level + 1), 0.001, "2 / 3 / 4 s")
		assert_almost_eq(ground.damage_percent * 1000.0 / ground.tick_ms, 20.0, 0.001, "20 %/s")
		var stats := _dungeon_stats([[&"lingering", level]])
		var spell := PulseStartSpell.create(_config, 0)
		var enemies := _enemy("e0", Vector2(30.0, 0.0), 10.0)
		var hits := spell.strike(stats, Vector2.ZERO, "e0", enemies, _rng())
		assert_eq(spell.get_ground().size(), 1, "Stufe %d" % level)
		assert_almost_eq(spell.get_ground()[0].radius_px, spell.get_radius(stats), 0.001)
		assert_lt(hits[0].amount, _dungeon_center(), "der Gegner steht nicht in der Mitte")

		var total := 0.0
		var elapsed := 0.0
		while elapsed < ground.duration_ms + 1000.0:
			for tick in spell.advance_ground(STEP_MS, enemies):
				assert_true(tick.is_burn)
				assert_eq(tick.element, Element.Kind.FIRE)
				assert_eq(tick.source_ability_id, AbilityHit.SOURCE_PULSE)
				total += tick.amount
			elapsed += STEP_MS

		# Der Boden brennt mit dem Schaden der Mitte, egal wo der Gegner stand.
		var expected := (
			_dungeon_center()
			* ground.damage_percent
			/ 100.0
			* roundf(ground.duration_ms / ground.tick_ms)
		)
		assert_almost_eq(total, expected, 0.001, "Stufe %d" % level)
		assert_true(spell.get_ground().is_empty(), "danach ist der Boden weg")


func test_lingering_ground_takes_the_element_of_a_conversion_rune() -> void:
	var stats := _dungeon_stats([[&"lingering", 1], [&"frost_conversion", 1]])
	var spell := PulseStartSpell.create(_config, 0)
	var enemies := _enemy("e0", Vector2.ZERO, 10.0)
	spell.strike(stats, Vector2.ZERO, "e0", enemies, _rng())

	var ticks: Array[AbilityHit] = []
	for step in 10:
		ticks.append_array(spell.advance_ground(STEP_MS, enemies))

	assert_false(ticks.is_empty())
	for tick in ticks:
		assert_eq(tick.element, Element.Kind.FROST)


func test_without_lingering_no_ground_stays() -> void:
	var spell := PulseStartSpell.create(_config, 0)
	var enemies := _enemy("e0", Vector2.ZERO, 10.0)
	spell.strike(_dungeon_stats([]), Vector2.ZERO, "e0", enemies, _rng())
	assert_true(spell.get_ground().is_empty())
	assert_true(spell.advance_ground(1000.0, enemies).is_empty())


func test_lingering_ground_burns_the_boss_in_the_arena_but_never_seals_or_crystals() -> void:
	for level: int in [1, 2, 3]:
		var ground := (_rune(&"lingering").get_effect(level) as LingeringAreaEffect).ground
		var arena := _arena_spell([[&"lingering", level]])
		var targets: Array[CombatTarget] = [
			_boss(Vector2(60.0, 0.0)),
			CombatTarget.create(
				5, CircleHitbox.create(Vector2(0.0, 40.0), 15.0), CombatTarget.Kind.SEAL
			),
			CombatTarget.create(
				6, CircleHitbox.create(Vector2(0.0, -50.0), 15.0), CombatTarget.Kind.CRYSTAL
			),
		]
		arena.strike(Vector2.ZERO, Vector2.ZERO, targets, _arena_stats(), _rng())
		assert_eq(arena.get_ground().size(), 1, "Stufe %d" % level)

		var total := 0.0
		var elapsed := 0.0
		while elapsed < ground.duration_ms + 1000.0:
			for tick in arena.advance_ground(STEP_MS, targets):
				assert_eq(tick.target_id, BOSS_ID, "nie Siegel oder Kristalle")
				total += tick.damage
			elapsed += STEP_MS

		var expected := (
			_arena_center()
			* ground.damage_percent
			/ 100.0
			* roundf(ground.duration_ms / ground.tick_ms)
		)
		assert_almost_eq(total, expected, 0.001, "Stufe %d" % level)
		assert_true(arena.get_ground().is_empty())


func test_lingering_lays_no_ground_inside_the_cage_of_the_boss() -> void:
	var arena := _arena_spell([[&"lingering", 3]])
	var cage := CombatTarget.create(
		9, CircleHitbox.create(Vector2.ZERO, 100.0), CombatTarget.Kind.CAGE
	)
	var targets: Array[CombatTarget] = [cage, _boss(Vector2(130.0, 0.0))]

	var impacts := arena.strike(Vector2.ZERO, Vector2.ZERO, targets, _arena_stats(), _rng())

	assert_eq(impacts.size(), 1, "der Puls trifft nur die Käfigwand")
	assert_true(arena.get_ground().is_empty(), "durch die Wand brennt nichts")
	assert_true(arena.advance_ground(1000.0, targets).is_empty())


func test_vortex_pulls_hit_enemies_to_the_middle_in_the_dungeon() -> void:
	for level: int in [1, 2, 3]:
		var pull := (_rune(&"vortex").get_effect(level) as PullEffect).pull_px
		var cost := _rune(&"vortex").get_cooldown_cost_percent(level)
		assert_almost_eq(pull, 15.0 * (level + 1), 0.001, "30 / 45 / 60 px")
		var stats := _dungeon_stats([[&"vortex", level]])
		var spell := PulseStartSpell.create(_config, 0)
		var enemies: Array[TargetCandidate] = [
			TargetCandidate.create("far", Vector2(120.0, 0.0)),
			TargetCandidate.create("near", Vector2(0.0, 10.0)),
		]

		var hits := spell.strike(stats, Vector2.ZERO, "far", enemies, _rng())

		assert_eq(hits.size(), 2)
		assert_almost_eq(hits[0].push.x, -pull, 0.001, "zur Mitte, um die ganze Strecke")
		assert_almost_eq(hits[0].push.y, 0.0, 0.001)
		assert_almost_eq(hits[1].push.y, -10.0, 0.001, "nie über die Mitte hinaus")
		var base_ms := Cooldown.calculate_cooldown_ms(_config.base_cooldown_ms / 1000.0, 0.0)
		assert_almost_eq(stats.cooldown_ms, base_ms * (1.0 + cost / 100.0), 0.001)


func test_vortex_counts_targets_closer_to_the_middle_in_the_arena() -> void:
	var gap := 100.0
	for level: int in [1, 2, 3]:
		var pull := (_rune(&"vortex").get_effect(level) as PullEffect).pull_px
		var cost := _rune(&"vortex").get_cooldown_cost_percent(level)
		var arena := _arena_spell([[&"vortex", level]])
		var targets: Array[CombatTarget] = [_boss(Vector2(gap + 40.0, 0.0))]

		var impacts := arena.strike(Vector2.ZERO, Vector2.ZERO, targets, _arena_stats(), _rng())

		var factor := PulseWave.get_damage_factor(
			gap - pull, _config.base_radius_px, _config.edge_damage_percent
		)
		assert_almost_eq(impacts[0].damage_roll.damage, _arena_center() * factor, 0.0001)
		var base_ms := Cooldown.calculate_cooldown_ms(_config.base_cooldown_ms / 1000.0, 0.0)
		var expected_cooldown := base_ms * (1.0 + cost / 100.0)
		assert_almost_eq(arena.get_cooldown_duration_ms(0.0), expected_cooldown, 0.001)


func test_area_prices_never_shrink_the_pulse_below_the_limit() -> void:
	var runes := [[&"lens", 3], [&"lens", 3], [&"pulsing", 3]]
	var radius := _config.base_radius_px * _limits().min_area_factor

	var stats := _dungeon_stats(runes)

	assert_lt(_limits().min_area_factor, 1.0)
	assert_almost_eq(PulseStartSpell.create(_config, 0).get_radius(stats), radius, 0.001)
	assert_almost_eq(_arena_spell(runes).get_radius(), radius, 0.001)


func test_the_strength_texts_name_the_numbers_of_each_level() -> void:
	var texts := UpgradeStrengthTexts.new()
	assert_eq(texts.validate(), [] as Array[String])
	assert_eq(
		_rune(&"lens").get_effect(1).describe_strength(texts),
		"+25 % erhöhter Schaden, −25 % AOE-Radius"
	)
	assert_eq(_rune(&"expansion").get_effect(2).describe_strength(texts), "+45 % AOE-Radius")
	assert_eq(
		_rune(&"lingering").get_effect(3).describe_strength(texts),
		"Boden brennt 4 s, 20 % des Treffers je s"
	)
	assert_eq(
		_rune(&"pulsing").get_effect(1).describe_strength(texts),
		"−25 % Abklingzeit, −20 % AOE-Radius"
	)
	assert_eq(
		_rune(&"vortex").get_effect(3).describe_strength(texts), "Zieht Gegner 60 px zur Mitte"
	)
