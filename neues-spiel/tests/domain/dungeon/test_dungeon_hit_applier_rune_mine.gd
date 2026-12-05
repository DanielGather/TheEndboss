extends GutTest

# Neu (PRD Talentbäume der Zauber 7.4, Etappe 12): Die Treffer ohne Schaden der Runenmine
# (Lockrune, Pechfalle, Glyphenbann) wirken über `DungeonHitApplier.apply` am Gegner, zählen aber
# für nichts: keine Schadenszahl, kein Leben weniger, kein Element.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const ENEMY_HP: float = 10000.0


class RecordingNumbers:
	extends HitNumberDisplay
	var amounts: Array[float] = []

	func show_number(
		_number_position: Vector2, amount: float, _kind: DamageNumberKind.Kind
	) -> void:
		amounts.append(amount)


var _content: DungeonContent
var _horde: EnemyHorde
var _numbers: RecordingNumbers
var _applier: DungeonHitApplier
var _run: DungeonRun
var _unlocked: UnlockedAbilities
var _rng: RandomNumberGenerator


func before_all() -> void:
	_content = load(CONTENT_PATH) as DungeonContent


func before_each() -> void:
	_horde = EnemyHorde.new()
	_numbers = RecordingNumbers.new()
	_applier = DungeonHitApplier.create(_horde, _numbers, LifestealBudget.new(), _content)
	_run = DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	_unlocked = UnlockedAbilities.create(_content.abilities, UpgradeLimits.new())
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _spawn() -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	var enemy := _horde.spawn(enemy_def, Vector2(500.0, 500.0), _rng)
	enemy.has_entered_world = true
	return enemy


func _apply(hit: AbilityHit) -> void:
	_applier.apply(
		[hit] as Array[AbilityHit],
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)


## Ein Zeichen der Runenmine wie aus `RuneMineMarks`: ohne Schaden, ein Nebentakt.
func _mark(enemy: DungeonEnemy) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), 0.0)
	hit.is_minor_tick = true
	hit.source_ability_id = AbilityHit.SOURCE_RUNE_MINE
	return hit


func test_a_lure_mark_gives_a_goal_but_counts_for_nothing() -> void:
	var enemy := _spawn()
	var hit := _mark(enemy)
	hit.lure_to = Vector2(700.0, 500.0)
	hit.lure_ms = 300.0

	_apply(hit)

	assert_true(enemy.marks.is_lured())
	assert_eq(enemy.marks.lure_target, Vector2(700.0, 500.0))
	assert_eq(enemy.hp, ENEMY_HP)
	assert_true(_numbers.amounts.is_empty(), "keine Schadenszahl")
	assert_eq(_run.get_kills_by_ability().size(), 0)


func test_a_tar_mark_slows_and_a_ban_mark_holds() -> void:
	var slowed := _spawn()
	var held := _spawn()
	var tar := _mark(slowed)
	tar.slow_percent = 30.0
	tar.slow_ms = 300.0
	var ban := _mark(held)
	ban.hold_ms = 150.0

	_apply(tar)
	_apply(ban)

	assert_eq(slowed.marks.hold_remaining_ms, 0.0)
	assert_gt(slowed.marks.get_speed_factor(), 0.0)
	assert_lt(slowed.marks.get_speed_factor(), 1.0)
	assert_eq(held.marks.hold_remaining_ms, 150.0)
	assert_true(_numbers.amounts.is_empty())


## Lockrune und Strudel zusammen: Die Lockrune ist ein Laufziel, kein Zug. Der Zug von Strudel kommt
## mit dem Treffer der Explosion (`push` zur Mitte) und versetzt den gelockten Gegner trotzdem.
func test_the_pull_of_a_vortex_wins_over_the_lure() -> void:
	var enemy := _spawn()
	var lure := _mark(enemy)
	lure.lure_to = Vector2(700.0, 500.0)
	lure.lure_ms = 300.0
	_apply(lure)
	var blast := AbilityHit.create(str(enemy.id), 10.0)
	blast.push = Vector2(-40.0, 0.0)

	_apply(blast)

	assert_eq(enemy.position, Vector2(460.0, 500.0), "der Zug versetzt ihn weg vom Laufziel")
	assert_true(enemy.marks.is_lured())
