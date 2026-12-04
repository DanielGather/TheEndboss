extends DungeonWorldTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.4, Etappe 4): Mit der Fertigkeits-Rune Runenmine im Stab
# fliegt kein Feuerball; die Figur legt Minen an ihre Position, sie sind zu sehen und explodieren,
# sobald ein Gegner sie berührt.

const STAFF: String = "staff-mine"
const MAX_FRAMES: int = 300


func before_each() -> void:
	super.before_each()
	var staff := GridItemEntry.create(STAFF, "novice_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(AbilityHit.SOURCE_RUNE_MINE)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


func test_the_figure_lays_a_mine_that_explodes_under_an_enemy() -> void:
	without_waves()
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(300, 0))
	enemy.hp = 1000000.0

	var frames := 0
	while world._caster._mines_view.get_visible_mine_count() == 0 and frames < MAX_FRAMES:
		world.run_frame(FRAME_S)
		frames += 1
	assert_lt(frames, MAX_FRAMES, "eine Mine liegt")
	assert_true(world._caster.spell is RuneMineStartSpell)
	assert_eq(world._behaviors.actives.start_spell_source, AbilityHit.SOURCE_RUNE_MINE)
	assert_true(world._caster._view.get_shots().get_flights().is_empty(), "kein Feuerball")

	var mine := (world._caster.spell as RuneMineStartSpell).get_mines()[0]
	enemy.position = mine.position
	frames = 0
	while enemy.hp >= 1000000.0 and frames < MAX_FRAMES:
		enemy.position = mine.position
		world.run_frame(FRAME_S)
		frames += 1

	assert_lt(frames, MAX_FRAMES, "die Mine ist explodiert")
	assert_lt(enemy.hp, 1000000.0)
