extends GutTest

# PRD_Beute_Fortschrittskette 7.2 bis 7.4 und 16: Der Goblin spottet 0,8 s (treffbar), flieht dann,
# greift nie an, meldet je 20 % verlorenes Leben genau einen Spritzer (nicht beim Tod), entkommt
# nach 15 s (1 s nicht treffbar, dann weg) und läuft durch andere Gegner hindurch. Echte Config des
# Goblins mit 100 Leben.

const WORLD: Vector2 = Vector2(3000.0, 1688.0)
const PLAYER: Vector2 = Vector2(400.0, 400.0)
const FRAME_MS: float = 16.0

var _def: TreasureGoblinDef


func before_each() -> void:
	var real := SaveFixture.load_content().dungeon.treasure_goblin.goblin
	_def = real.duplicate() as TreasureGoblinDef
	_def.hp = 100.0


func _goblin(position: Vector2 = Vector2(1500.0, 800.0)) -> TreasureGoblinDungeonEnemy:
	var goblin := _def.spawn_enemy(1, position, 0.0) as TreasureGoblinDungeonEnemy
	goblin.prepare(WORLD, 5)
	goblin.has_entered_world = true
	return goblin


func _run_ms(goblin: TreasureGoblinDungeonEnemy, duration_ms: float) -> void:
	for frame in ceili(duration_ms / FRAME_MS):
		goblin.move(FRAME_MS, PLAYER, WORLD, 0.0)


func test_it_taunts_first_and_is_already_a_target() -> void:
	var goblin := _goblin()
	var start := goblin.position

	_run_ms(goblin, 700.0)

	assert_eq(goblin.phase, TreasureGoblinDungeonEnemy.Phase.TAUNT)
	assert_eq(goblin.position, start, "steht")
	assert_true(goblin.is_targetable())
	assert_true(goblin.take_damage(1.0).landed)


func test_then_it_flees_away_from_the_player() -> void:
	var goblin := _goblin()
	var distance_before := goblin.position.distance_to(PLAYER)

	_run_ms(goblin, 3000.0)

	assert_eq(goblin.phase, TreasureGoblinDungeonEnemy.Phase.FLEE)
	assert_gt(goblin.position.distance_to(PLAYER), distance_before)


func test_it_never_attacks() -> void:
	var goblin := _goblin(PLAYER)

	var result := goblin.attack(FRAME_MS, CircleHitbox.create(PLAYER, 24.0))

	assert_eq(result.damage, 0.0)


func test_every_20_percent_of_lost_life_spills_exactly_once() -> void:
	var goblin := _goblin()

	goblin.take_damage(25.0)
	assert_eq(goblin.take_spills(), 1, "25 % verloren")
	assert_eq(goblin.take_spills(), 0, "abgeholt")
	goblin.take_damage(10.0)
	assert_eq(goblin.take_spills(), 0, "35 %: noch keine neue Schwelle")
	goblin.take_damage(50.0)
	assert_eq(goblin.take_spills(), 3, "85 %: die Schwellen 40, 60 und 80 %")
	goblin.take_damage(15.0)
	assert_true(goblin.is_dying())
	assert_eq(goblin.take_spills(), 0, "beim Tod kein Spritzer, dann kommt der Jackpot")


func test_after_15_seconds_it_escapes_and_then_leaves() -> void:
	var goblin := _goblin()

	_run_ms(goblin, 15100.0)
	assert_eq(goblin.phase, TreasureGoblinDungeonEnemy.Phase.ESCAPING)
	assert_false(goblin.is_targetable())
	assert_false(goblin.take_damage(50.0).landed, "beim Entkommen nicht treffbar")
	assert_false(goblin.has_left())

	_run_ms(goblin, 1100.0)
	assert_true(goblin.has_left())
	assert_eq(goblin.get_escape_progress(), 1.0)


func test_it_never_gets_an_affix() -> void:
	assert_eq(_def.get_archetype() & EnemyDef.ALL_ARCHETYPES, 0, "nie ein Affix")
