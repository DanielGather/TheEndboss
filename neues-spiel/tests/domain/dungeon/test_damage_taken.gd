extends GutTest

# Neu (PRD Damage-Meter A2, Etappe 3): `DungeonEnemy.take_damage` sagt, was ein Treffer angerichtet
# hat: geschluckter Schild eines Elite-Affixes, abgezogenes Leben (höchstens das Restleben),
# Overkill und Kill. Nachkämpfer aus `EnemyFixture` (10 Leben), Schild aus der echten
# `dungeon_content.tres` (Geschützt: halbes Leben).

const TOLERANCE: float = 0.0001

var _content: DungeonContent


func before_all() -> void:
	_content = load("res://src/config/dungeon/dungeon_content.tres") as DungeonContent


func _spawn(elite: EliteInfo = null) -> DungeonEnemy:
	return EnemyHorde.new().spawn(
		EnemyFixture.build_melee(), Vector2(500.0, 500.0), DirectorFixture.seeded(1), elite
	)


func test_a_hit_takes_life_without_overkill() -> void:
	var taken := _spawn().take_damage(4.0)

	assert_true(taken.landed)
	assert_eq(taken.life_lost, 4.0)
	assert_eq(taken.shield_absorbed, 0.0)
	assert_eq(taken.overkill, 0.0)
	assert_false(taken.killed)
	assert_eq(taken.get_effective(), 4.0)


func test_a_killing_hit_takes_only_the_rest_of_the_life_the_rest_is_overkill() -> void:
	var enemy := _spawn()
	enemy.take_damage(4.0)

	var taken := enemy.take_damage(10.0)

	assert_eq(taken.life_lost, 6.0)
	assert_eq(taken.overkill, 4.0)
	assert_true(taken.killed)
	assert_eq(taken.get_effective(), 6.0)


func test_a_hit_on_a_dying_enemy_does_not_land() -> void:
	var enemy := _spawn()
	enemy.take_damage(15.0)

	var taken := enemy.take_damage(3.0)

	assert_false(taken.landed)
	assert_eq(taken.get_effective(), 0.0)
	assert_eq(taken.overkill, 0.0)
	assert_false(taken.killed)


func test_the_shield_of_an_elite_counts_as_effective_damage() -> void:
	var affixes: Array[AffixDef] = [_content.get_affix("shielded")]
	var enemy := _spawn(EliteInfo.create(affixes, _content.elite, 1.0))
	var shield := enemy.get_affix_runtimes()[0] as ShieldRuntime
	var hp_before := enemy.hp

	var swallowed := enemy.take_damage(shield.max_shield - 1.0)
	var through := enemy.take_damage(6.0)

	assert_almost_eq(swallowed.shield_absorbed, shield.max_shield - 1.0, TOLERANCE)
	assert_eq(swallowed.life_lost, 0.0)
	assert_almost_eq(through.shield_absorbed, 1.0, TOLERANCE)
	assert_almost_eq(through.life_lost, 5.0, TOLERANCE)
	assert_almost_eq(
		swallowed.get_effective() + through.get_effective(), shield.max_shield + 5.0, TOLERANCE
	)
	assert_almost_eq(enemy.hp, hp_before - 5.0, TOLERANCE)


func test_an_escaping_treasure_goblin_takes_nothing() -> void:
	var goblin_def := SaveFixture.load_content().dungeon.treasure_goblin.goblin
	var goblin := (
		goblin_def.spawn_enemy(1, Vector2(500.0, 500.0), 0.0) as TreasureGoblinDungeonEnemy
	)
	goblin.phase = TreasureGoblinDungeonEnemy.Phase.ESCAPING

	assert_false(goblin.take_damage(5.0).landed)
	goblin.phase = TreasureGoblinDungeonEnemy.Phase.TAUNT
	assert_true(goblin.take_damage(5.0).landed)
