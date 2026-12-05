extends DungeonWorldTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.2, Etappe 2): Mit der Fertigkeits-Rune Glutstrahl im
# Stab fliegt kein Feuerball; der Strahl haftet am Gegner in Reichweite, trifft ihn im Takt, ist zu
# sehen und macht die Figur langsamer, solange er brennt.

const STAFF: String = "staff-beam"


func before_each() -> void:
	super.before_each()
	var staff := GridItemEntry.create(STAFF, "novice_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(AbilityHit.SOURCE_EMBER_BEAM)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


func test_the_beam_burns_the_enemy_in_range_and_slows_the_figure() -> void:
	without_waves()
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(200, 0))
	enemy.hp = 1000000.0

	for frame in 30:
		world.run_frame(FRAME_S)

	assert_true(world._caster.spell is EmberBeamStartSpell)
	assert_eq(world._behaviors.actives.start_spell_source, AbilityHit.SOURCE_EMBER_BEAM)
	assert_lt(enemy.hp, 1000000.0, "der Strahl hat getroffen")
	assert_true(world._caster._view.get_shots().get_flights().is_empty(), "kein Feuerball")
	assert_true(world._caster._beam_view.is_showing())
	assert_almost_eq(world.get_player().channel_speed_factor, 0.8, 0.0001)


func test_without_an_enemy_in_range_the_beam_is_out_and_the_figure_fast() -> void:
	without_waves()
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(200, 0))
	enemy.hp = 1000000.0
	for frame in 5:
		world.run_frame(FRAME_S)

	enemy.position = world.get_player().position + Vector2(900, 0)
	for frame in 2:
		world.run_frame(FRAME_S)

	assert_eq(world.get_player().channel_speed_factor, 1.0)
	assert_false(world._caster._beam_view.is_showing())
