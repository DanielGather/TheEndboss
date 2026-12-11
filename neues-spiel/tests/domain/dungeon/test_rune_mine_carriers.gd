extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 9.4 und 15, Etappe B2): die Entwicklungen der Runenmine.
# Runenträger-Golems laufen zur größten Gruppe und legen dort jede zweite Mine (Pioniertrupp: zwei
# Golems, jede Mine); der Minenteppich sammelt Legen und legt eine Linie auf einmal (Sperrgürtel:
# zwei Linien); die Leichenrune legt an der Stelle eines Minen-Toten eine scharfe Mine (höchstens 3
# je Sekunde; Kettenfeld: auch Tote durch Leichenrunen). Mit jeder Form der Runenmine.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const POOL_PATH: String = "res://src/config/dungeon/upgrade_pool_config.tres"
const CONFIG_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"
const MINE_EVOLUTIONS: Array[String] = ["mine_rune_golem", "mine_carpet", "mine_corpse_rune"]
const FRAME_MS: float = 16.0

var _abilities: DungeonAbilitiesConfig
var _pool: UpgradePoolConfig
var _config: RuneMineConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig
	_pool = load(POOL_PATH) as UpgradePoolConfig
	_config = load(CONFIG_PATH) as RuneMineConfig


func _evolution(option_id: String) -> SpellEvolutionEffect:
	return _abilities.get_upgrade(option_id).effect as SpellEvolutionEffect


func _stats(
	evolution_id: String, talents: Array[AbilityUpgradeEffect] = []
) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[_evolution(evolution_id)] as Array[AbilityUpgradeEffect],
		null,
		talents
	)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	return rng


func _enemy(enemy_id: String, at: Vector2) -> TargetCandidate:
	return TargetCandidate.create(enemy_id, at, 10.0)


func _death(enemy_id: String, at: Vector2) -> EnemyDeath:
	var death := EnemyDeath.create(at, EnemyFixture.build_melee())
	death.enemy_id = enemy_id
	death.source_ability_id = AbilityHit.SOURCE_RUNE_MINE
	return death


func _forms() -> Array[AbilityUpgradeEffect]:
	return (
		[LeapingMineEffect.new(), GlyphRingEffect.new(), TimeBombEffect.new()]
		as Array[AbilityUpgradeEffect]
	)


## Legt eine Mine bei `at` und lässt sie an `victim` explodieren (gibt die Treffer zurück).
func _blow_up(
	spell: RuneMineStartSpell, stats: EffectiveAbilityStats, victim: TargetCandidate
) -> Array[AbilityHit]:
	var enemies: Array[TargetCandidate] = [victim]
	spell.strike(stats, victim.position, "", enemies, _rng())
	var hits: Array[AbilityHit] = []
	for _frame in 400:
		hits.append_array(spell.advance_ground(FRAME_MS, enemies))
		if not hits.is_empty():
			break
	return hits


func test_a_rune_mine_run_gets_the_three_mine_evolutions_and_their_completions() -> void:
	var state := RunUpgradeState.new()
	state.configure(
		_abilities.upgrades,
		_abilities.get_ability_tags(),
		DungeonAbility.Id.RUNE_MINE,
		Element.Kind.NONE,
		_abilities.get_ability_stat_keys()
	)
	state.evolutions.extra_spell_rank = 5
	var offer := UpgradeRollFixture.ids_of(
		UpgradeRoller.roll(state, _abilities.upgrades, _pool, UpgradeRollFixture.seeded(1))
	)
	assert_eq(offer, MINE_EVOLUTIONS)
	var completions: Dictionary[String, String] = {
		"mine_rune_golem": "mine_pioneer_squad",
		"mine_carpet": "mine_belt",
		"mine_corpse_rune": "mine_chain_field",
	}
	for evolution_id in completions:
		var completion := _abilities.get_upgrade(completions[evolution_id])
		assert_eq(completion.completes_evolution_id, evolution_id)
		assert_eq(completion.scope, AbilityUpgradeOption.Scope.RUNE_MINE)
		assert_true((completion.effect as SpellEvolutionEffect).is_completion)


func test_the_golem_walks_to_the_biggest_group_and_lays_every_second_mine_there() -> void:
	var golem := _evolution("mine_rune_golem")
	var carriers := RuneMineCarriers.new()
	carriers.group_radius_px = 100.0
	var enemies: Array[TargetCandidate] = [
		_enemy("lone", Vector2(-300.0, 0.0)),
		_enemy("a", Vector2(400.0, 0.0)),
		_enemy("b", Vector2(420.0, 0.0)),
	]
	for _frame in 400:
		carriers.advance(FRAME_MS, Vector2.ZERO, enemies, golem)

	assert_eq(carriers.get_golems().size(), 1)
	assert_almost_eq(carriers.get_golems()[0].x, 400.0, 0.01)
	assert_eq(carriers.own_origin(Vector2.ZERO, golem), Vector2.ZERO)
	assert_eq(carriers.own_origin(Vector2.ZERO, golem), carriers.get_golems()[0])
	assert_eq(carriers.get_markers().size(), 1)


func test_the_pioneer_squad_lays_every_mine_at_its_two_golems_in_turn() -> void:
	var squad := _evolution("mine_pioneer_squad")
	var carriers := RuneMineCarriers.new()
	carriers.group_radius_px = 100.0
	var enemies: Array[TargetCandidate] = [
		_enemy("a", Vector2(400.0, 0.0)), _enemy("b", Vector2(-400.0, 0.0))
	]
	for _frame in 400:
		carriers.advance(FRAME_MS, Vector2.ZERO, enemies, squad)

	var golems := carriers.get_golems()
	assert_eq(golems.size(), 2)
	var first := carriers.own_origin(Vector2.ZERO, squad)
	var second := carriers.own_origin(Vector2.ZERO, squad)
	assert_ne(first, Vector2.ZERO)
	assert_ne(second, Vector2.ZERO)
	assert_ne(first, second, "reihum")


func test_the_carpet_collects_lays_and_puts_a_line_in_walking_direction() -> void:
	var carpet := _evolution("mine_carpet")
	var carriers := RuneMineCarriers.new()
	var none: Array[TargetCandidate] = []
	carriers.advance(FRAME_MS, Vector2.ZERO, none, carpet)
	carriers.advance(FRAME_MS, Vector2(0.0, 10.0), none, carpet)
	for _lay in carpet.count - 1:
		assert_true(carriers.store_lay(carpet))
	assert_eq(carriers.take_carpet(Vector2.ZERO, carpet).size(), 0, "noch nicht voll")
	carriers.store_lay(carpet)

	var spots := carriers.take_carpet(Vector2.ZERO, carpet)

	assert_eq(spots.size(), carpet.count)
	for index in spots.size():
		assert_almost_eq(spots[index].y, carpet.radius_px * (index + 1), 0.001)
		assert_almost_eq(spots[index].x, 0.0, 0.001)
	assert_eq(carriers.take_carpet(Vector2.ZERO, carpet).size(), 0, "die Linie ist gelegt")


func test_the_belt_puts_two_lines_left_and_right() -> void:
	var belt := _evolution("mine_belt")
	var carriers := RuneMineCarriers.new()
	for _lay in belt.count:
		carriers.store_lay(belt)

	var spots := carriers.take_carpet(Vector2.ZERO, belt)

	assert_eq(spots.size(), belt.count * 2)
	assert_almost_eq(absf(spots[0].y), belt.radius_px, 0.001, "eine Linie neben der Laufrichtung")
	assert_almost_eq(spots[belt.count].y, -spots[0].y, 0.001, "die andere gegenüber")


func test_a_corpse_rune_lies_armed_where_a_mine_killed_with_every_form() -> void:
	for form in _forms():
		var label: String = form.get_script().get_global_name()
		var stats := _stats("mine_corpse_rune", [form] as Array[AbilityUpgradeEffect])
		var spell := RuneMineStartSpell.create(_config, 0)
		var victim := _enemy("victim", Vector2(500.0, 0.0))
		assert_false(_blow_up(spell, stats, victim).is_empty(), label)
		var before := spell.get_mines().size()

		spell.lay_corpse_mines([_death("victim", victim.position)], stats, _rng())

		assert_eq(spell.get_mines().size(), before + 1, label)
		var corpse := spell.get_mines()[spell.get_mines().size() - 1]
		assert_eq(corpse.position, victim.position, label)
		assert_true(corpse.is_armed(_config.arm_ms), label)
		var expected := stats.damage_per_hit * stats.spell_evolution.get_damage_factor()
		assert_almost_eq(corpse.damage_roll.damage, expected, 0.001, label)


func test_corpse_runes_come_only_for_mine_kills_and_at_most_three_a_second() -> void:
	var stats := _stats("mine_corpse_rune")
	var spell := RuneMineStartSpell.create(_config, 0)
	var enemies: Array[TargetCandidate] = []
	for index in 5:
		enemies.append(_enemy("e%d" % index, Vector2(500.0 + index * 5.0, 0.0)))
	spell.strike(stats, Vector2(500.0, 0.0), "", enemies, _rng())
	for _frame in 100:
		if not spell.advance_ground(FRAME_MS, enemies).is_empty():
			break
	var deaths: Array[EnemyDeath] = [_death("stranger", Vector2(900.0, 0.0))]
	for enemy in enemies:
		deaths.append(_death(enemy.id, enemy.position))

	spell.lay_corpse_mines(deaths, stats, _rng())

	assert_eq(spell.get_mines().size(), stats.spell_evolution.max_per_second)


func test_only_the_chain_field_lets_corpse_runes_lay_corpse_runes() -> void:
	for evolution_id: String in ["mine_corpse_rune", "mine_chain_field"]:
		var stats := _stats(evolution_id)
		var spell := RuneMineStartSpell.create(_config, 0)
		var first := _enemy("first", Vector2(500.0, 0.0))
		_blow_up(spell, stats, first)
		spell.lay_corpse_mines([_death("first", first.position)], stats, _rng())
		var second := _enemy("second", first.position)
		var enemies: Array[TargetCandidate] = [second]
		for _frame in 100:
			if not spell.advance_ground(FRAME_MS, enemies).is_empty():
				break

		spell.lay_corpse_mines([_death("second", second.position)], stats, _rng())

		var expected := 1 if stats.spell_evolution.cascades else 0
		assert_eq(spell.get_mines().size(), expected, evolution_id)
