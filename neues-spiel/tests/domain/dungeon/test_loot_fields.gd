extends GutTest

# Neu (die Referenz hat keine Tests zu ExpOrbController.ts und ItemDropController.ts): Spawn
# (Landepunkt im Umkreis `landing_spread_px`, zufällige Phase des Schwebens), Pop-Sprung, Schweben,
# Magnet ab dem Aufnahmeradius (gemessen an der Ruheposition), Gutschrift erst beim Erreichen,
# Zusammenfassen über `max_alive`. Werte: `LootMotionConfig` mit den Werten der Referenz (Pop 300
# ms, Bogen 20, Streuung 24; Schweben 2 / 900 ms; Magnet 1400, 900, 12; Schrumpfen 0,8); Aufnahme
# 40.

const PLAYER: Vector2 = Vector2(1000.0, 1000.0)

var _orb_config: ExpOrbLootConfig
var _drop_config: ItemDropLootConfig


func before_each() -> void:
	_orb_config = ExpOrbLootConfig.new()
	_orb_config.motion = LootMotionConfig.new()
	_drop_config = ItemDropLootConfig.new()
	_drop_config.motion = LootMotionConfig.new()


func _seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_an_orb_lands_within_the_spread_and_pops_there() -> void:
	var twin := _seeded(5)
	var expected_rest := Vector2(
		100.0 + (twin.randf() * 2.0 - 1.0) * 24.0, 200.0 + (twin.randf() * 2.0 - 1.0) * 24.0
	)
	var expected_phase := twin.randf() * TAU
	var field := ExpOrbField.new()

	field.spawn(Vector2(100.0, 200.0), 12, _orb_config, _seeded(5))

	var orb := field.get_orbs()[0]
	assert_eq(orb.xp_reward, 12)
	assert_eq(orb.pickup.get_display_position(), Vector2(100.0, 200.0))
	assert_almost_eq(orb.pickup.rest_position.x, expected_rest.x, 0.001)
	assert_almost_eq(orb.pickup.rest_position.y, expected_rest.y, 0.001)
	assert_almost_eq(orb.pickup.bob_phase, expected_phase, 0.0001, "dritter Wurf")


func test_an_orb_without_xp_is_not_spawned() -> void:
	var field := ExpOrbField.new()
	field.spawn(Vector2.ZERO, 0, _orb_config, _seeded(1))

	assert_eq(field.get_orbs().size(), 0)


func test_after_the_pop_the_orb_rests_and_bobs_far_from_the_player() -> void:
	var field := ExpOrbField.new()
	field.spawn(Vector2(100.0, 200.0), 12, _orb_config, _seeded(5))
	var orb := field.get_orbs()[0]

	field.advance(300.0, PLAYER, _orb_config)
	assert_eq(orb.pickup.state, LootPickup.State.IDLE)
	assert_eq(orb.pickup.get_display_position(), orb.pickup.rest_position, "Ende des Sprungs")
	field.advance(225.0, PLAYER, _orb_config)

	var offset := orb.pickup.get_display_position().y - orb.pickup.rest_position.y
	assert_almost_eq(offset, sin(0.25 * TAU + orb.pickup.bob_phase) * 2.0, 0.001)


func test_inside_the_pickup_radius_the_orb_is_pulled_and_counts_only_when_it_arrives() -> void:
	var field := ExpOrbField.new()
	field.spawn(PLAYER + Vector2(30.0, 0.0), 12, _orb_config, _seeded(5))
	field.advance(300.0, PLAYER, _orb_config)

	assert_eq(field.advance(16.0, PLAYER, _orb_config), 0, "Magnet beginnt")
	assert_eq(field.get_orbs()[0].pickup.state, LootPickup.State.MAGNET)
	var collected := 0
	for frame in 60:
		collected += field.advance(16.0, PLAYER, _orb_config)
	assert_eq(collected, 12)
	assert_eq(field.get_orbs().size(), 0)


func test_the_pickup_radius_is_measured_from_the_rest_position() -> void:
	# Aufnahmeradius 40 um die Ruheposition (nicht um das schwebende Bild).
	var near := ExpOrbField.new()
	near.spawn(Vector2.ZERO, 12, _orb_config, _seeded(5))
	near.advance(300.0, PLAYER, _orb_config)
	var rest := near.get_orbs()[0].pickup.rest_position
	near.advance(16.0, rest + Vector2(39.9, 0.0), _orb_config)

	var far := ExpOrbField.new()
	far.spawn(Vector2.ZERO, 12, _orb_config, _seeded(5))
	far.advance(300.0, PLAYER, _orb_config)
	far.advance(16.0, rest + Vector2(40.1, 0.0), _orb_config)

	assert_eq(near.get_orbs()[0].pickup.state, LootPickup.State.MAGNET)
	assert_eq(far.get_orbs()[0].pickup.state, LootPickup.State.IDLE)


func test_an_orb_outside_the_pickup_radius_stays() -> void:
	var field := ExpOrbField.new()
	field.spawn(PLAYER + Vector2(200.0, 0.0), 12, _orb_config, _seeded(5))
	field.advance(300.0, PLAYER, _orb_config)

	for frame in 30:
		assert_eq(field.advance(16.0, PLAYER, _orb_config), 0)
	assert_eq(field.get_orbs()[0].pickup.state, LootPickup.State.IDLE)


# Abweichung von der Referenz (NOTES.md): Über `max_alive` schluckt der neue Orb die EXP des
# ältesten, statt seine EXP in den zuletzt gespawnten zu legen. Auf der unendlichen Karte des
# Friedhofs lagen sonst alle Orbs weit hinten, und jede neue EXP verschwand in einem davon.
func test_no_xp_is_lost_over_the_maximum() -> void:
	_orb_config.max_alive = 5
	var field := ExpOrbField.new()
	var rng := _seeded(3)
	var total_spawned := 0
	for index in 50:
		total_spawned += 10 + index
		field.spawn(Vector2(index * 100.0, 0.0), 10 + index, _orb_config, rng)

	assert_eq(field.get_orbs().size(), 5)
	var total_held := 0
	for orb in field.get_orbs():
		total_held += orb.xp_reward
	assert_eq(total_held, total_spawned)


func test_a_new_orb_over_the_maximum_takes_the_xp_of_the_oldest_one() -> void:
	_orb_config.max_alive = 2
	var field := ExpOrbField.new()
	var rng := _seeded(1)
	field.spawn(Vector2.ZERO, 5, _orb_config, rng)
	field.spawn(Vector2.ZERO, 7, _orb_config, rng)

	field.spawn(Vector2(5000.0, 0.0), 11, _orb_config, rng)

	var orbs := field.get_orbs()
	assert_eq(orbs.size(), 2)
	assert_eq(orbs[0].xp_reward, 7)
	assert_eq(orbs[1].xp_reward, 16, "neue EXP plus die des ältesten")
	assert_lt(
		orbs[1].pickup.rest_position.distance_to(Vector2(5000.0, 0.0)),
		_orb_config.motion.landing_spread_px + 0.01,
		"am Ort des neuen Todes"
	)


func test_the_orb_shrinks_on_its_last_pixels() -> void:
	var field := ExpOrbField.new()
	field.spawn(PLAYER + Vector2(30.0, 0.0), 12, _orb_config, _seeded(5))
	field.advance(300.0, PLAYER, _orb_config)
	var pickup := field.get_orbs()[0].pickup

	assert_eq(pickup.get_scale_factor(PLAYER, _orb_config.motion), 1.0, "noch nicht im Magnet")
	pickup.state = LootPickup.State.MAGNET
	pickup.display_position = PLAYER + Vector2(6.0, 0.0)

	assert_almost_eq(pickup.get_scale_factor(PLAYER, _orb_config.motion), 0.6, 0.0001)


func test_an_item_drop_is_collected_with_its_item_and_quantity() -> void:
	var field := ItemDropField.new()
	field.spawn(
		PLAYER + Vector2(20.0, 0.0),
		RolledItemDrop.create("raw_ore_copper", 2),
		_drop_config,
		_seeded(3)
	)
	field.advance(300.0, PLAYER, _drop_config)

	var collected: Array[RolledItemDrop] = []
	for frame in 60:
		collected.append_array(field.advance(16.0, PLAYER, _drop_config))

	assert_eq(collected.size(), 1)
	assert_eq(collected[0].item_id, "raw_ore_copper")
	assert_eq(collected[0].quantity, 2)
	assert_eq(field.get_drops().size(), 0)


func test_items_and_orbs_get_their_own_numbers() -> void:
	var orbs := ExpOrbField.new()
	orbs.spawn(Vector2.ZERO, 1, _orb_config, _seeded(1))
	orbs.spawn(Vector2.ZERO, 1, _orb_config, _seeded(1))

	assert_ne(orbs.get_orbs()[0].id, orbs.get_orbs()[1].id)


func test_the_pickup_is_decided_at_the_rest_position_not_at_the_bobbing_image() -> void:
	# Das Bild schwebt bis 2 neben der Ruheposition; die Figur steht 39,9 von der Ruhe entfernt auf
	# der anderen Seite des Bildes (also über 40 vom Bild): Der Magnet beginnt trotzdem.
	var field := ExpOrbField.new()
	field.spawn(Vector2.ZERO, 12, _orb_config, _seeded(5))
	field.advance(300.0, PLAYER, _orb_config)
	var pickup := field.get_orbs()[0].pickup
	for frame in 60:
		field.advance(16.0, PLAYER, _orb_config)
		if absf(pickup.display_position.y - pickup.rest_position.y) > 0.5:
			break
	var bob := pickup.display_position.y - pickup.rest_position.y
	var player := pickup.rest_position - Vector2(0.0, signf(bob) * 39.9)

	field.advance(16.0, player, _orb_config)

	assert_eq(pickup.state, LootPickup.State.MAGNET)


func test_the_magnet_starts_from_rest_and_accelerates() -> void:
	# Erster Schritt: Tempo 1400 mal 0,016 = 22,4; Weg 22,4 mal 0,016 = 0,3584.
	var field := ExpOrbField.new()
	field.spawn(PLAYER + Vector2(30.0, 0.0), 12, _orb_config, _seeded(5))
	field.advance(300.0, PLAYER, _orb_config)
	var pickup := field.get_orbs()[0].pickup
	var before := pickup.display_position

	field.advance(16.0, PLAYER, _orb_config)

	assert_almost_eq(before.distance_to(pickup.display_position), 0.3584, 0.001)


func test_an_orb_on_the_player_does_not_shrink_during_its_pop() -> void:
	var field := ExpOrbField.new()
	field.spawn(PLAYER, 12, _orb_config, _seeded(5))
	field.advance(10.0, PLAYER, _orb_config)
	var pickup := field.get_orbs()[0].pickup

	assert_eq(pickup.state, LootPickup.State.POP)
	assert_eq(pickup.get_scale_factor(PLAYER, _orb_config.motion), 1.0)


func test_orbs_arriving_together_add_up() -> void:
	var field := ExpOrbField.new()
	field.spawn(PLAYER + Vector2(20.0, 0.0), 5, _orb_config, _seeded(1))
	field.spawn(PLAYER + Vector2(20.0, 0.0), 7, _orb_config, _seeded(1))
	field.advance(300.0, PLAYER, _orb_config)

	var collected := 0
	for frame in 60:
		collected += field.advance(16.0, PLAYER, _orb_config)

	assert_eq(collected, 12)
