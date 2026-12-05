extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.4, Etappe 4): die Runenmine im Boss-Kampf. Sie fliegt
# zum Mauszeiger (höchstens `base_range_px`), wird scharf, zündet bei Berührung durch Boss oder
# Diener und sonst von selbst nach `arena_fuse_ms`. Für Boss-Mechaniken zählt je Bild nur der
# erste Einschlag (Spiegelschild), die übrigen sind Effekt-Treffer. Werte aus der echten Config.

const CONFIG_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"
const BOSS_ID: int = 0
const BOSS_RADIUS: float = 40.0
const DAMAGE: float = 100.0

var _config: RuneMineConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as RuneMineConfig


func _spell(effects: Array[AbilityUpgradeEffect] = []) -> RuneMineArenaSpell:
	return RuneMineArenaSpell.create(
		_config, BossFireballBoost.from_effects(effects, null, 0.0, Element.Kind.FIRE)
	)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


func _throw(
	spell: RuneMineArenaSpell, aim: Vector2, targets: Array[CombatTarget]
) -> Array[SpellImpact]:
	return spell.strike(
		Vector2.ZERO, aim, targets, SpellCombatStats.create(DAMAGE, 0.0, 2.0, 0.0), _rng()
	)


func _boss_at(center: Vector2) -> CombatTarget:
	return CombatTarget.create(
		BOSS_ID, CircleHitbox.create(center, BOSS_RADIUS), CombatTarget.Kind.BOSS
	)


func _add_at(target_id: int, center: Vector2) -> CombatTarget:
	return CombatTarget.create(target_id, CircleHitbox.create(center, 10.0), CombatTarget.Kind.ADD)


func test_it_is_the_rune_mine_thrown_from_the_body() -> void:
	var spell := _spell()

	assert_eq(spell.get_ability_id(), DungeonAbility.Id.RUNE_MINE)
	assert_eq(spell.get_origin(Vector2(30.0, -20.0), Vector2(1.0, 2.0)), Vector2(1.0, 2.0))
	assert_almost_eq(spell.get_base_cooldown_s(), _config.base_cooldown_ms / 1000.0, 0.0001)


func test_a_mine_lands_at_the_cursor_but_no_farther_than_its_range() -> void:
	var spell := _spell()
	var nobody: Array[CombatTarget] = []

	assert_true(_throw(spell, Vector2(100.0, 0.0), nobody).is_empty(), "Werfen trifft nicht")
	_throw(spell, Vector2(2000.0, 0.0), nobody)

	assert_eq(spell.get_mines()[0].position, Vector2(100.0, 0.0))
	assert_almost_eq(spell.get_mines()[1].position.x, _config.base_range_px, 0.001)


func test_a_mine_goes_off_when_the_boss_touches_it_once_armed() -> void:
	var spell := _spell()
	var targets: Array[CombatTarget] = [_boss_at(Vector2(160.0, 0.0))]
	_throw(spell, Vector2(100.0, 0.0), targets)

	assert_true(spell.tend(_config.arm_ms - 1.0, targets).is_empty())
	var impacts := spell.tend(1.0, targets)

	assert_eq(impacts.size(), 1)
	assert_eq(impacts[0].target_index, 0)
	assert_almost_eq(impacts[0].damage_roll.damage, DAMAGE * _config.base_damage_factor, 0.0001)
	assert_false(impacts[0].is_repeat)
	assert_true(spell.get_mines().is_empty())


func test_untouched_a_mine_goes_off_by_itself_after_its_fuse() -> void:
	var spell := _spell()
	var gap := _config.explosion_radius_px - 10.0
	var targets: Array[CombatTarget] = [_boss_at(Vector2(100.0 + gap + BOSS_RADIUS, 0.0))]
	_throw(spell, Vector2(100.0, 0.0), targets)

	for frame in 249:
		assert_true(spell.tend(16.0, targets).is_empty(), "Bild %d" % frame)
	var impacts := spell.tend(_config.arena_fuse_ms - 249.0 * 16.0, targets)

	assert_eq(impacts.size(), 1, "der Boss ragt in den Umkreis, berührt die Mine aber nicht")
	assert_true(spell.get_mines().is_empty())


func test_only_the_first_impact_of_a_frame_counts_for_boss_mechanics() -> void:
	var spell := _spell()
	var targets: Array[CombatTarget] = [
		_boss_at(Vector2(160.0, 0.0)), _add_at(7, Vector2(60.0, 0.0))
	]
	_throw(spell, Vector2(100.0, 0.0), targets)

	var impacts := spell.tend(_config.arm_ms, targets)

	assert_eq(impacts.size(), 2)
	assert_false(impacts[0].is_repeat)
	assert_true(impacts[1].is_repeat, "ein Effekt-Treffer mit vollem Schaden")
	assert_almost_eq(impacts[1].damage_roll.damage, impacts[0].damage_roll.damage, 0.0001)


func test_a_chain_fuse_counts_only_one_hit_for_the_whole_chain() -> void:
	var chain := ChainFuseEffect.new()
	chain.radius_px = 150.0
	chain.bonus_percent = 10.0
	var spell := _spell([chain] as Array[AbilityUpgradeEffect])
	var targets: Array[CombatTarget] = [_boss_at(Vector2(160.0, 0.0))]
	_throw(spell, Vector2(100.0, 0.0), targets)
	_throw(spell, Vector2(200.0, 0.0), targets)

	var impacts := spell.tend(_config.arm_ms, targets)

	assert_eq(impacts.size(), 2, "beide Minen treffen den Boss")
	assert_false(impacts[0].is_repeat)
	assert_true(impacts[1].is_repeat)
	var full := DAMAGE * _config.base_damage_factor
	assert_almost_eq(impacts[1].damage_roll.damage, full * 1.1, 0.0001)


func test_inside_a_cage_the_mine_stays_in_it_and_strikes_only_the_wall() -> void:
	var spell := _spell()
	var cage := CombatTarget.create(
		9, CircleHitbox.create(Vector2.ZERO, 80.0), CombatTarget.Kind.CAGE
	)
	var targets: Array[CombatTarget] = [cage, _boss_at(Vector2(120.0, 0.0))]
	_throw(spell, Vector2(300.0, 0.0), targets)

	assert_lt(spell.get_mines()[0].position.length(), 80.0)
	var impacts := spell.tend(_config.arena_fuse_ms, targets)

	assert_eq(impacts.size(), 1)
	assert_eq(impacts[0].target_index, 0, "nur die Wand")


func test_inside_a_cage_the_wall_sets_the_mine_off_once_armed() -> void:
	# Etappe 5 (Prüfpunkt aus Etappe 4): Im Käfig wartet die Mine nicht ihre Zündschnur ab.
	var spell := _spell()
	var cage := CombatTarget.create(
		9, CircleHitbox.create(Vector2.ZERO, 80.0), CombatTarget.Kind.CAGE
	)
	var targets: Array[CombatTarget] = [cage, _boss_at(Vector2(600.0, 0.0))]
	_throw(spell, Vector2(30.0, 0.0), targets)

	assert_true(spell.tend(_config.arm_ms - 1.0, targets).is_empty(), "noch nicht scharf")
	var impacts := spell.tend(1.0, targets)

	assert_eq(impacts.size(), 1)
	assert_eq(impacts[0].target_index, 0, "die Wand")
	assert_true(spell.get_mines().is_empty())


func test_far_from_a_cage_a_mine_still_waits_for_a_touch() -> void:
	var spell := _spell()
	var cage := CombatTarget.create(
		9, CircleHitbox.create(Vector2(-500.0, 0.0), 80.0), CombatTarget.Kind.CAGE
	)
	var targets: Array[CombatTarget] = [cage, _boss_at(Vector2(600.0, 0.0))]
	_throw(spell, Vector2(100.0, 0.0), targets)

	assert_true(spell.tend(_config.arm_ms, targets).is_empty())
	assert_eq(spell.get_mines().size(), 1)
