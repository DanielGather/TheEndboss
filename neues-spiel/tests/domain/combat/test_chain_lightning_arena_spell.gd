extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 5.1, Etappe 3): der Kettenblitz im Boss-Kampf. Er trifft das
# erste Ziel auf der Linie zur Maus, springt zu Adds und schlägt ohne Sprungziel erneut im selben
# Ziel ein; neben dem Ziel verfehlt er. Werte aus der echten Config nachgerechnet.

const CONFIG_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const BOSS_ID: int = 0

var _config: ChainLightningConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as ChainLightningConfig


func _spell(boost: BossFireballBoost = null) -> ChainLightningArenaSpell:
	var used_boost := boost
	if used_boost == null:
		used_boost = BossFireballBoost.from_effects([], null, 0.0, Element.Kind.LIGHTNING)
	return ChainLightningArenaSpell.create(_config, used_boost)


func _stats(crit_chance: float = 0.0) -> SpellCombatStats:
	return SpellCombatStats.create(100.0, crit_chance, 2.0, 0.0)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return rng


func _boss_at(center: Vector2) -> CombatTarget:
	return CombatTarget.create(BOSS_ID, CircleHitbox.create(center, 40.0), CombatTarget.Kind.BOSS)


func _add_at(target_id: int, center: Vector2) -> CombatTarget:
	return CombatTarget.create(target_id, CircleHitbox.create(center, 10.0), CombatTarget.Kind.ADD)


func test_without_a_jump_target_it_strikes_the_boss_again() -> void:
	var targets: Array[CombatTarget] = [_boss_at(Vector2(500.0, 0.0))]

	var links := _spell().strike(Vector2.ZERO, Vector2(900.0, 0.0), targets, _stats(), _rng())

	assert_eq(links.size(), 1 + _config.jump_count)
	var first := 100.0 * _config.base_damage_factor
	assert_almost_eq(links[0].damage_roll.damage, first, 0.0001)
	assert_false(links[0].is_repeat)
	for link: ChainLightningLink in links.slice(1):
		assert_eq(link.target_index, 0)
		assert_true(link.is_repeat)
		assert_almost_eq(
			link.damage_roll.damage, first * _config.repeat_damage_percent / 100.0, 0.0001
		)


func test_it_jumps_to_adds_first_and_then_strikes_again() -> void:
	var targets: Array[CombatTarget] = [
		_boss_at(Vector2(500.0, 0.0)), _add_at(7, Vector2(500.0, 120.0))
	]

	var links := _spell().strike(Vector2.ZERO, Vector2(900.0, 0.0), targets, _stats(), _rng())

	assert_eq(links[0].target_index, 0)
	assert_eq(links[1].target_index, 1)
	var first := 100.0 * _config.base_damage_factor
	assert_almost_eq(
		links[1].damage_roll.damage, first * _config.jump_damage_percent / 100.0, 0.0001
	)
	assert_true(links[2].is_repeat)
	assert_eq(links[2].target_index, 1, "erneut im zuletzt getroffenen Ziel")


func test_the_line_misses_beside_the_target_but_the_cooldown_runs() -> void:
	var beside := 40.0 + _config.aim_width_px / 2.0 + 5.0
	var targets: Array[CombatTarget] = [_boss_at(Vector2(500.0, beside))]
	var spell := _spell()
	spell.start_cooldown(0.0)

	var links := spell.strike(Vector2.ZERO, Vector2(900.0, 0.0), targets, _stats(), _rng())

	assert_true(links.is_empty())
	assert_false(spell.can_cast())


func test_it_does_not_reach_beyond_its_arena_range() -> void:
	var targets: Array[CombatTarget] = [_boss_at(Vector2(_config.arena_range_px + 100.0, 0.0))]

	var links := _spell().strike(Vector2.ZERO, Vector2(1.0, 0.0), targets, _stats(), _rng())

	assert_true(links.is_empty())


func test_every_hit_carries_its_crit_flag() -> void:
	var targets: Array[CombatTarget] = [_boss_at(Vector2(500.0, 0.0))]

	var links := _spell().strike(Vector2.ZERO, Vector2(900.0, 0.0), targets, _stats(1.0), _rng())

	for link in links:
		assert_true(link.damage_roll.is_crit)


func test_after_a_blink_the_next_cast_is_critical() -> void:
	var boost := BossFireballBoost.new()
	boost.element = Element.Kind.LIGHTNING
	boost.crit_shots_after_blink = 1
	var spell := _spell(boost)
	var targets: Array[CombatTarget] = [_boss_at(Vector2(500.0, 0.0))]
	spell.on_blink()

	var blinked := spell.strike(Vector2.ZERO, Vector2(900.0, 0.0), targets, _stats(), _rng())
	var normal := spell.strike(Vector2.ZERO, Vector2(900.0, 0.0), targets, _stats(), _rng())

	assert_true(blinked[0].damage_roll.is_crit)
	assert_false(normal[0].damage_roll.is_crit)


func test_the_cooldown_comes_from_the_config_and_the_final_stats() -> void:
	var spell := _spell()

	spell.start_cooldown(0.2)

	var expected := _config.base_cooldown_ms * 0.8
	assert_almost_eq(spell.get_cooldown().get_remaining_ms(), expected, 0.001)
	assert_almost_eq(spell.get_cooldown_duration_ms(0.2), expected, 0.001)
	spell.advance(expected)
	assert_true(spell.can_cast())


func test_inside_a_cage_it_strikes_the_wall_without_jumping() -> void:
	var cage := CombatTarget.create(
		9, CircleHitbox.create(Vector2.ZERO, 150.0), CombatTarget.Kind.CAGE
	)
	var targets: Array[CombatTarget] = [cage, _boss_at(Vector2(500.0, 0.0))]

	var links := _spell().strike(Vector2.ZERO, Vector2(900.0, 0.0), targets, _stats(), _rng())

	assert_eq(links.size(), 1)
	assert_eq(links[0].target_index, 0)
	assert_almost_eq(links[0].position.x, 150.0, 0.001)


func test_its_element_is_lightning_unless_a_conversion_rune_changes_it() -> void:
	assert_eq(_spell().get_boost().element, Element.Kind.LIGHTNING)
	var catalog := load("res://src/config/runes/rune_catalog.tres") as RuneCatalog
	var frost: Array[AbilityUpgradeEffect] = [
		catalog.get_support_rune(&"frost_conversion").get_effect(1)
	]
	var converted := BossFireballBoost.from_effects(frost, null, 0.0, Element.Kind.LIGHTNING)
	assert_eq(converted.element, Element.Kind.FROST)
	assert_eq(BossFireballBoost.from_effects([]).element, Element.Kind.FIRE)


func test_a_muzzle_clamped_onto_the_cage_wall_still_strikes_the_wall() -> void:
	var cage := CombatTarget.create(
		9, CircleHitbox.create(Vector2.ZERO, 150.0), CombatTarget.Kind.CAGE
	)
	var targets: Array[CombatTarget] = [cage, _boss_at(Vector2(500.0, 0.0))]
	var on_rim := Vector2(1.0, 1.0).normalized() * 150.0

	var links := _spell().strike(on_rim, Vector2(900.0, 0.0), targets, _stats(), _rng())

	assert_eq(links.size(), 1)
	assert_eq(links[0].target_index, 0)


func test_it_strikes_the_rim_of_the_boss_on_the_side_it_comes_from() -> void:
	var targets: Array[CombatTarget] = [_boss_at(Vector2(500.0, 0.0))]

	var links := _spell().strike(Vector2.ZERO, Vector2(900.0, 0.0), targets, _stats(), _rng())

	for link in links:
		assert_almost_eq(link.position.x, 460.0, 0.001)
		assert_almost_eq(link.position.y, 0.0, 0.001)
