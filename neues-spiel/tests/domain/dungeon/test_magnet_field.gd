extends GutTest

# Neu (PRD_Magnet_Pickup 2.2 und 6, ohne Vorbild in TheIdle): `MagnetField` mit Aufheben im Radius,
# Lebensdauer (0 = nie weg) und der Wirkung auf Orbs und Drops (was angezogen wird, Tempo-Faktor,
# Nachwirkung `pull_duration_s`). Ein Schritt wie in der Welt: erst die Magnete, dann Orbs und
# Drops, je 16 ms. Bewegung mit den Werten der Referenz (Pop 300 ms, Magnet 1400 / 900 / 12),
# Aufnahmeradius 40.

const PLAYER: Vector2 = Vector2(1500.0, 844.0)
const FAR: Vector2 = Vector2(200.0, 200.0)

var _config: MagnetPickupConfig
var _orb_config: ExpOrbLootConfig
var _drop_config: ItemDropLootConfig
var _field: MagnetField
var _orbs: ExpOrbField
var _drops: ItemDropField


func before_each() -> void:
	_config = MagnetPickupConfig.new()
	_config.motion = LootMotionConfig.new()
	_orb_config = ExpOrbLootConfig.new()
	_orb_config.motion = LootMotionConfig.new()
	_drop_config = ItemDropLootConfig.new()
	_drop_config.motion = LootMotionConfig.new()
	_field = MagnetField.new()
	_orbs = ExpOrbField.new()
	_drops = ItemDropField.new()


func _seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## Schritte wie in der Welt; gibt die Zahl der aufgehobenen Magnete zurück.
func _step(frames: int, player: Vector2 = PLAYER, radius_factor: float = 1.0) -> int:
	var collected := 0
	for frame in frames:
		collected += _field.advance(16.0, player, _config, radius_factor, _orbs, _drops)
		_orbs.advance(16.0, player, _orb_config)
		_drops.advance(16.0, player, _drop_config)
	return collected


## Schritte, bis die Figur den Magnet aufgehoben hat, höchstens 100 (er braucht rund 30). Ohne
## Obergrenze hinge der Lauf, wenn er nie ankommt.
func _step_until_picked_up() -> void:
	for frame in 100:
		if _step(1) > 0:
			return
	fail_test("Der Magnet wurde in 100 Schritten nicht aufgehoben.")


## Ein Magnet, der neben der Figur gelandet ist (Ruheposition 30 entfernt, also im Radius).
func _spawn_magnet_next_to_the_player() -> void:
	_field.spawn(PLAYER + Vector2(30.0, 0.0), _config, _seeded(5))
	_field.get_magnets()[0].pickup.rest_position = PLAYER + Vector2(30.0, 0.0)


## Orb und Drop weit weg von der Figur, schon gelandet.
func _spawn_far_loot() -> void:
	_orbs.spawn(FAR, 12, _orb_config, _seeded(1))
	_drops.spawn(FAR, RolledItemDrop.create("raw_ore_copper", 3), _drop_config, _seeded(2))
	_step(20)


func test_a_magnet_appears_where_it_was_placed_with_its_own_number() -> void:
	var twin := _seeded(5)
	var expected_rest := Vector2(
		500.0 + (twin.randf() * 2.0 - 1.0) * 24.0, 600.0 + (twin.randf() * 2.0 - 1.0) * 24.0
	)

	_field.spawn(Vector2(500.0, 600.0), _config, _seeded(5))
	_field.spawn(Vector2(800.0, 600.0), _config, _seeded(6))

	var magnet := _field.get_magnets()[0]
	assert_eq(magnet.pickup.get_display_position(), Vector2(500.0, 600.0))
	assert_almost_eq(magnet.pickup.rest_position.x, expected_rest.x, 0.001)
	assert_almost_eq(magnet.pickup.rest_position.y, expected_rest.y, 0.001)
	assert_ne(magnet.id, _field.get_magnets()[1].id)


func test_a_magnet_far_from_the_player_stays_and_pulls_nothing() -> void:
	_field.spawn(FAR, _config, _seeded(5))
	_spawn_far_loot()

	assert_eq(_step(200), 0)
	assert_eq(_field.get_magnets().size(), 1)
	assert_eq(_orbs.get_orbs()[0].pickup.state, LootPickup.State.IDLE)
	assert_eq(_drops.get_drops()[0].pickup.state, LootPickup.State.IDLE)


func test_the_magnet_is_picked_up_once_when_it_reaches_the_player() -> void:
	_spawn_magnet_next_to_the_player()
	_step(19)
	assert_eq(_field.get_magnets()[0].pickup.state, LootPickup.State.IDLE, "gelandet")
	_step(1)
	assert_eq(_field.get_magnets()[0].pickup.state, LootPickup.State.MAGNET, "zieht zur Figur")

	assert_eq(_step(60), 1)
	assert_eq(_field.get_magnets().size(), 0)


func test_the_pickup_radius_comes_from_the_config_and_grows_with_pickup_bonuses() -> void:
	# Ruheposition 50 von der Figur: Radius 40 reicht nicht, 40 × 1,3 = 52 schon, 60 auch.
	var player := PLAYER + Vector2(-20.0, 0.0)
	_spawn_magnet_next_to_the_player()
	_step(20, player)
	assert_eq(_field.get_magnets()[0].pickup.state, LootPickup.State.IDLE, "Radius 40")

	_step(1, player, 1.3)
	assert_eq(_field.get_magnets()[0].pickup.state, LootPickup.State.MAGNET, "Radius 52")

	before_each()
	_config.pickup_radius_px = 60.0
	_spawn_magnet_next_to_the_player()
	_step(20, player)
	assert_eq(_field.get_magnets()[0].pickup.state, LootPickup.State.MAGNET, "Radius 60")


func test_picking_up_the_magnet_pulls_all_orbs_and_drops_even_those_still_popping() -> void:
	_spawn_far_loot()
	_spawn_magnet_next_to_the_player()
	_step(19)
	_orbs.spawn(FAR, 7, _orb_config, _seeded(3))

	_step_until_picked_up()

	assert_eq(_orbs.get_orbs()[0].pickup.state, LootPickup.State.MAGNET)
	assert_eq(_orbs.get_orbs()[1].pickup.state, LootPickup.State.MAGNET, "noch im Pop-Sprung")
	assert_eq(_drops.get_drops()[0].pickup.state, LootPickup.State.MAGNET)


func test_the_pulled_loot_arrives_and_counts_in_full() -> void:
	_spawn_far_loot()
	_orbs.spawn(Vector2(2900.0, 1600.0), 30, _orb_config, _seeded(3))
	_spawn_magnet_next_to_the_player()

	var collected_xp := 0
	var collected_ore := 0
	for frame in 400:
		_field.advance(16.0, PLAYER, _config, 1.0, _orbs, _drops)
		collected_xp += _orbs.advance(16.0, PLAYER, _orb_config)
		for drop in _drops.advance(16.0, PLAYER, _drop_config):
			collected_ore += drop.quantity

	assert_eq(collected_xp, 42)
	assert_eq(collected_ore, 3)


func test_the_magnet_pulls_only_what_the_config_says() -> void:
	_config.pulls_exp_orbs = false
	_spawn_far_loot()
	_spawn_magnet_next_to_the_player()
	assert_eq(_step(150), 1)
	assert_eq(_orbs.get_orbs()[0].pickup.state, LootPickup.State.IDLE, "Orbs aus")
	assert_eq(_drops.get_drops().size(), 0, "Drop angezogen und eingesammelt")

	before_each()
	_config.pulls_item_drops = false
	_spawn_far_loot()
	_spawn_magnet_next_to_the_player()
	assert_eq(_step(150), 1)
	assert_eq(_drops.get_drops()[0].pickup.state, LootPickup.State.IDLE, "Drops aus")
	assert_eq(_orbs.get_orbs().size(), 0, "Orb angezogen und eingesammelt")


func test_the_pull_speed_factor_comes_from_the_config() -> void:
	# Erster Schritt mit Faktor 2: Tempo 1400 × 2 × 0,016 = 44,8, Weg 0,7168.
	_config.pull_speed_factor = 2.0
	_spawn_far_loot()
	_spawn_magnet_next_to_the_player()
	var orb := _orbs.get_orbs()[0].pickup
	var before := orb.get_display_position()

	for frame in 100:
		if orb.state == LootPickup.State.MAGNET:
			break
		before = orb.get_display_position()
		_step(1)

	assert_eq(orb.state, LootPickup.State.MAGNET)
	assert_almost_eq(before.distance_to(orb.get_display_position()), 0.7168, 0.001)


func test_without_a_pull_duration_later_loot_is_not_pulled() -> void:
	_spawn_magnet_next_to_the_player()
	assert_eq(_step(80), 1)

	_spawn_far_loot()
	_step(60)

	assert_eq(_orbs.get_orbs()[0].pickup.state, LootPickup.State.IDLE)
	assert_eq(_drops.get_drops()[0].pickup.state, LootPickup.State.IDLE)


func test_with_a_pull_duration_later_loot_is_pulled_once_it_has_landed() -> void:
	_config.pull_duration_s = 1.0
	_spawn_magnet_next_to_the_player()
	_step_until_picked_up()
	_orbs.spawn(FAR, 12, _orb_config, _seeded(1))
	_drops.spawn(FAR, RolledItemDrop.create("raw_ore_copper", 3), _drop_config, _seeded(2))

	_step(10)
	assert_eq(_orbs.get_orbs()[0].pickup.state, LootPickup.State.POP, "erst der Pop-Sprung")
	_step(10)
	assert_eq(_orbs.get_orbs()[0].pickup.state, LootPickup.State.MAGNET)
	assert_eq(_drops.get_drops()[0].pickup.state, LootPickup.State.MAGNET)


func test_loot_that_lands_after_the_pull_duration_is_not_pulled() -> void:
	# Nachwirkung 0,5 s; der Orb erscheint 38 Schritte (608 ms) nach dem Aufheben.
	_config.pull_duration_s = 0.5
	_spawn_magnet_next_to_the_player()
	_step_until_picked_up()
	_step(38)

	_spawn_far_loot()
	_step(60)

	assert_eq(_orbs.get_orbs()[0].pickup.state, LootPickup.State.IDLE)
	assert_eq(_drops.get_drops()[0].pickup.state, LootPickup.State.IDLE)


func test_a_magnet_without_a_lifetime_stays() -> void:
	_field.spawn(FAR, _config, _seeded(5))

	for second in 600:
		_field.advance(1000.0, PLAYER, _config, 1.0, _orbs, _drops)

	assert_eq(_field.get_magnets().size(), 1, "10 Minuten")


func test_a_magnet_disappears_after_its_lifetime_without_being_picked_up() -> void:
	_config.lifetime_s = 30.0
	_spawn_far_loot()
	_field.spawn(FAR, _config, _seeded(5))

	for step in 299:
		assert_eq(_field.advance(100.0, PLAYER, _config, 1.0, _orbs, _drops), 0)
	assert_eq(_field.get_magnets().size(), 1, "29,9 s")
	assert_eq(_field.advance(100.0, PLAYER, _config, 1.0, _orbs, _drops), 0)
	assert_eq(_field.get_magnets().size(), 0, "30 s")
	assert_eq(_orbs.get_orbs()[0].pickup.state, LootPickup.State.IDLE, "nichts angezogen")


func test_a_magnet_that_already_flies_to_the_player_does_not_expire() -> void:
	# Lebensdauer 0,5 s; nach 0,45 s tritt die Figur in den Radius, der Zug dauert länger als 50 ms.
	_config.lifetime_s = 0.5
	_spawn_magnet_next_to_the_player()
	_field.advance(450.0, PLAYER + Vector2(-200.0, 0.0), _config, 1.0, _orbs, _drops)

	assert_eq(_step(1), 0)
	assert_eq(_step(60), 1)


func test_triggering_pulls_the_loot_like_a_picked_up_magnet_and_starts_the_pull_duration() -> void:
	_config.pull_duration_s = 1.0
	_spawn_far_loot()

	_field.trigger(_config, _orbs, _drops)

	assert_eq(_orbs.get_orbs()[0].pickup.state, LootPickup.State.MAGNET)
	assert_eq(_drops.get_drops()[0].pickup.state, LootPickup.State.MAGNET)
	_orbs.spawn(FAR, 3, _orb_config, _seeded(4))
	_step(20)
	assert_eq(_orbs.get_orbs()[1].pickup.state, LootPickup.State.MAGNET, "Nachwirkung")
