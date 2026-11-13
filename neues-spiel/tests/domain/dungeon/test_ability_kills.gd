extends GutTest

# Neu (PRD Feuerball-Talentbaum 4.1): Jeder Kill trägt die Fähigkeit, deren Treffer ihn tödlich
# gemacht hat; der Lauf zählt Kills je Fähigkeit. Ein Kill ohne zuordenbare Quelle zählt nur in der
# Summe. Gegner aus `EnemyFixture` (Nahkämpfer mit 10 Leben).

var _config: DungeonConfig
var _rng: RandomNumberGenerator


func before_each() -> void:
	_config = DungeonConfigFixture.build_config()
	_rng = RandomNumberGenerator.new()
	_rng.seed = 5


func _player() -> CircleHitbox:
	return CircleHitbox.create(Vector2(1500.0, 800.0), 18.0)


func _kill_with(source_id: StringName) -> EnemyDeath:
	var horde := EnemyHorde.new()
	var enemy := horde.spawn(EnemyFixture.build_melee(), Vector2(700.0, 500.0), _rng)
	horde.apply_damage(enemy.id, 10.0, source_id)
	return horde.update(16.0, _player(), _config, _rng).deaths[0]


func test_a_fireball_kill_carries_the_fireball() -> void:
	assert_eq(_kill_with(AbilityHit.SOURCE_FIREBALL).source_ability_id, &"fireball")


func test_a_kill_without_a_source_carries_none() -> void:
	assert_eq(_kill_with(&"").source_ability_id, &"")


func test_the_hit_that_made_the_enemy_die_decides_not_a_later_one() -> void:
	var horde := EnemyHorde.new()
	var enemy := horde.spawn(EnemyFixture.build_melee(), Vector2(700.0, 500.0), _rng)
	horde.apply_damage(enemy.id, 4.0, &"firewave")
	horde.apply_damage(enemy.id, 6.0, AbilityHit.SOURCE_FIREBALL)
	horde.apply_damage(enemy.id, 5.0, &"firewave")

	var death := horde.update(16.0, _player(), _config, _rng).deaths[0]

	assert_eq(death.source_ability_id, &"fireball")


func test_hits_can_be_attributed_to_a_source_all_at_once() -> void:
	var hits: Array[AbilityHit] = [AbilityHit.create("1", 3.0), AbilityHit.create("2", 4.0)]

	var attributed := AbilityHit.attribute_all(hits, AbilityHit.SOURCE_FIREBALL)

	assert_same(attributed, hits)
	assert_eq(hits[0].source_ability_id, &"fireball")
	assert_eq(hits[1].source_ability_id, &"fireball")
	assert_eq(AbilityHit.create("3", 1.0).source_ability_id, &"", "ohne Zuordnung leer")


func test_the_run_counts_kills_per_ability_and_all_kills_in_the_total() -> void:
	var run := DungeonRun.create(_config, DungeonConfigFixture.build_dungeon(), 1200.0)
	run.start()
	var deaths: Array[EnemyDeath] = [
		_kill_with(AbilityHit.SOURCE_FIREBALL),
		_kill_with(&"firewave"),
		_kill_with(AbilityHit.SOURCE_FIREBALL),
		_kill_with(&""),
	]

	run.record_deaths(deaths)

	assert_eq(run.get_kills(), 4)
	assert_eq(
		run.get_kills_by_ability(), {&"fireball": 2, &"firewave": 1} as Dictionary[StringName, int]
	)


func test_the_result_carries_the_kills_per_ability() -> void:
	var run := DungeonRun.create(_config, DungeonConfigFixture.build_dungeon(), 1200.0)
	run.start()
	run.record_deaths([_kill_with(AbilityHit.SOURCE_FIREBALL)] as Array[EnemyDeath])

	var result := run.build_result()

	assert_eq(result.kills, 1)
	assert_eq(result.kills_by_ability, {&"fireball": 1} as Dictionary[StringName, int])


func test_combat_totals_without_kills_per_ability_have_none() -> void:
	assert_eq(CombatRunTotals.create(10.0, 2).kills_by_ability, {} as Dictionary[StringName, int])


func test_combat_totals_keep_their_kills_per_ability() -> void:
	var kills: Dictionary[StringName, int] = {&"fireball": 3}

	assert_eq(CombatRunTotals.create(10.0, 3, 0, 0, kills).kills_by_ability, kills)
