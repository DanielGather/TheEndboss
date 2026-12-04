extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.3, Etappe 3): die Glutgeister als Start-Zauber im
# Dungeon. Die Figur zaubert nicht; die Geister stoßen im gemeinsamen Takt einzeln auf die nächsten
# Gegner im Umkreis, jeder Stoß ein Treffer mit dem Schaden aus den Endwerten und eigenem
# Krit-Wurf, jeder Takt ein Wurf. Rudel bringt Geister, Opferglut lässt sie explodieren. Werte aus
# der echten Config.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_spirits_config.tres"
const FRAME_MS: float = 100.0
const ORIGIN: Vector2 = Vector2(1000, 1000)
const DAMAGE: float = 10.0

var _config: EmberSpiritsConfig
var _spell: EmberSpiritsStartSpell
var _rng: RandomNumberGenerator


func before_all() -> void:
	_config = load(CONFIG_PATH) as EmberSpiritsConfig


func before_each() -> void:
	_spell = EmberSpiritsStartSpell.create(_config, 0)
	_rng = RandomNumberGenerator.new()
	_rng.seed = 5


func _stats(
	shape: CompanionShape = CompanionShape.new(), crit_chance: float = 0.0
) -> EffectiveAbilityStats:
	var stats := EffectiveAbilityStats.create(
		DAMAGE,
		_config.base_cooldown_ms,
		_config.base_range_px,
		0.0,
		crit_chance,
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
	frames: int, enemies: Array[TargetCandidate], stats: EffectiveAbilityStats
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	for frame in frames:
		hits.append_array(_spell.lead(FRAME_MS, ORIGIN, enemies, stats, _rng))
	return hits


func test_the_figure_never_casts_itself() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]
	var target := _spell.plan_cast(
		1000.0, ORIGIN, enemies, _stats(), DungeonConfig.NoTargetCooldown.CONTINUE
	)

	assert_null(target)
	assert_eq(_spell.strike(_stats(), ORIGIN, "a", enemies, _rng).size(), 0)
	assert_eq(_spell.get_ability_id(), DungeonAbility.Id.EMBER_SPIRITS)
	assert_eq(_spell.get_source_id(), AbilityHit.SOURCE_EMBER_SPIRITS)


func test_each_spirit_strikes_one_of_the_nearest_enemies_with_the_damage_of_the_end_values(
) -> void:
	var enemies: Array[TargetCandidate] = [
		_enemy("far", Vector2(300, 0)),
		_enemy("near", Vector2(100, 0)),
		_enemy("out", Vector2(500, 0)),
	]

	var hits := _spell.lead(FRAME_MS, ORIGIN, enemies, _stats(), _rng)

	assert_eq(hits.size(), 2, "zwei Geister, sofort")
	assert_eq(hits[0].target_id, "near")
	assert_eq(hits[1].target_id, "far")
	for hit in hits:
		assert_eq(hit.amount, DAMAGE, "damage_per_hit aus den Endwerten")
		assert_eq(hit.element, Element.Kind.FIRE)
		assert_eq(hit.source_ability_id, AbilityHit.SOURCE_EMBER_SPIRITS)
	assert_eq(_spell.take_started_casts(), 1, "ein Angriffstakt ist ein Wurf")


func test_with_one_enemy_all_spirits_strike_it_every_attack_interval() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]

	var hits := _lead(25, enemies, _stats())

	assert_eq(hits.size(), 6, "drei Takte in 2,5 s, je zwei Stöße")
	assert_eq(_spell.take_started_casts(), 3)
	for hit in hits:
		assert_eq(hit.target_id, "a")


func test_nothing_happens_without_an_enemy_in_range() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("out", Vector2(500, 0))]

	assert_eq(_lead(20, enemies, _stats()).size(), 0)
	assert_eq(_spell.take_started_casts(), 0)


func test_each_strike_rolls_its_own_crit() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]

	var hits := _lead(120, enemies, _stats(CompanionShape.new(), 0.5))

	var crits := 0
	for hit in hits:
		if hit.is_crit:
			crits += 1
			assert_eq(hit.amount, DAMAGE * 2.0)
	assert_between(crits, 1, hits.size() - 1, "mal Krit, mal nicht")


func test_the_pack_brings_more_spirits_up_to_the_cap() -> void:
	var pack := CompanionShape.new()
	pack.extra_spirits = 2
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]

	assert_eq(_spell.lead(FRAME_MS, ORIGIN, enemies, _stats(pack), _rng).size(), 4)
	pack.extra_spirits = 50
	assert_eq(_spell.get_spirit_count(_stats(pack)), _config.max_spirits)
	assert_eq(_spell.build_info(_stats(pack)).projectile_count, _config.max_spirits)


func test_burnout_makes_a_spirit_explode_on_the_nearest_enemy() -> void:
	var burnout := CompanionShape.new()
	burnout.burnout_lifetime_ms = 6000.0
	burnout.burnout_percent = 150.0
	burnout.burnout_radius_px = 90.0
	var enemies: Array[TargetCandidate] = [
		_enemy("near", Vector2(100, 0)),
		_enemy("beside", Vector2(150, 0)),
		_enemy("far", Vector2(300, 0)),
	]

	# Geist 1 von 2 erlischt mit Opferglut nach 3 s (versetzt), Geist 0 nach 6 s.
	var hits := _lead(30, enemies, _stats(burnout))

	var burst_damage := DAMAGE * 1.5
	var bursts: Array[String] = []
	for hit in hits:
		if is_equal_approx(hit.amount, burst_damage):
			bursts.append(hit.target_id)
	assert_eq(bursts, ["near", "beside"] as Array[String], "im Umkreis 90 um den nächsten")
	assert_eq(_spell.take_burst_points().size(), 1)


func test_without_burnout_a_spirit_just_burns_out() -> void:
	var enemies: Array[TargetCandidate] = [_enemy("a", Vector2(100, 0))]

	var hits := _lead(130, enemies, _stats())

	for hit in hits:
		assert_eq(hit.amount, DAMAGE)
	assert_eq(_spell.take_burst_points().size(), 0)
