extends GutTest

# Neu (PRD Damage-Meter, Etappe 3): Der `DungeonHitApplier` bucht jeden angekommenen Treffer ins
# Damage-Meter des Laufs (`DungeonRun.damage_meter`): angerichtet = abgezogenes Leben plus
# geschluckter Affix-Schild, der Rest Overkill; Brand als Takt unter seinem Entzünder; Gnadenstoß
# als eigener Teil. Rein beobachtend: Schaden, Kills und `source_ability_id` bleiben, wie sie waren.

const CONTENT_PATH: String = "res://src/config/dungeon/dungeon_content.tres"
const CORRUPTION_PATH: String = "res://src/config/runes/corruption/rune_corruption_config.tres"
const ENEMY_HP: float = 1000.0
const TOLERANCE: float = 0.001

var _content: DungeonContent
var _horde: EnemyHorde
var _applier: DungeonHitApplier
var _run: DungeonRun
var _unlocked: UnlockedAbilities
var _rng: RandomNumberGenerator


func before_all() -> void:
	_content = load(CONTENT_PATH) as DungeonContent


func before_each() -> void:
	_horde = EnemyHorde.new()
	_applier = DungeonHitApplier.create(
		_horde, HitNumberDisplay.new(), LifestealBudget.new(), _content
	)
	_run = DungeonRun.create(
		DungeonConfigFixture.build_config(), DungeonConfigFixture.build_dungeon(), 1200.0
	)
	_run.start()
	_run.damage_meter = DamageMeterTally.create(10000.0, 5000.0, 240)
	_unlocked = UnlockedAbilities.create(_content.abilities, UpgradeLimits.new())
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _spawn(position: Vector2, elite: EliteInfo = null) -> DungeonEnemy:
	var enemy_def := EnemyFixture.build_melee()
	enemy_def.hp = ENEMY_HP
	enemy_def.resistances = null
	var enemy := _horde.spawn(enemy_def, position, _rng, elite)
	enemy.has_entered_world = true
	return enemy


func _shielded_elite(position: Vector2) -> DungeonEnemy:
	var affixes: Array[AffixDef] = [_content.get_affix("shielded")]
	return _spawn(position, EliteInfo.create(affixes, _content.elite, 1.0))


func _hit(
	enemy: DungeonEnemy,
	amount: float,
	owner_id: StringName,
	part_id: StringName = DamageMeterSource.PART_DIRECT,
	element := Element.Kind.NONE
) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), amount, amount > 150.0)
	hit.element = element
	hit.source_ability_id = owner_id
	hit.meter_source = DamageMeterSource.create(owner_id, part_id)
	return hit


func _apply(hits: Array[AbilityHit]) -> void:
	_applier.apply(
		hits,
		Vector2(2500.0, 1500.0),
		AbilityCharacterStats.create(1.0, 0.0, 2.0, 0.0, 0.0, 1.0),
		_unlocked,
		_run
	)


## Was die Gegner noch aushalten: Leben (nicht unter 0) plus Schild der Affixe.
func _pool(enemies: Array[DungeonEnemy]) -> float:
	var pool := 0.0
	for enemy in enemies:
		pool += maxf(enemy.hp, 0.0)
		for runtime in enemy.get_affix_runtimes():
			if runtime is ShieldRuntime:
				pool += (runtime as ShieldRuntime).shield
	return pool


func _row(owner_id: StringName) -> DamageMeterRow:
	for row in _run.damage_meter.get_rows(1000.0):
		if row.owner_id == owner_id:
			return row
	return null


func _part(owner_id: StringName, part_id: StringName) -> DamageMeterRow:
	for row in _run.damage_meter.get_parts(owner_id, 1000.0):
		if row.part_id == part_id:
			return row
	return null


func test_the_meter_counts_exactly_the_life_and_shield_the_enemies_lost() -> void:
	var enemies: Array[DungeonEnemy] = [
		_spawn(Vector2(500, 500)), _spawn(Vector2(900, 500)), _shielded_elite(Vector2(500, 900))
	]
	var before := _pool(enemies)
	var dealt_before := 0.0

	for round_index in 6:
		var hits: Array[AbilityHit] = []
		for enemy in enemies:
			hits.append(_hit(enemy, 90.0 + round_index * 60.0, DamageMeterSource.OWNER_FIREBALL))
			hits.append(
				_hit(
					enemy,
					40.0,
					DamageMeterSource.OWNER_PULSE,
					DamageMeterSource.PART_IMPLOSION,
					Element.Kind.FIRE
				)
			)
		_apply(hits)
	var meter := _run.damage_meter

	assert_almost_eq(meter.get_total_effective(), before - _pool(enemies), TOLERANCE)
	assert_null(_row(DamageMeterSource.OWNER_OTHER), "nichts unter Sonstiges")
	var dying := 0
	for enemy in enemies:
		dying += 1 if enemy.is_dying() else 0
	assert_gt(dying, 0, "die Runde tötet")
	assert_eq(meter.get_kill_count(), dying)
	assert_gt(meter.get_total_overkill(), 0.0)
	assert_gt(_run.get_damage_dealt(), dealt_before, "der Lauf zählt weiter die volle Zahl")


func test_kills_and_the_mechanical_source_stay_what_they_were() -> void:
	var enemy := _spawn(Vector2(500, 500))

	_apply([_hit(enemy, ENEMY_HP + 50.0, DamageMeterSource.OWNER_PULSE)] as Array[AbilityHit])

	assert_true(enemy.is_dying())
	assert_eq(enemy.killed_by_ability_id, AbilityHit.SOURCE_PULSE)
	assert_eq(_run.get_damage_dealt(), ENEMY_HP + 50.0)
	var row := _row(DamageMeterSource.OWNER_PULSE)
	assert_almost_eq(row.total_effective, ENEMY_HP, TOLERANCE)
	assert_almost_eq(row.overkill, 50.0, TOLERANCE)
	assert_eq(row.kill_count, 1)


func test_a_hit_without_source_lands_under_other() -> void:
	var enemy := _spawn(Vector2(500, 500))
	var hit := AbilityHit.create(str(enemy.id), 30.0)

	_apply([hit] as Array[AbilityHit])

	assert_almost_eq(_row(DamageMeterSource.OWNER_OTHER).total_effective, 30.0, TOLERANCE)


func test_the_burn_ticks_land_under_the_igniter() -> void:
	var enemy := _spawn(Vector2(500, 500))
	_apply(
		(
			[
				_hit(
					enemy,
					100.0,
					DamageMeterSource.OWNER_PULSE,
					DamageMeterSource.PART_IMPLOSION,
					Element.Kind.FIRE
				)
			]
			as Array[AbilityHit]
		)
	)
	assert_true(enemy.conditions.burn.is_burning())

	var step := _horde.update(
		_content.status_effects.burn_tick_ms,
		CircleHitbox.create(Vector2(2500.0, 1500.0), 10.0),
		DungeonConfigFixture.build_config(),
		_rng
	)
	_apply(step.burn_hits)

	assert_gt(step.burn_hits.size(), 0)
	assert_eq(step.burn_hits[0].source_ability_id, AbilityHit.SOURCE_PULSE, "Mechanik unverändert")
	var burn := _part(DamageMeterSource.OWNER_PULSE, DamageMeterSource.PART_BURN)
	assert_not_null(burn)
	assert_gt(burn.total_effective, 0.0)
	assert_eq(burn.tick_count, step.burn_hits.size())
	assert_eq(burn.hit_count, 0)


func test_the_coup_de_grace_is_its_own_part_and_takes_the_kill() -> void:
	var corruption := load(CORRUPTION_PATH) as RuneCorruptionConfig
	var grace := corruption.get_bonus(&"coup_de_grace") as CoupDeGraceBonusDef
	var shape := CorruptionShape.new()
	grace.add_to(shape, Element.Kind.NONE)
	var enemy := _spawn(Vector2(500, 500))
	enemy.hp = ENEMY_HP * grace.life_threshold_percent / 100.0 + 50.0
	var rest := enemy.hp - 100.0
	var hit := _hit(enemy, 100.0, DamageMeterSource.OWNER_FIREBALL)
	hit.corruption = shape

	_apply([hit] as Array[AbilityHit])

	assert_true(enemy.is_dying())
	var direct := _part(DamageMeterSource.OWNER_FIREBALL, DamageMeterSource.PART_DIRECT)
	var execute := _part(DamageMeterSource.OWNER_FIREBALL, DamageMeterSource.PART_EXECUTE)
	assert_almost_eq(direct.total_effective, 100.0, TOLERANCE)
	assert_eq(direct.kill_count, 0)
	assert_almost_eq(execute.total_effective, rest, TOLERANCE)
	assert_eq(execute.kill_count, 1)
	assert_eq(_run.damage_meter.get_kill_count(), 1)


func test_a_card_choice_is_listed_and_a_fusion_ends_the_time_of_its_parts() -> void:
	var meter := _run.damage_meter
	var meteor := _content.abilities.get_upgrade("unlock_meteor_shower")
	_run.advance_time(2000.0)
	_unlocked.sync([DungeonAbility.Id.METEOR_SHOWER] as Array[DungeonAbility.Id])
	DungeonMeterCards.record_choice(_run, meteor, 1, _unlocked)
	_run.advance_time(3000.0)
	_unlocked.sync([DungeonAbility.Id.EMBER_QUAKE] as Array[DungeonAbility.Id])
	DungeonMeterCards.record_choice(
		_run, _content.abilities.get_upgrade("ember_quake"), 1, _unlocked
	)
	_run.advance_time(4000.0)

	assert_eq(meter.get_card_picks().size(), 2)
	assert_eq(meter.get_card_picks()[0].run_ms, 2000.0)
	assert_almost_eq(meter.get_active_ms(&"meteor_shower", 9000.0), 3000.0, TOLERANCE)
	assert_almost_eq(meter.get_active_ms(&"ember_quake", 9000.0), 4000.0, TOLERANCE)


func test_without_a_meter_nothing_is_counted_and_nothing_breaks() -> void:
	_run.damage_meter = null
	var enemy := _spawn(Vector2(500, 500))

	_apply([_hit(enemy, 30.0, DamageMeterSource.OWNER_FIREBALL)] as Array[AbilityHit])
	DungeonMeterCards.record_choice(
		_run, _content.abilities.get_upgrade("unlock_meteor_shower"), 1, _unlocked
	)

	assert_almost_eq(enemy.hp, ENEMY_HP - 30.0, TOLERANCE)
