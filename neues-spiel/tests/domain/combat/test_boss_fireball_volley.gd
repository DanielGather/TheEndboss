extends GutTest

# Neu (PRD Balancing-Simulation 1): Die Feuerbälle des Boss-Kampfs laufen ohne Node
# (`BossFireballVolley`, aus `FireballWeapon` gezogen), damit Arena und Simulation dieselbe Logik
# nutzen. Echte Config: Tempo 700, Trefferradius 22,5, Basis-Abklingzeit 0,5 s.

const ARENA: Vector2 = Vector2(1800.0, 1013.0)
const FRAME_MS: float = 16.0

var _volley: BossFireballVolley
var _rng: RandomNumberGenerator


func before_each() -> void:
	_volley = BossFireballVolley.create(load("res://src/config/fireball_config.tres"))
	_rng = RandomNumberGenerator.new()
	_rng.seed = 1


func _target(target_id: int, center: Vector2) -> CombatTarget:
	return CombatTarget.create(target_id, CircleHitbox.create(center, 10.0), CombatTarget.Kind.BOSS)


func _run(targets: Array[CombatTarget], frames: int = 200) -> Array[BossFireballVolleyStep.Event]:
	var events: Array[BossFireballVolleyStep.Event] = []
	for frame in frames:
		events.append_array(_volley.advance(FRAME_MS, ARENA, targets).events)
		if _volley.get_flights().is_empty():
			break
	return events


func _kinds(events: Array[BossFireballVolleyStep.Event]) -> Array[BossFireballVolleyStep.Kind]:
	var kinds: Array[BossFireballVolleyStep.Kind] = []
	for event in events:
		kinds.append(event.kind)
	return kinds


func test_a_fireball_hits_the_target_on_its_way_with_its_roll() -> void:
	var stats := FireballCombatStats.create(10.0, 0.0, 2.0, 0.0)
	_volley.launch(Vector2(300.0, 400.0), 0.0, stats, _rng)

	var events := _run([_target(7, Vector2(500.0, 400.0))] as Array[CombatTarget])

	assert_eq(
		_kinds(events),
		(
			[BossFireballVolleyStep.Kind.IMPACT, BossFireballVolleyStep.Kind.HIT]
			as Array[BossFireballVolleyStep.Kind]
		)
	)
	assert_eq(events[1].target_id, 7)
	assert_eq(events[1].damage_roll.damage, 10.0)
	assert_true(_volley.get_flights().is_empty())


func test_a_fireball_that_leaves_the_arena_is_a_miss() -> void:
	_volley.launch(Vector2(300.0, 400.0), PI, FireballCombatStats.create(10.0, 0.0, 2.0, 0.0), _rng)

	var events := _run([_target(7, Vector2(500.0, 400.0))] as Array[CombatTarget])

	assert_eq(
		_kinds(events),
		(
			[BossFireballVolleyStep.Kind.IMPACT, BossFireballVolleyStep.Kind.MISS]
			as Array[BossFireballVolleyStep.Kind]
		)
	)


func test_a_piercing_fireball_hits_two_targets_in_line() -> void:
	var piercing := PiercingEffect.new()
	piercing.additional_hits = 1
	_volley.boost = BossFireballBoost.from_effects([piercing] as Array[AbilityUpgradeEffect])
	_volley.launch(
		Vector2(300.0, 400.0), 0.0, FireballCombatStats.create(10.0, 0.0, 2.0, 0.0), _rng
	)

	var events := _run(
		(
			[_target(1, Vector2(500.0, 400.0)), _target(2, Vector2(700.0, 400.0))]
			as Array[CombatTarget]
		)
	)

	var hit_ids: Array[int] = []
	for event in events:
		if event.kind == BossFireballVolleyStep.Kind.HIT:
			hit_ids.append(event.target_id)
	assert_eq(hit_ids, [1, 2] as Array[int])


func test_a_piercing_fireball_that_hit_its_target_is_no_miss_when_it_leaves() -> void:
	# Fehler (gefunden in Etappe 9 des PRDs Stäbe/Runen/Passivbaum): Ein Geschoss, das den Boss
	# durchschlägt und danach die Arena verlässt, zählte als Fehlschuss. Der Warlock heilt sich
	# bei jedem Fehlschuss und war mit der Rune Durchbohren nicht zu besiegen.
	_volley.boost.pierce_hits = 1
	_volley.launch(
		Vector2(300.0, 400.0), 0.0, FireballCombatStats.create(10.0, 0.0, 2.0, 0.0), _rng
	)

	var events := _run([_target(7, Vector2(500.0, 400.0))] as Array[CombatTarget])

	var kinds := _kinds(events)
	assert_true(kinds.has(BossFireballVolleyStep.Kind.HIT))
	assert_false(kinds.has(BossFireballVolleyStep.Kind.MISS), "getroffen ist getroffen")
	assert_true(_volley.get_flights().is_empty(), "er hat die Arena verlassen")


func test_a_piercing_fireball_that_hits_nothing_is_still_a_miss() -> void:
	_volley.boost.pierce_hits = 1
	_volley.launch(Vector2(300.0, 400.0), PI, FireballCombatStats.create(10.0, 0.0, 2.0, 0.0), _rng)

	var events := _run([_target(7, Vector2(500.0, 400.0))] as Array[CombatTarget])

	assert_true(_kinds(events).has(BossFireballVolleyStep.Kind.MISS))


func test_the_cooldown_follows_the_cooldown_reduction() -> void:
	assert_true(_volley.can_throw())

	_volley.start_cooldown(0.0)

	assert_false(_volley.can_throw())
	for frame in 32:
		_volley.advance(FRAME_MS, ARENA, [] as Array[CombatTarget])
	assert_true(_volley.can_throw(), "nach 512 ms ist die Abklingzeit von 500 ms vorbei")
