extends GutTest

# Seuchen-Ghul (Wunsch von Daniel vom 29.11.2026): Der Schleimklumpen fliegt im Bogen in
# `glob_flight_ms` zu seinem Ziel. Steht die Figur dort, trifft er (Volltreffer). Wo er landet,
# entsteht eine Giftpfütze für `puddle_duration_ms`; wer darin steht (Kreise berühren sich), nimmt
# alle `puddle_tick_ms` seinen Anteil des Schadens pro Sekunde. Überlappende Pfützen addieren sich.
# Testwerte: Klumpen 15, Flug 700 ms, Bogen 120; Pfütze Radius 90, 2000 ms, 16 pro Sekunde in
# Takten von 250 ms (je 4).

var _def: SpitterEnemyDef
var _field: SlimeField


func before_each() -> void:
	_def = EnemyFixture.build_spitter()
	_field = SlimeField.new()


func _hitbox(center: Vector2) -> CircleHitbox:
	return CircleHitbox.create(center, 10.0)


func _spit(target: Vector2) -> SlimeGlob:
	var glob := SlimeGlob.launch(Vector2.ZERO, target, _def)
	_field.add_glob(glob)
	return glob


func _advance(total_ms: float, player: Vector2) -> float:
	var damage := 0.0
	var elapsed := 0.0
	while elapsed < total_ms - 0.001:
		damage += _field.advance(50.0, _hitbox(player), null)
		elapsed += 50.0
	return damage


func test_the_glob_flies_in_an_arc_to_its_target() -> void:
	var glob := _spit(Vector2(400.0, 0.0))

	_field.advance(350.0, _hitbox(Vector2(999.0, 999.0)), null)

	assert_almost_eq(glob.get_ground_position(), Vector2(200.0, 0.0), Vector2.ONE * 0.01)
	assert_almost_eq(glob.get_height(), 120.0, 0.01, "Scheitel in der Mitte")
	assert_eq(_field.get_puddles().size(), 0)


func test_a_direct_hit_hurts_and_leaves_a_puddle() -> void:
	_spit(Vector2(400.0, 0.0))

	var damage := _advance(700.0, Vector2(400.0, 0.0))

	assert_eq(damage, 15.0, "nur der Volltreffer, die Pfütze tickt erst nach 250 ms")
	assert_eq(_field.get_globs().size(), 0)
	assert_eq(_field.get_puddles().size(), 1)
	assert_eq(_field.get_puddles()[0].center, Vector2(400.0, 0.0))


func test_a_miss_does_no_damage_but_still_leaves_a_puddle() -> void:
	_spit(Vector2(400.0, 0.0))

	assert_eq(_advance(700.0, Vector2(400.0, 200.0)), 0.0)
	assert_eq(_field.get_puddles().size(), 1)


func test_standing_in_the_puddle_hurts_every_tick() -> void:
	_spit(Vector2(400.0, 0.0))
	_advance(700.0, Vector2(0.0, 500.0))

	assert_almost_eq(_advance(1000.0, Vector2(470.0, 0.0)), 16.0, 0.001, "4 Takte zu je 4")
	assert_eq(_advance(500.0, Vector2(600.0, 0.0)), 0.0, "außerhalb")


func test_overlapping_puddles_add_up() -> void:
	_spit(Vector2(400.0, 0.0))
	_spit(Vector2(420.0, 0.0))
	_advance(700.0, Vector2(0.0, 500.0))

	assert_almost_eq(_advance(1000.0, Vector2(410.0, 0.0)), 32.0, 0.001)


func test_the_puddle_disappears_after_its_duration() -> void:
	_spit(Vector2(400.0, 0.0))
	_advance(700.0, Vector2(0.0, 500.0))

	assert_almost_eq(_advance(2000.0, Vector2(400.0, 0.0)), 32.0, 0.001, "8 Takte in 2 s")
	assert_eq(_field.get_puddles().size(), 0)


func test_the_hit_filter_decides_per_mechanic() -> void:
	_spit(Vector2(400.0, 0.0))
	var dodge_all := DodgeEverythingFilter.new()

	var damage := 0.0
	for step in 40:
		damage += _field.advance(50.0, _hitbox(Vector2(400.0, 0.0)), dodge_all)

	assert_eq(damage, 0.0)
	assert_eq(
		dodge_all.mechanics,
		(
			[CombatMechanic.Kind.SLIME_GLOB, CombatMechanic.Kind.SLIME_PUDDLE]
			as Array[CombatMechanic.Kind]
		)
	)


func test_the_horde_keeps_the_globs_and_puddles_of_its_spitters() -> void:
	var horde := EnemyHorde.new()
	var rng := RandomNumberGenerator.new()
	var spitter := horde.spawn(_def, Vector2(500.0, 500.0), rng)
	spitter.has_entered_world = true
	var config := DungeonConfigFixture.build_config()
	var player := CircleHitbox.create(Vector2(800.0, 500.0), 10.0)

	var damage := 0.0
	for step in 100:
		damage += horde.update(50.0, player, config, rng).damage_to_player

	assert_eq(horde.get_slime_field().get_puddles().size(), 1, "nach 3,5 s gespuckt, gelandet")
	assert_gt(damage, 0.0)


class DodgeEverythingFilter:
	extends PlayerHitFilter
	var mechanics: Array[CombatMechanic.Kind] = []

	func filter(mechanic: CombatMechanic.Kind, _damage: float) -> float:
		if not mechanics.has(mechanic):
			mechanics.append(mechanic)
		return 0.0
