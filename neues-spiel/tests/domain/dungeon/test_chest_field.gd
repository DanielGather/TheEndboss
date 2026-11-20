extends GutTest

# PRD_Beute_Fortschrittskette 8.1a: Eine Truhe springt beim Tod auf ihren Landepunkt und schwebt
# dort wie ein Item, zieht aber nie zur Figur. Eingesammelt ist sie erst, wenn die Figur sie
# erreicht (`collect_radius_px`); Aufsammel-Boni wirken nicht. Mit Lebensdauer 0 bleibt sie bis zum
# Ende, sonst verschwindet sie nach Ablauf ab der Landung. `take_all` nimmt alle (Magnet, Sieg).

const SPAWN: Vector2 = Vector2(500.0, 500.0)
const FAR_AWAY: Vector2 = Vector2(1500.0, 1500.0)

var _field: ChestField
var _config: ChestPickupConfig


func before_each() -> void:
	_field = ChestField.new()
	_config = ChestPickupConfig.new()
	_config.motion = LootMotionConfig.new()


func _spawn(tier: ChestTier.Tier = ChestTier.Tier.BRONZE) -> FieldChest:
	var chest := RolledChest.create(tier, [] as Array[RolledItemDrop])
	return _field.spawn(SPAWN, chest, _config.motion, LootFixture.seeded(1))


func _run_ms(duration_ms: float, player_position: Vector2) -> ChestFieldStep:
	var collected := ChestFieldStep.new()
	for frame in ceili(duration_ms / 16.0):
		var step := _field.advance(16.0, player_position, 1.0, _config)
		collected.collected.append_array(step.collected)
		collected.lost.append_array(step.lost)
	return collected


func test_it_pops_onto_its_landing_point_and_waits_there() -> void:
	var chest := _spawn()

	_run_ms(2000.0, FAR_AWAY)

	assert_true(chest.is_landed())
	assert_lt(chest.get_display_position().distance_to(chest.rest_position), 3.0, "schwebt")
	assert_eq(_field.get_chests().size(), 1)


func test_it_never_moves_towards_the_player() -> void:
	var chest := _spawn()
	_run_ms(1000.0, FAR_AWAY)
	var near := chest.rest_position + Vector2(_config.collect_radius_px + 20.0, 0.0)

	_run_ms(1000.0, near)

	assert_lt(chest.get_display_position().distance_to(chest.rest_position), 3.0)


func test_it_is_collected_when_the_player_reaches_it() -> void:
	var chest := _spawn(ChestTier.Tier.GOLD)
	_run_ms(1000.0, FAR_AWAY)

	var step := _run_ms(16.0, chest.get_display_position())

	assert_eq(step.collected.size(), 1)
	assert_eq(step.collected[0].chest.tier, ChestTier.Tier.GOLD)
	assert_eq(_field.get_chests().size(), 0)


func test_pickup_bonuses_do_not_widen_the_radius() -> void:
	var chest := _spawn()
	_run_ms(1000.0, FAR_AWAY)
	var just_outside := chest.get_display_position() + Vector2(_config.collect_radius_px + 4.0, 0.0)

	var step := _field.advance(16.0, just_outside, 3.0, _config)

	assert_eq(step.collected.size(), 0)


func test_without_a_lifetime_it_stays_until_the_end() -> void:
	_spawn()

	var step := _run_ms(120000.0, FAR_AWAY)

	assert_eq(step.lost.size(), 0)
	assert_eq(_field.get_chests().size(), 1)


func test_with_a_lifetime_it_is_lost_after_it_ran_out() -> void:
	_config.lifetime_s = 10.0
	var chest := _spawn()

	_run_ms(9000.0, FAR_AWAY)
	assert_gt(chest.get_remaining_s(_config.lifetime_s), 0.0)
	var step := _run_ms(2000.0, FAR_AWAY)

	assert_eq(step.lost.size(), 1)
	assert_eq(_field.get_chests().size(), 0)


func test_take_all_empties_the_field() -> void:
	_spawn()
	_spawn(ChestTier.Tier.SILVER)

	assert_eq(_field.take_all().size(), 2)
	assert_eq(_field.get_chests().size(), 0)
