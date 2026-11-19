extends GutTest

# Neu (PRD_Magnet_Pickup 2.3 und 3, ohne Vorbild in TheIdle): der Knoten `DungeonMagnets` allein,
# ohne Welt. Er hält Takt und Magnete eines Laufs, zeigt je Magnet Bild und Leuchtkreis und beim
# Aufheben Ring und Text. Werte: `MagnetPickupConfig` neu (erster nach 60 s, Abstand 400 bis 1100,
# Aufnahme 40, Bild 1,5-fach, Leuchtkreis Radius 26 mit Puls 900 ms und schwächstem Punkt 0,4, Ring
# 450 ms bis Radius 1800 mit Deckkraft 0,6), Welt 3000 × 1688, Figur in der Mitte, Seed 7.

const DamageNumberScene = preload("res://src/features/boss_arena/damage_number.tscn")
const WORLD: Vector2 = Vector2(3000.0, 1688.0)
const PLAYER: Vector2 = Vector2(1500.0, 844.0)
const FAR: Vector2 = Vector2(200.0, 200.0)

var _config: MagnetPickupConfig
var _orb_config: ExpOrbLootConfig
var _magnets: DungeonMagnets
var _orbs: ExpOrbField
var _drops: ItemDropField
var _number_layer: Node2D


func before_each() -> void:
	_config = MagnetPickupConfig.new()
	_config.motion = LootMotionConfig.new()
	_config.texture = EnemySpriteFixture.build_sheet(1)
	_orb_config = ExpOrbLootConfig.new()
	_orb_config.motion = LootMotionConfig.new()
	_orbs = ExpOrbField.new()
	_drops = ItemDropField.new()
	_number_layer = Node2D.new()
	add_child_autofree(_number_layer)
	_magnets = DungeonMagnets.new()
	_magnets.damage_number_config = DamageNumberConfig.new()
	add_child_autofree(_magnets)
	var numbers := DungeonDamageNumbers.create(_number_layer, DamageNumberScene)
	_magnets.setup(_config, WORLD, 7, _orbs, _drops, numbers)


func _seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _first_magnet() -> DungeonMagnet:
	return _magnets.get_field().get_magnets()[0]


## Ein Magnet erscheint nach 60 s und landet (20 Schritte zu 16 ms); gibt seine Ruheposition zurück.
func _spawn_and_land() -> Vector2:
	for frame in 21:
		_magnets.advance(16.0, 60.0 + frame * 0.016, PLAYER, 1.0)
	return _first_magnet().pickup.rest_position


## Die Figur steht auf der Ruheposition des Magneten: Er ist im selben Schritt erreicht.
func _pick_up() -> Vector2:
	var rest := _spawn_and_land()
	_magnets.advance(16.0, 61.0, rest, 1.0)
	return rest


func test_no_magnet_appears_before_the_first_spawn_time() -> void:
	_magnets.advance(16.0, 59.9, PLAYER, 1.0)

	assert_eq(_magnets.get_field().get_magnets().size(), 0)
	assert_eq(_magnets.get_child_count(), 0)


func test_after_the_first_spawn_time_a_magnet_appears_away_from_the_player() -> void:
	# Eigener Zufall aus dem Seed: der Punkt, den ein Generator mit Seed 7 wählt.
	var expected := MagnetSpawnPoint.pick(PLAYER, WORLD, _config, _seeded(7))

	_magnets.advance(16.0, 60.0, PLAYER, 1.0)

	assert_eq(_magnets.get_field().get_magnets().size(), 1)
	assert_eq(_first_magnet().pickup.origin, expected)
	assert_between(expected.distance_to(PLAYER), 400.0, 1100.0)


func test_a_disabled_magnet_never_appears() -> void:
	_config.enabled = false

	for second in 300:
		_magnets.advance(1000.0, float(second), PLAYER, 1.0)

	assert_eq(_magnets.get_field().get_magnets().size(), 0)


func test_the_magnet_shows_its_image_like_an_item_and_a_glow_under_the_enemies() -> void:
	_magnets.advance(16.0, 60.0, PLAYER, 1.0)
	var magnet := _first_magnet()

	var sprite := _magnets.get_display(magnet.id)
	var glow := _magnets.get_glow(magnet.id)
	assert_eq(sprite.texture, _config.texture)
	assert_eq(sprite.scale, Vector2.ONE * 1.5)
	assert_eq(sprite.position, magnet.pickup.get_display_position())
	assert_eq(glow.position, magnet.pickup.get_display_position())
	assert_false(glow.z_as_relative)
	assert_eq(glow.z_index, _magnets.glow_z_index)
	assert_almost_eq(glow.scale.x * DungeonMagnets.GLOW_TEXTURE_SIZE_PX / 2.0, 26.0, 0.001)
	assert_eq((glow.material as CanvasItemMaterial).blend_mode, CanvasItemMaterial.BLEND_MODE_ADD)


func test_the_glow_pulses_between_its_weakest_point_and_full_strength() -> void:
	# Periode 900 ms, schwächster Punkt 0,4: bei 0 ms die Mitte (0,7), bei 225 ms voll, bei 675 ms 0,4.
	assert_almost_eq(DungeonMagnets.get_glow_strength(0.0, _config), 0.7, 0.0001)
	assert_almost_eq(DungeonMagnets.get_glow_strength(225.0, _config), 1.0, 0.0001)
	assert_almost_eq(DungeonMagnets.get_glow_strength(675.0, _config), 0.4, 0.0001)

	_magnets.advance(16.0, 60.0, PLAYER, 1.0)
	_magnets.advance(209.0, 60.2, PLAYER, 1.0)

	var glow := _magnets.get_glow(_first_magnet().id)
	assert_almost_eq(glow.modulate.a, 1.0, 0.0001, "nach 225 ms voll")


func test_picking_up_the_magnet_removes_it_and_shows_a_ring_and_the_text() -> void:
	var rest := _spawn_and_land()
	var magnet_id := _first_magnet().id

	_magnets.advance(16.0, 61.0, rest, 1.0)

	assert_eq(_magnets.get_field().get_magnets().size(), 0)
	assert_null(_magnets.get_display(magnet_id))
	assert_null(_magnets.get_glow(magnet_id))
	assert_eq(_magnets.get_rings().size(), 1)
	assert_eq(_magnets.get_rings()[0].position, rest, "Ring von der Figur aus")
	assert_eq(_number_layer.get_child_count(), 1)
	var hint := _number_layer.get_child(0) as DamageNumber
	assert_eq((hint.get_node("%Label") as Label).text, "Magnet!")
	assert_eq(hint.position, rest - Vector2(0.0, 50.0), "über der Figur wie ihre Zahlen")


func test_the_ring_grows_fades_and_disappears_after_its_duration() -> void:
	# 14 Schritte: 224 ms von 450, Radius 1800 × 224 / 450 = 896, Deckkraft 0,6 × 226 / 450.
	_pick_up()
	var ring := _magnets.get_rings()[0]

	for frame in 14:
		_magnets.advance(16.0, 62.0, PLAYER, 1.0)

	assert_almost_eq(ring.get_radius(), 896.0, 0.01)
	assert_almost_eq(ring.get_color().a, 0.6 * 226.0 / 450.0, 0.001)
	for frame in 15:
		_magnets.advance(16.0, 62.0, PLAYER, 1.0)
	assert_eq(_magnets.get_rings().size(), 0, "nach 464 ms")
	assert_true(ring.is_queued_for_deletion())


func test_picking_up_pulls_the_loot_in_the_field() -> void:
	_orbs.spawn(FAR, 12, _orb_config, _seeded(1))

	_pick_up()

	assert_eq(_orbs.get_orbs()[0].pickup.state, LootPickup.State.MAGNET)


func test_the_dev_spawn_places_a_magnet_at_once_away_from_the_player() -> void:
	_magnets.advance(16.0, 1.0, PLAYER, 1.0)

	_magnets.spawn_now()

	assert_eq(_magnets.get_field().get_magnets().size(), 1)
	assert_not_null(_magnets.get_display(_first_magnet().id))
	assert_between(_first_magnet().pickup.origin.distance_to(PLAYER), 400.0, 1100.0)


func test_the_dev_pull_pulls_the_loot_with_ring_and_text_without_a_magnet() -> void:
	_orbs.spawn(FAR, 12, _orb_config, _seeded(1))
	_magnets.advance(16.0, 1.0, PLAYER, 1.0)

	_magnets.pull_now()

	assert_eq(_orbs.get_orbs()[0].pickup.state, LootPickup.State.MAGNET)
	assert_eq(_magnets.get_rings().size(), 1)
	assert_eq(_magnets.get_rings()[0].position, PLAYER)
	assert_eq(_number_layer.get_child_count(), 1)
