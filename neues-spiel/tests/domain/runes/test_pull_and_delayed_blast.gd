extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 4): die Geschoss-Runen Sog und Zeitzünder im
# Dungeon (`DungeonFireballShots`) und im Boss-Kampf (`BossFireballVolley`). Die Runen stecken in
# einem Stab mit dem Feuerball (`StaffLoadout`, derselbe Weg wie im Spiel); erwartete Werte aus der
# Runen-Config nachgerechnet. Warteschleifen haben eine Obergrenze.

const FIREBALL_CONFIG_PATH: String = "res://src/config/fireball_config.tres"
const STEP_MS: float = 16.0
const MAX_STEPS: int = 400
const WORLD: Vector2 = Vector2(2000.0, 1000.0)
const AREA: Rect2 = Rect2(0.0, 0.0, 2000.0, 1000.0)
const MUZZLE: Vector2 = Vector2(200.0, 150.0)

var _content: GameContent
var _fireball_config: FireballConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_fireball_config = load(FIREBALL_CONFIG_PATH) as FireballConfig


func _rune(rune_id: StringName) -> SupportRuneDef:
	return _content.runes.get_support_rune(rune_id)


func _loadout(runes: Array) -> StaffLoadout:
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	staff.support_slot_count = 3
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(
			StringName(runes[slot_index][0]), runes[slot_index][1]
		)
	var outcome := StaffLoadout.build(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(&"fireball", supports), _content
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


func _dungeon_stats(runes: Array) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[] as Array[AbilityUpgradeEffect],
		_content.dungeon.dungeon_config.upgrade_limits,
		_loadout(runes).effects
	)


func _volley(runes: Array) -> BossFireballVolley:
	var volley := BossFireballVolley.create(_fireball_config)
	volley.boost = BossFireballBoost.from_effects(
		_loadout(runes).effects, _content.dungeon.dungeon_config.upgrade_limits
	)
	return volley


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	return rng


## Läuft, bis kein Feuerball mehr fliegt und `extra_ms` vergangen sind; sammelt alle Treffer.
func _run_dungeon(
	shots: DungeonFireballShots, enemies: Array[TargetCandidate], extra_ms: float = 0.0
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var steps := 0
	var after_ms := 0.0
	while steps < MAX_STEPS and after_ms <= extra_ms:
		hits.append_array(shots.advance(STEP_MS, enemies, WORLD, MUZZLE).hits)
		steps += 1
		if shots.get_flights().is_empty():
			after_ms += STEP_MS
	assert_lt(steps, MAX_STEPS)
	return hits


func _run_arena(
	volley: BossFireballVolley, targets: Array[CombatTarget], extra_ms: float = 0.0
) -> Array[BossFireballVolleyStep.Event]:
	var events: Array[BossFireballVolleyStep.Event] = []
	var steps := 0
	var after_ms := 0.0
	while steps < MAX_STEPS and after_ms <= extra_ms:
		events.append_array(volley.advance_in(STEP_MS, AREA, targets).events)
		steps += 1
		if volley.get_flights().is_empty():
			after_ms += STEP_MS
	assert_lt(steps, MAX_STEPS)
	return events


func _hits_of(hits: Array[AbilityHit], enemy_id: String) -> Array[AbilityHit]:
	var found: Array[AbilityHit] = []
	for hit in hits:
		if hit.target_id == enemy_id:
			found.append(hit)
	return found


func _events_of(
	events: Array[BossFireballVolleyStep.Event], kind: BossFireballVolleyStep.Kind
) -> Array[BossFireballVolleyStep.Event]:
	var found: Array[BossFireballVolleyStep.Event] = []
	for event in events:
		if event.kind == kind:
			found.append(event)
	return found


func test_both_runes_work_only_with_projectiles() -> void:
	for rune_id: StringName in [&"pull", &"delayed_blast"]:
		assert_eq(_loadout([[rune_id, 1]]).get_active_runes().size(), 1, rune_id)


func test_in_the_dungeon_the_pull_draws_enemies_beside_the_path_toward_it() -> void:
	var effect := _rune(&"pull").get_effect(1) as ProjectilePullEffect
	var beside := TargetCandidate.create("beside", Vector2(600.0, 150.0 + 50.0), 10.0)
	var behind := TargetCandidate.create("behind", Vector2(100.0, 150.0 + 20.0), 10.0)
	var enemies: Array[TargetCandidate] = [beside, behind]
	var shots := DungeonFireballShots.create(_fireball_config)
	shots.launch_shot(_dungeon_stats([[&"pull", 1]]), 0.0, MUZZLE, _rng())

	var hits := _run_dungeon(shots, enemies)
	var pulls := _hits_of(hits, "beside")

	assert_gt(pulls.size(), 0, "er liegt im Umkreis neben der Bahn")
	var step_px := effect.pull_speed_px_per_s * STEP_MS / 1000.0
	for pull in pulls:
		assert_eq(pull.amount, 0.0, "der Zug macht keinen Schaden")
		assert_lt(pull.push.y, 0.0, "zur Bahn hin")
		assert_almost_eq(pull.push.x, 0.0, 0.0001, "quer zur Flugrichtung")
		assert_true(pull.push.length() <= step_px + 0.0001)
		assert_eq(pull.element, Element.Kind.NONE)
		assert_eq(pull.lifesteal_coefficient, 0.0)
		assert_true(pull.is_minor_tick)
	assert_true(_hits_of(hits, "behind").is_empty(), "hinter dem Geschoss zieht er nicht")


func test_in_the_dungeon_the_pull_costs_projectile_speed() -> void:
	var plain := DungeonFireballShots.create(_fireball_config)
	var pulled := DungeonFireballShots.create(_fireball_config)
	var plain_speed := (
		plain.launch_shot(_dungeon_stats([]), 0.0, MUZZLE, _rng())[0].velocity.length()
	)
	var pull_speed := (
		pulled.launch_shot(_dungeon_stats([[&"pull", 1]]), 0.0, MUZZLE, _rng())[0].velocity.length()
	)

	assert_almost_eq(pull_speed, plain_speed * 0.85, 0.01)


func test_without_the_pull_nobody_is_drawn() -> void:
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("beside", Vector2(600.0, 150.0 + 50.0), 10.0)
	]
	var shots := DungeonFireballShots.create(_fireball_config)
	shots.launch_shot(_dungeon_stats([]), 0.0, MUZZLE, _rng())

	assert_true(_run_dungeon(shots, enemies).is_empty())


func test_in_the_dungeon_a_delayed_blast_sticks_and_explodes_a_second_later() -> void:
	var effect := _rune(&"delayed_blast").get_effect(1) as DelayedBlastEffect
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("struck", Vector2(500.0, 150.0), 10.0),
		TargetCandidate.create("beside", Vector2(500.0, 150.0 + 60.0), 10.0),
		TargetCandidate.create("behind", Vector2(700.0, 150.0), 10.0),
		TargetCandidate.create("far", Vector2(500.0, 150.0 + 200.0), 10.0),
	]
	var shots := DungeonFireballShots.create(_fireball_config)
	var flight := shots.launch_shot(_dungeon_stats([[&"delayed_blast", 1]]), 0.0, MUZZLE, _rng())[0]
	var damage := flight.damage_roll.damage
	var hits: Array[AbilityHit] = []
	var steps := 0
	while not shots.get_flights().is_empty() and steps < MAX_STEPS:
		hits.append_array(shots.advance(STEP_MS, enemies, WORLD, MUZZLE).hits)
		steps += 1

	assert_true(hits.is_empty(), "kein sofortiger Treffer, kein Durchschlag")
	hits = _run_dungeon(shots, enemies, effect.delay_ms)

	var share := effect.damage_percent / 100.0
	assert_eq(_hits_of(hits, "struck").size(), 1)
	assert_almost_eq(_hits_of(hits, "struck")[0].amount, damage * share, 0.0001)
	assert_eq(_hits_of(hits, "beside").size(), 1, "im Umkreis der Explosion")
	assert_almost_eq(_hits_of(hits, "beside")[0].amount, damage * share, 0.0001)
	assert_true(_hits_of(hits, "behind").is_empty(), "der Feuerball endet im ersten Ziel")
	assert_true(_hits_of(hits, "far").is_empty())
	for hit in hits:
		assert_eq(hit.element, flight.element, "das Element des Geschosses")


func test_in_the_dungeon_the_charge_waits_for_its_delay() -> void:
	var effect := _rune(&"delayed_blast").get_effect(1) as DelayedBlastEffect
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("struck", Vector2(500.0, 150.0), 10.0)
	]
	var shots := DungeonFireballShots.create(_fireball_config)
	shots.launch_shot(_dungeon_stats([[&"delayed_blast", 1]]), 0.0, MUZZLE, _rng())
	var steps := 0
	while not shots.get_flights().is_empty() and steps < MAX_STEPS:
		shots.advance(STEP_MS, enemies, WORLD, MUZZLE)
		steps += 1

	assert_true(_run_dungeon(shots, enemies, effect.delay_ms - 2.0 * STEP_MS).is_empty())
	assert_eq(_run_dungeon(shots, enemies, 2.0 * STEP_MS).size(), 1)


func test_in_the_arena_the_pull_hits_a_boss_beside_the_path() -> void:
	var boss := CombatTarget.create(
		0, CircleHitbox.create(Vector2(600.0, 150.0 + 70.0), 20.0), CombatTarget.Kind.BOSS
	)
	var targets: Array[CombatTarget] = [boss]
	var stats := SpellCombatStats.create(100.0, 0.0, 2.0, 0.0)

	var plain := _volley([])
	plain.launch(MUZZLE, 0.0, stats, _rng())
	assert_true(_events_of(_run_arena(plain, targets), BossFireballVolleyStep.Kind.HIT).is_empty())

	var pulled := _volley([[&"pull", 1]])
	pulled.launch(MUZZLE, 0.0, stats, _rng())
	var hits := _events_of(_run_arena(pulled, targets), BossFireballVolleyStep.Kind.HIT)
	assert_eq(hits.size(), 1, "der Sog reicht 60 weiter")
	assert_almost_eq(hits[0].damage_roll.damage, 100.0, 0.0001)


func test_in_the_arena_the_pull_does_not_burst_early_in_front_of_a_boss() -> void:
	var boss := CombatTarget.create(
		0, CircleHitbox.create(Vector2(600.0, 150.0), 20.0), CombatTarget.Kind.BOSS
	)
	var targets: Array[CombatTarget] = [boss]
	var volley := _volley([[&"pull", 3]])
	volley.launch(MUZZLE, 0.0, SpellCombatStats.create(100.0, 0.0, 2.0, 0.0), _rng())

	var impacts := _events_of(_run_arena(volley, targets), BossFireballVolleyStep.Kind.IMPACT)

	assert_eq(impacts.size(), 1)
	assert_gt(impacts[0].position.x, 600.0 - 20.0 - 22.5 - 12.0, "am Boss, nicht davor in der Luft")


func test_in_the_arena_the_pull_does_not_reach_through_the_cage_wall() -> void:
	var cage := CombatTarget.create(9, CircleHitbox.create(MUZZLE, 120.0), CombatTarget.Kind.CAGE)
	var boss := CombatTarget.create(
		0,
		CircleHitbox.create(Vector2(MUZZLE.x + 100.0, MUZZLE.y + 70.0), 20.0),
		CombatTarget.Kind.BOSS
	)
	var targets: Array[CombatTarget] = [cage, boss]
	var volley := _volley([[&"pull", 3]])
	volley.launch(MUZZLE, 0.0, SpellCombatStats.create(100.0, 0.0, 2.0, 0.0), _rng())

	var hits := _events_of(_run_arena(volley, targets), BossFireballVolleyStep.Kind.HIT)

	assert_eq(hits.size(), 1)
	assert_eq(hits[0].target_id, 9, "die Käfigwand, nicht der Boss dahinter")


func test_in_the_arena_a_delayed_blast_counts_one_hit_on_the_boss_and_spills_onto_adds() -> void:
	var effect := _rune(&"delayed_blast").get_effect(2) as DelayedBlastEffect
	var targets: Array[CombatTarget] = [
		CombatTarget.create(
			0, CircleHitbox.create(Vector2(500.0, 150.0), 20.0), CombatTarget.Kind.BOSS
		),
		CombatTarget.create(
			4, CircleHitbox.create(Vector2(470.0, 210.0), 10.0), CombatTarget.Kind.ADD
		),
		CombatTarget.create(
			5, CircleHitbox.create(Vector2(500.0, 400.0), 10.0), CombatTarget.Kind.ADD
		),
	]
	var volley := _volley([[&"delayed_blast", 2]])
	volley.launch(MUZZLE, 0.0, SpellCombatStats.create(100.0, 0.0, 2.0, 0.0), _rng())

	var events := _run_arena(volley, targets, effect.delay_ms + 50.0)

	var damage := 100.0 * effect.damage_percent / 100.0
	var hits := _events_of(events, BossFireballVolleyStep.Kind.HIT)
	assert_eq(hits.size(), 1, "der Boss zählt die Explosion einmal")
	assert_eq(hits[0].target_id, 0)
	assert_almost_eq(hits[0].damage_roll.damage, damage, 0.0001)
	var spills := _events_of(events, BossFireballVolleyStep.Kind.EFFECT_HIT)
	assert_eq(spills.size(), 1)
	assert_eq(spills[0].target_id, 4)
	assert_almost_eq(spills[0].damage_roll.damage, damage, 0.0001)
	assert_eq(_events_of(events, BossFireballVolleyStep.Kind.MISS).size(), 0)
