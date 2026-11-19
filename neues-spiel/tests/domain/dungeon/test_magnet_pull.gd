extends GutTest

# Neu (PRD_Magnet_Pickup 2.2 und 6, ohne Vorbild in TheIdle): `LootPickup.force_magnet` und das
# Anziehen der Felder (`pull_all`, `pull_landed`). Bewegung mit den Werten der Referenz
# (`LootMotionConfig` neu: Pop 300 ms, Magnet 1400 / 900 / 12). Erster Schritt des Zugs aus dem
# Stand bei 16 ms: Tempo 1400 × 0,016 = 22,4, Weg 22,4 × 0,016 = 0,3584; mit Faktor 2,5: Tempo 56,
# Weg 0,896; Höchsttempo 900 × 2,5 = 2250, also 36 je Schritt.

const PLAYER: Vector2 = Vector2(1500.0, 844.0)
const FAR: Vector2 = Vector2(200.0, 200.0)

var _motion: LootMotionConfig
var _orb_config: ExpOrbLootConfig
var _drop_config: ItemDropLootConfig


func before_each() -> void:
	_motion = LootMotionConfig.new()
	_orb_config = ExpOrbLootConfig.new()
	_orb_config.motion = _motion
	_drop_config = ItemDropLootConfig.new()
	_drop_config.motion = _motion


func _seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## Ein Objekt weit weg von der Figur, schon gelandet (Pop vorbei).
func _landed_far_pickup() -> LootPickup:
	var pickup := LootPickup.spawn(FAR, _motion, _seeded(5))
	pickup.advance(300.0, PLAYER, 40.0, _motion)
	return pickup


## Ein Schritt von 16 ms; gibt die Länge des Wegs zurück.
func _step_length(pickup: LootPickup) -> float:
	var before := pickup.get_display_position()
	pickup.advance(16.0, PLAYER, 40.0, _motion)
	return before.distance_to(pickup.get_display_position())


func test_forcing_a_popping_pickup_pulls_it_from_where_its_image_is() -> void:
	var pickup := LootPickup.spawn(FAR, _motion, _seeded(5))
	pickup.advance(150.0, PLAYER, 40.0, _motion)
	assert_eq(pickup.state, LootPickup.State.POP)
	var image := pickup.get_display_position()

	pickup.force_magnet(1.0)

	assert_eq(pickup.state, LootPickup.State.MAGNET)
	pickup.advance(16.0, PLAYER, 40.0, _motion)
	assert_almost_eq(image.distance_to(pickup.get_display_position()), 0.3584, 0.001)
	assert_almost_eq(
		image.distance_to(PLAYER) - pickup.get_display_position().distance_to(PLAYER), 0.3584, 0.001
	)


func test_forcing_a_resting_pickup_far_from_the_player_pulls_it() -> void:
	var pickup := _landed_far_pickup()
	assert_eq(pickup.state, LootPickup.State.IDLE)

	pickup.force_magnet(1.0)

	assert_eq(pickup.state, LootPickup.State.MAGNET)
	assert_almost_eq(_step_length(pickup), 0.3584, 0.001)


func test_forcing_a_pulled_pickup_keeps_its_speed() -> void:
	# Drei Schritte: Tempo 67,2; der vierte mit 89,6 ist 1,4336 lang (aus dem Stand wären es 0,3584).
	var pickup := _landed_far_pickup()
	pickup.force_magnet(1.0)
	for frame in 3:
		pickup.advance(16.0, PLAYER, 40.0, _motion)

	pickup.force_magnet(1.0)

	assert_almost_eq(_step_length(pickup), 1.4336, 0.001)


func test_a_forced_pickup_counts_only_when_it_reaches_the_player() -> void:
	var pickup := _landed_far_pickup()
	pickup.force_magnet(1.0)
	var reached_frames: Array[int] = []

	for frame in 400:
		if pickup.advance(16.0, PLAYER, 40.0, _motion):
			reached_frames.append(frame)
			break

	assert_eq(reached_frames.size(), 1)
	assert_gt(reached_frames[0], 0, "nicht schon beim ersten Schritt")
	assert_eq(pickup.get_display_position(), PLAYER)


func test_the_speed_factor_multiplies_acceleration_and_top_speed() -> void:
	var fast := _landed_far_pickup()
	fast.force_magnet(2.5)
	var normal := _landed_far_pickup()
	normal.force_magnet(1.0)

	assert_almost_eq(_step_length(fast), 0.896, 0.001, "Beschleunigung × 2,5")
	for frame in 45:
		fast.advance(16.0, PLAYER, 40.0, _motion)
		normal.advance(16.0, PLAYER, 40.0, _motion)
	assert_almost_eq(_step_length(fast), 36.0, 0.001, "Höchsttempo 2250")
	assert_almost_eq(_step_length(normal), 14.4, 0.001, "Höchsttempo 900")


func test_pull_all_pulls_every_orb_and_their_xp_arrives_in_full() -> void:
	var orbs := ExpOrbField.new()
	var rng := _seeded(11)
	var expected_xp := 0
	for orb_index in 50:
		var spot := Vector2(rng.randf_range(0.0, 3000.0), rng.randf_range(0.0, 1688.0))
		orbs.spawn(spot, orb_index + 1, _orb_config, rng)
		expected_xp += orb_index + 1
	orbs.advance(100.0, Vector2(-5000.0, -5000.0), _orb_config)

	orbs.pull_all(2.5)

	for orb in orbs.get_orbs():
		assert_eq(orb.pickup.state, LootPickup.State.MAGNET)
	var collected_xp := 0
	for frame in 300:
		collected_xp += orbs.advance(16.0, PLAYER, _orb_config)
	assert_eq(collected_xp, expected_xp)
	assert_eq(orbs.get_orbs().size(), 0)


func test_pull_all_pulls_every_item_drop_with_its_quantity() -> void:
	var drops := ItemDropField.new()
	var rng := _seeded(12)
	for drop_index in 20:
		var spot := Vector2(rng.randf_range(0.0, 3000.0), rng.randf_range(0.0, 1688.0))
		drops.spawn(
			spot, RolledItemDrop.create("raw_ore_copper", drop_index + 1), _drop_config, rng
		)
	drops.advance(300.0, Vector2(-5000.0, -5000.0), _drop_config)

	drops.pull_all(2.5)

	var collected_quantity := 0
	for frame in 300:
		for collected in drops.advance(16.0, PLAYER, _drop_config):
			collected_quantity += collected.quantity
	assert_eq(collected_quantity, 210, "1 + 2 + … + 20")
	assert_eq(drops.get_drops().size(), 0)


func test_pull_landed_leaves_popping_loot_alone() -> void:
	var orbs := ExpOrbField.new()
	orbs.spawn(FAR, 5, _orb_config, _seeded(1))
	orbs.advance(300.0, PLAYER, _orb_config)
	orbs.spawn(FAR, 7, _orb_config, _seeded(2))
	var drops := ItemDropField.new()
	drops.spawn(FAR, RolledItemDrop.create("raw_ore_copper", 1), _drop_config, _seeded(3))
	drops.advance(300.0, PLAYER, _drop_config)
	drops.spawn(FAR, RolledItemDrop.create("raw_ore_copper", 2), _drop_config, _seeded(4))

	orbs.pull_landed(1.0)
	drops.pull_landed(1.0)

	assert_eq(orbs.get_orbs()[0].pickup.state, LootPickup.State.MAGNET)
	assert_eq(orbs.get_orbs()[1].pickup.state, LootPickup.State.POP)
	assert_eq(drops.get_drops()[0].pickup.state, LootPickup.State.MAGNET)
	assert_eq(drops.get_drops()[1].pickup.state, LootPickup.State.POP)


func test_pull_landed_uses_the_speed_factor() -> void:
	var orbs := ExpOrbField.new()
	orbs.spawn(FAR, 5, _orb_config, _seeded(1))
	orbs.advance(300.0, PLAYER, _orb_config)
	var pickup := orbs.get_orbs()[0].pickup

	orbs.pull_landed(2.5)

	assert_almost_eq(_step_length(pickup), 0.896, 0.001)
