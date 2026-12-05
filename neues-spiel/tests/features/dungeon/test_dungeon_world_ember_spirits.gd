extends DungeonWorldTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.3, Etappe 3): Mit der Fertigkeits-Rune Glutgeister im
# Stab fliegt kein Feuerball; die Geister schweben um die Figur, sind zu sehen und stoßen auf den
# Gegner im Umkreis. Aderlass kostet je Angriffstakt Leben, nicht je Stoß.

const STAFF: String = "staff-spirits"


func before_each() -> void:
	super.before_each()
	var staff := GridItemEntry.create(STAFF, "novice_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(AbilityHit.SOURCE_EMBER_SPIRITS)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


func test_the_spirits_strike_the_enemy_in_range_and_no_fireball_flies() -> void:
	without_waves()
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(200, 0))
	enemy.hp = 1000000.0

	for frame in 10:
		world.run_frame(FRAME_S)

	assert_true(world._caster.spell is EmberSpiritsStartSpell)
	assert_eq(world._behaviors.actives.start_spell_source, AbilityHit.SOURCE_EMBER_SPIRITS)
	assert_lt(enemy.hp, 1000000.0, "die Geister haben getroffen")
	assert_true(world._caster._view.get_shots().get_flights().is_empty(), "kein Feuerball")
	assert_eq(world._caster._spirits_view.get_visible_spirit_count(), 2)
	assert_eq(world.get_player().channel_speed_factor, 1.0, "die Figur bleibt schnell")
