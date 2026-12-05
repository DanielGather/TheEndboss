extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 6.3, Etappe 13): die Zusatzregeln der Runenwörter mit dem
# Feuerball, je im Dungeon (`DungeonFireballShots`, `DungeonTriggers`) und im Boss-Kampf
# (`BossFireballVolley`, `RuneWordCasting`): Sperrfeuer, Herzfeuer, Sonnenrad, Jägerinstinkt,
# Querschläger, Wintergrab. Die Runen stecken in einem Stab (`StaffLoadout`, derselbe Weg wie im
# Spiel); die umgekehrte Reihenfolge bildet kein Wort und dient als Vergleich. Erwartete Werte aus
# dem Wort-Katalog nachgerechnet. Warteschleifen haben eine Obergrenze.

const FIREBALL_CONFIG_PATH: String = "res://src/config/fireball_config.tres"
const STATUS_CONFIG_PATH: String = "res://src/config/combat/status_effect_config.tres"
const STEP_MS: float = 16.0
const MAX_STEPS: int = 2000
const AREA: Rect2 = Rect2(0.0, 0.0, 400.0, 300.0)
const MUZZLE: Vector2 = Vector2(200.0, 150.0)
const WIDE: Vector2 = Vector2(3000.0, 3000.0)

var _content: GameContent
var _fireball_config: FireballConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_fireball_config = load(FIREBALL_CONFIG_PATH) as FireballConfig


func _word(word_id: StringName) -> RuneWordDef:
	return _content.runes.words.get_word(word_id)


func _loadout(runes: Array[StringName]) -> StaffLoadout:
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	staff.support_slot_count = 3
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(runes[slot_index], 1)
	var outcome := StaffLoadout.build(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(&"fireball", supports), _content
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


## Die Runen des Worts, vorwärts (bildet es) oder rückwärts (bildet es nicht).
func _runes(word_id: StringName, forward: bool = true) -> Array[StringName]:
	var runes := _word(word_id).rune_ids.duplicate()
	if not forward:
		runes.reverse()
	return runes


func _dungeon_stats(word_id: StringName, forward: bool = true) -> EffectiveAbilityStats:
	var loadout := _loadout(_runes(word_id, forward))
	assert_eq(loadout.rune_words.size(), 1 if forward else 0, String(word_id))
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[] as Array[AbilityUpgradeEffect],
		_content.dungeon.dungeon_config.upgrade_limits,
		loadout.effects
	)


func _volley(word_id: StringName, forward: bool = true) -> BossFireballVolley:
	var volley := BossFireballVolley.create(_fireball_config)
	volley.boost = BossFireballBoost.from_effects(
		_loadout(_runes(word_id, forward)).effects, _content.dungeon.dungeon_config.upgrade_limits
	)
	return volley


func _arena_stats() -> SpellCombatStats:
	return SpellCombatStats.create(100.0, 0.0, 2.0, 0.0)


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	return rng


func _target(target_id: int, center: Vector2, kind := CombatTarget.Kind.ADD) -> CombatTarget:
	return CombatTarget.create(target_id, CircleHitbox.create(center, 20.0), kind)


func test_barrage_doubles_every_fifth_cast_in_the_dungeon() -> void:
	var stats := _dungeon_stats(&"barrage")
	var base := stats.projectiles.size()
	var triggers := DungeonTriggers.create(null, null)
	var counts: Array[int] = []
	for _cast in 10:
		counts.append(triggers.adapt_stats(stats).projectiles.size())
		triggers.on_cast()
	var single := base
	var double := base * 2
	assert_eq(
		counts, [single, single, single, single, double, single, single, single, single, double]
	)
	var doubled := triggers.adapt_stats(stats)
	assert_almost_eq(doubled.damage_per_hit, stats.damage_per_hit, 0.0001, "nur mehr Geschosse")


func test_barrage_doubles_every_fifth_cast_in_the_arena() -> void:
	var volley := _volley(&"barrage")
	var casting := RuneWordCasting.new()
	var base := volley.boost.projectile_plans.size()
	var counts: Array[int] = []
	for _cast in 5:
		var stats := casting.adapt_combat_stats(_arena_stats(), volley.boost.rune_words, 1.0)
		counts.append(volley.launch(MUZZLE, 0.0, stats, _rng()).size())
		casting.count_cast()
	assert_eq(counts, [base, base, base, base, base * 2])


func test_heart_fire_hits_harder_above_ninety_percent_life_and_costs_life() -> void:
	var effect := _word(&"heart_fire").get_effect(1) as HeartFireWordEffect
	var factor := 1.0 + effect.damage_bonus_percent / 100.0
	var stats := _dungeon_stats(&"heart_fire")
	var triggers := DungeonTriggers.create(null, null)
	var full := triggers.adapt_stats(stats, 1.0).damage_per_hit
	assert_almost_eq(full, stats.damage_per_hit * factor, 0.0001)
	assert_almost_eq(triggers.adapt_stats(stats, 0.9).damage_per_hit, full, 0.0001, "ab 90 %")
	assert_almost_eq(triggers.adapt_stats(stats, 0.89).damage_per_hit, stats.damage_per_hit, 0.0001)

	var plain := _dungeon_stats(&"heart_fire", false)
	var cost := stats.corruption_shape.cast_life_cost_share
	var plain_cost := (
		plain.corruption_shape.cast_life_cost_share if plain.corruption_shape != null else 0.0
	)
	assert_almost_eq(cost - plain_cost, effect.cast_life_cost_percent / 100.0, 0.0001)

	var volley := _volley(&"heart_fire")
	var casting := RuneWordCasting.new()
	var words := volley.boost.rune_words
	assert_almost_eq(
		casting.adapt_combat_stats(_arena_stats(), words, 0.95).damage, 100.0 * factor, 0.0001
	)
	assert_almost_eq(casting.adapt_combat_stats(_arena_stats(), words, 0.5).damage, 100.0, 0.0001)
	var arena_cost := volley.boost.corruption_shape.cast_life_cost_share
	assert_almost_eq(arena_cost - plain_cost, effect.cast_life_cost_percent / 100.0, 0.0001)


func test_heart_fire_cost_is_paid_from_life() -> void:
	var stats := _dungeon_stats(&"heart_fire")
	var vitals := PlayerVitals.create(200.0)
	assert_true(CorruptionCast.pay_cost(stats.corruption_shape, vitals))
	assert_lt(vitals.hp, 200.0)


func test_sun_wheel_ring_projectiles_spiral_and_pierce_more_in_the_dungeon() -> void:
	var effect := _word(&"sun_wheel").get_effect(1) as SunWheelWordEffect
	var stats := _dungeon_stats(&"sun_wheel")
	var shots := DungeonFireballShots.create(_fireball_config)
	var flights := shots.launch_shot(stats, 0.0, MUZZLE, _rng())
	var plain_flights := DungeonFireballShots.create(_fireball_config).launch_shot(
		_dungeon_stats(&"sun_wheel", false), 0.0, MUZZLE, _rng()
	)
	assert_eq(flights[0].spiral_origin, Vector2.INF, "der Hauptschuss fliegt gerade")
	var rings := flights.filter(func(f: FireballFlight) -> bool: return f.spiral_origin == MUZZLE)
	assert_gt(rings.size(), 0)
	var ring := rings[0] as FireballFlight
	var plain_pierce := plain_flights[flights.find(ring)].pierce_hits_remaining
	assert_eq(ring.pierce_hits_remaining, plain_pierce + effect.extra_pierce)
	for _step in 3:
		shots.advance(STEP_MS, [] as Array[TargetCandidate], WIDE, MUZZLE)
	RuneWordShots.steer(ring)
	var outward := ring.position - MUZZLE
	assert_almost_eq(
		absf(outward.angle_to(ring.velocity)), deg_to_rad(effect.spiral_angle_deg), 0.0001
	)


func test_a_spiral_ends_on_the_way_back_on_a_bounce_and_on_a_new_target() -> void:
	var words := RuneWordShape.new()
	words.set_sun_wheel(55.0, 2)
	words.set_hunt(10.0)
	var flight := FireballFlight.launch(MUZZLE, 0.0, 100.0, DamageRoll.create(10.0, false))
	flight.rune_words = words
	RuneWordShots.start_spiral(flight, MUZZLE)
	flight.position = MUZZLE + Vector2(50.0, 0.0)
	flight.is_returning = true
	var velocity := flight.velocity
	RuneWordShots.steer(flight)
	assert_eq(flight.velocity, velocity, "auf dem Rückweg zur Figur, keine Spirale")
	flight.is_returning = false
	RuneWordShots.split_on_bounce(flight)
	assert_eq(flight.spiral_origin, Vector2.INF, "nach dem Abprallen vorbei")
	RuneWordShots.start_spiral(flight, MUZZLE)
	var enemies: Array[TargetCandidate] = [TargetCandidate.create("x", MUZZLE + Vector2(50, 90))]
	RuneWordShots.hunt_in_crowd(flight, enemies)
	assert_eq(flight.spiral_origin, Vector2.INF, "nach einem neuen Ziel vorbei")


func test_sun_wheel_ring_projectiles_spiral_in_the_arena() -> void:
	var effect := _word(&"sun_wheel").get_effect(1) as SunWheelWordEffect
	var volley := _volley(&"sun_wheel")
	var flights := volley.launch(MUZZLE, 0.0, _arena_stats(), _rng())
	var plain := _volley(&"sun_wheel", false).launch(MUZZLE, 0.0, _arena_stats(), _rng())
	assert_eq(flights[0].spiral_origin, Vector2.INF)
	var ring := flights[flights.size() - 1]
	assert_eq(ring.spiral_origin, MUZZLE)
	assert_eq(
		ring.pierce_hits_remaining,
		plain[plain.size() - 1].pierce_hits_remaining + effect.extra_pierce
	)
	var start_velocity := ring.velocity
	for _step in 3:
		volley.advance_in(STEP_MS, Rect2(Vector2.ZERO, WIDE), [] as Array[CombatTarget])
	assert_gt(absf(start_velocity.angle_to(ring.velocity)), deg_to_rad(30.0), "dreht ab")


func test_hunter_turns_to_a_new_target_after_a_pierce_and_hits_harder_in_the_dungeon() -> void:
	var effect := _word(&"hunter").get_effect(1) as HunterWordEffect
	for forward: bool in [true, false]:
		var shots := DungeonFireballShots.create(_fireball_config)
		var flight := (
			shots
			. launch_shot(_dungeon_stats(&"hunter", forward), 0.0, Vector2(500.0, 500.0), _rng())[0]
		)
		var start_damage := flight.damage_roll.damage
		var second := Vector2(650.0, 800.0)
		var enemies: Array[TargetCandidate] = [
			TargetCandidate.create("a", Vector2(600.0, 500.0), 10.0),
			TargetCandidate.create("b", second, 10.0),
		]
		var steps := 0
		var has_hit_a := false
		while not has_hit_a and steps < MAX_STEPS:
			var step := shots.advance(STEP_MS, enemies, WIDE, Vector2(500.0, 500.0))
			has_hit_a = step.hits.any(func(hit: AbilityHit) -> bool: return hit.target_id == "a")
			steps += 1
		assert_true(has_hit_a)
		if not forward:
			assert_almost_eq(flight.damage_roll.damage, start_damage, 0.0001, "ohne Wort gleich")
			continue
		var factor := 1.0 + effect.damage_percent_per_pierce / 100.0
		assert_almost_eq(flight.damage_roll.damage, start_damage * factor, 0.0001)
		var wanted := (second - flight.position).angle()
		assert_almost_eq(flight.velocity.angle(), wanted, 0.0001, "dreht zum nächsten Gegner")


func test_hunter_turns_to_a_new_target_after_a_pierce_in_the_arena() -> void:
	var effect := _word(&"hunter").get_effect(1) as HunterWordEffect
	var volley := _volley(&"hunter")
	var flight := volley.launch(Vector2(500.0, 500.0), 0.0, _arena_stats(), _rng())[0]
	var start_damage := flight.damage_roll.damage
	var second := Vector2(650.0, 800.0)
	var targets: Array[CombatTarget] = [
		_target(1, Vector2(600.0, 500.0)),
		_target(2, second),
		_target(3, Vector2(560.0, 700.0), CombatTarget.Kind.SEAL),
	]
	var steps := 0
	var has_hit := false
	while not has_hit and steps < MAX_STEPS:
		var step := volley.advance_in(STEP_MS, Rect2(Vector2.ZERO, WIDE), targets)
		has_hit = step.events.any(
			func(event: BossFireballVolleyStep.Event) -> bool:
				return event.kind == BossFireballVolleyStep.Kind.HIT
		)
		steps += 1
	assert_true(has_hit)
	var factor := 1.0 + effect.damage_percent_per_pierce / 100.0
	assert_almost_eq(flight.damage_roll.damage, start_damage * factor, 0.0001)
	var wanted := (second - flight.position).angle()
	assert_almost_eq(flight.velocity.angle(), wanted, 0.0001, "nie zum Siegel")


func test_hunter_bonus_adds_up_per_pierce() -> void:
	var words := RuneWordShape.new()
	words.set_hunt(10.0)
	var flight := FireballFlight.launch(Vector2.ZERO, 0.0, 100.0, DamageRoll.create(50.0, true))
	flight.rune_words = words
	var enemies: Array[TargetCandidate] = []
	RuneWordShots.hunt_in_crowd(flight, enemies)
	RuneWordShots.hunt_in_crowd(flight, enemies)
	assert_almost_eq(flight.damage_roll.damage, 50.0 * 1.2, 0.0001, "+10 % je Durchschlag")
	assert_true(flight.damage_roll.is_crit)


func test_ricochet_split_splits_each_projectile_once_in_the_dungeon() -> void:
	var counts: Array[int] = []
	for forward: bool in [true, false]:
		var shots := DungeonFireballShots.create(_fireball_config)
		var launched := shots.launch_shot(
			_dungeon_stats(&"ricochet_split", forward), 0.0, MUZZLE, _rng()
		)
		var parts := 0
		var steps := 0
		while not shots.get_flights().is_empty() and steps < MAX_STEPS:
			parts += (
				shots
				. advance(STEP_MS, [] as Array[TargetCandidate], AREA.size, MUZZLE)
				. launched_flights
				. size()
			)
			steps += 1
		assert_lt(steps, MAX_STEPS)
		counts.append(parts)
		if forward:
			assert_eq(parts, launched.size(), "jedes Geschoss teilt sich beim ersten Abprallen")
	assert_eq(counts[1], 0, "ohne Wort keine Teile")


func test_ricochet_split_splits_each_projectile_once_in_the_arena() -> void:
	var volley := _volley(&"ricochet_split")
	var launched := volley.launch(MUZZLE, 0.0, _arena_stats(), _rng())
	var parts: Array[FireballFlight] = []
	var steps := 0
	while not volley.get_flights().is_empty() and steps < MAX_STEPS:
		parts.append_array(
			volley.advance_in(STEP_MS, AREA, [] as Array[CombatTarget]).released_flights
		)
		steps += 1
	assert_lt(steps, MAX_STEPS)
	assert_eq(parts.size(), launched.size())
	var spread := deg_to_rad(
		(_word(&"ricochet_split").get_effect(1) as SplitBounceWordEffect).spread_deg
	)
	assert_ne(parts[0].velocity.angle(), launched[0].velocity.angle(), "gefächert")
	assert_gt(spread, 0.0)


func test_split_parts_are_no_misses_of_their_own_in_the_arena() -> void:
	var volley := _volley(&"ricochet_split")
	var launched := volley.launch(MUZZLE, 0.0, _arena_stats(), _rng())
	var misses := 0
	var parts := 0
	var steps := 0
	while not volley.get_flights().is_empty() and steps < MAX_STEPS:
		var step := volley.advance_in(STEP_MS, AREA, [] as Array[CombatTarget])
		parts += step.released_flights.size()
		for event in step.events:
			if event.kind == BossFireballVolleyStep.Kind.MISS:
				misses += 1
		steps += 1
	assert_lt(steps, MAX_STEPS)
	assert_gt(parts, 0)
	assert_eq(misses, launched.size(), "nur das ursprüngliche Geschoss ist ein Fehlschuss")


func test_split_parts_are_no_misses_of_their_own_in_the_dungeon() -> void:
	var shots := DungeonFireballShots.create(_fireball_config)
	var launched := shots.launch_shot(_dungeon_stats(&"ricochet_split"), 0.0, MUZZLE, _rng())
	var parts := 0
	var steps := 0
	while not shots.get_flights().is_empty() and steps < MAX_STEPS:
		parts += (
			shots
			. advance(STEP_MS, [] as Array[TargetCandidate], AREA.size, MUZZLE)
			. launched_flights
			. size()
		)
		steps += 1
	assert_lt(steps, MAX_STEPS)
	assert_gt(parts, 0)
	assert_eq(shots.take_miss_count(), launched.size())


func test_split_parts_carry_everything_of_the_projectile() -> void:
	var words := RuneWordShape.new()
	words.set_split_bounce(2, 30.0)
	var flight := FireballFlight.launch(Vector2.ZERO, 0.0, 100.0, DamageRoll.create(40.0, false))
	flight.rune_words = words
	flight.pierce_hits_remaining = 2
	flight.element = Element.Kind.FROST
	flight.register_strike(7)
	var parts := RuneWordShots.split_on_bounce(flight)
	assert_eq(parts.size(), 2)
	for part in parts:
		assert_eq(part.pierce_hits_remaining, 2)
		assert_eq(part.element, Element.Kind.FROST)
		assert_almost_eq(part.damage_roll.damage, 40.0, 0.0001)
		assert_true(part.has_struck("7"))
	parts[0].register_strike(8)
	assert_false(flight.has_struck("8"), "eigene Liste der Getroffenen")
	assert_almost_eq(flight.velocity.angle(), deg_to_rad(-30.0), 0.0001)
	assert_almost_eq(parts[1].velocity.angle(), deg_to_rad(30.0), 0.0001)
	assert_true(RuneWordShots.split_on_bounce(flight).is_empty(), "nur einmal")
	assert_true(RuneWordShots.split_on_bounce(parts[0]).is_empty(), "Teile teilen sich nicht")


func test_winter_grave_explosion_fills_chill_in_the_dungeon() -> void:
	var effect := _word(&"winter_grave").get_effect(1) as WinterGraveWordEffect
	var stats := _dungeon_stats(&"winter_grave")
	assert_eq(stats.element, Element.Kind.FROST)
	var shots := DungeonFireballShots.create(_fireball_config)
	shots.launch_shot(stats, 0.0, Vector2(500.0, 500.0), _rng())
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("a", Vector2(600.0, 500.0), 10.0),
		TargetCandidate.create("b", Vector2(600.0, 530.0), 10.0),
	]
	var hits: Array[AbilityHit] = []
	var steps := 0
	while hits.is_empty() and steps < MAX_STEPS:
		hits = shots.advance(STEP_MS, enemies, WIDE, Vector2(500.0, 500.0)).hits
		steps += 1
	assert_eq(hits.size(), 2, "Treffer und Explosion")
	var status_config := load(STATUS_CONFIG_PATH) as StatusEffectConfig
	for hit in hits:
		assert_almost_eq(hit.chill_fill, effect.chill_points, 0.0001)
		var status := StatusParams.for_hit(status_config, hit)
		var chill := EnemyChill.new()
		chill.add(status, 0.0, 1000.0, false)
		assert_almost_eq(chill.chill, effect.chill_points, 0.0001, "fest dazu")

	var plain := DungeonFireballShots.create(_fireball_config)
	plain.launch_shot(_dungeon_stats(&"winter_grave", false), 0.0, Vector2(500.0, 500.0), _rng())
	var plain_hits: Array[AbilityHit] = []
	steps = 0
	while plain_hits.is_empty() and steps < MAX_STEPS:
		plain_hits = plain.advance(STEP_MS, enemies, WIDE, Vector2(500.0, 500.0)).hits
		steps += 1
	for hit in plain_hits:
		assert_eq(hit.chill_fill, 0.0)


func test_winter_grave_explosion_fills_the_frost_gauge_in_the_arena() -> void:
	var effect := _word(&"winter_grave").get_effect(1) as WinterGraveWordEffect
	var volley := _volley(&"winter_grave")
	volley.launch(Vector2(500.0, 500.0), 0.0, _arena_stats(), _rng())
	var targets: Array[CombatTarget] = [_target(1, Vector2(600.0, 500.0))]
	var events: Array[BossFireballVolleyStep.Event] = []
	var steps := 0
	while events.is_empty() and steps < MAX_STEPS:
		for event in volley.advance_in(STEP_MS, Rect2(Vector2.ZERO, WIDE), targets).events:
			if event.damage_roll != null:
				events.append(event)
		steps += 1
	var blasts := events.filter(
		func(event: BossFireballVolleyStep.Event) -> bool:
			return event.kind == BossFireballVolleyStep.Kind.EFFECT_HIT
	)
	assert_eq(blasts.size(), 1)
	var blast_roll := (blasts[0] as BossFireballVolleyStep.Event).damage_roll
	assert_almost_eq(blast_roll.chill_fill, effect.boss_frost_points, 0.0001)
	assert_almost_eq(blast_roll.with_damage(1.0).chill_fill, effect.boss_frost_points, 0.0001)

	var conditions := BossConditions.create(load(STATUS_CONFIG_PATH) as StatusEffectConfig)
	conditions.apply(1, Element.Kind.FROST, 0.0, 0.001, 1000000.0, 1.0, 1.0, blast_roll.chill_fill)
	assert_almost_eq(
		conditions.get_target(1).frost.frost, effect.boss_frost_points, 0.01, "fest dazu"
	)
