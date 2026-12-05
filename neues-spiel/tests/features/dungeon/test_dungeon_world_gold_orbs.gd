extends DungeonWorldTestCase

# Neu (PRD Barriere/Schwarzglut/Verderben 6.5, Etappe 7): Goldader im Dungeon. Ein vorgemerkter
# Krit (`DungeonRun.queue_gold_roll`) lässt mit seiner Chance eine Gold-Kugel fallen; sie fliegt
# wie ein EXP-Orb, ihr Gold zählt der Lauf und wird am Ende mit dem Gold der Truhen gebucht. Was am
# Ende noch liegt, verfällt. Wert je Kugel aus der `GoldOrbLootConfig` (Stufe 1 im Test).

const FAR_AWAY: Vector2 = Vector2(2600.0, 1400.0)


func before_each() -> void:
	super.before_each()
	without_waves()
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]


func _gold_per_orb() -> int:
	return game_content.runes.corruption.gold_orb.get_gold_per_orb(1)


func test_a_marked_crit_drops_a_gold_orb_that_is_collected_and_booked() -> void:
	var world := build_world()
	var gold_before := GameState.get_gold_amount()

	world.get_run().queue_gold_roll(FAR_AWAY, 1.0)
	play_frames(world, 1)
	var orbs := world.get_loot().get_gold_orbs().get_orbs()
	assert_eq(orbs.size(), 1)
	assert_eq(orbs[0].xp_reward, _gold_per_orb())
	assert_not_null(world.find_child("GoldOrbs", true, false), "eigene Ansicht")
	play_frames(world, 30)
	world.get_player().place_at(orbs[0].pickup.rest_position)
	play_frames(world, 60)

	assert_eq(world.get_loot().get_gold_orbs().get_orbs().size(), 0)
	assert_eq(world.get_run().get_orb_gold(), _gold_per_orb())
	assert_eq(world.get_run().get_leveling().get_level(), 1, "Gold gibt keine EXP")
	give_up(world)
	assert_eq(GameState.get_gold_amount(), gold_before + _gold_per_orb())


func test_without_luck_no_orb_falls() -> void:
	var world := build_world()

	world.get_run().queue_gold_roll(FAR_AWAY, 0.0)
	play_frames(world, 1)

	assert_eq(world.get_loot().get_gold_orbs().get_orbs().size(), 0)


func test_an_orb_left_lying_is_lost_at_the_end() -> void:
	var world := build_world()
	var gold_before := GameState.get_gold_amount()

	world.get_run().queue_gold_roll(FAR_AWAY, 1.0)
	play_frames(world, 1)
	give_up(world)

	assert_eq(world.get_run().get_orb_gold(), 0)
	assert_eq(GameState.get_gold_amount(), gold_before)
