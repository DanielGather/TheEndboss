extends DungeonWorldTestCase

# Neu (PRD Kettenblitz 4.1): Die Welt zaubert über den `DungeonSpellcaster`; der Start-Zauber ist
# der der Fertigkeits-Rune im Stab (ohne Stab-Aufbau der Feuerball), und die Kunstwerke hören auf
# seine Treffer und Kills.

const STAFF: String = "staff-chain"


## Ein Spiel mit dem Lehrlingsstab im aktiven Raster und der Fertigkeits-Rune Kettenblitz darin.
func _start_with_chain_lightning() -> void:
	var staff := GridItemEntry.create(STAFF, "novice_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(AbilityHit.SOURCE_CHAIN_LIGHTNING)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


func test_the_start_spell_of_a_run_is_the_fireball() -> void:
	var world := build_world()

	assert_true(world._caster.spell is FireballStartSpell)
	assert_eq(world._behaviors.actives.start_spell_source, AbilityHit.SOURCE_FIREBALL)


# PRD Kettenblitz/Pulsschlag 5.1, Etappe 3: Mit der Rune im Stab fliegt kein Feuerball; der Blitz
# trifft den Gegner in Reichweite.
func test_with_the_chain_lightning_rune_the_run_strikes_with_lightning() -> void:
	_start_with_chain_lightning()
	without_waves()
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(250, 0))
	enemy.hp = 1000000.0

	for frame in 120:
		world.run_frame(FRAME_S)
		if enemy.hp < 1000000.0:
			break

	assert_true(world._caster.spell is ChainLightningStartSpell)
	assert_eq(world._behaviors.actives.start_spell_source, AbilityHit.SOURCE_CHAIN_LIGHTNING)
	assert_lt(enemy.hp, 1000000.0, "der Blitz hat getroffen")
	assert_true(world._caster._view.get_shots().get_flights().is_empty(), "kein Feuerball")
