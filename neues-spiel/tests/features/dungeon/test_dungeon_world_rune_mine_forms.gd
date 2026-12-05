extends DungeonWorldTestCase

# Neu (PRD Talentbäume der Zauber 7.4, Etappe 12): Die Runenmine als Hauptzauber auf dem echten Weg
# durch die Welt. Der Glyphenkreis zählt das Legen des Hauptzaubers und legt den Ring; der
# Minenläufer macht die Figur schneller, wenn sie über einer scharfen Mine steht. Ein Gegner mit
# viel Leben steht fest in Reichweite, damit die Figur legt.

const STAFF: String = "staff-mine-forms"
const MAX_FRAMES: int = 2000


func _start_with(kills_rank: int, chosen: Array[int]) -> void:
	var staff := GridItemEntry.create(STAFF, "novice_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(AbilityHit.SOURCE_RUNE_MINE)
	}
	var tree := game_content.mastery.get_tree(AbilityHit.SOURCE_RUNE_MINE)
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		AbilityHit.SOURCE_RUNE_MINE:
		AbilityMasteryProgress.create(
			AbilityHit.SOURCE_RUNE_MINE, tree.ranks[kills_rank].required_kills, chosen
		)
	}
	start_game_with(
		(
			save
			. with_meta_progression(
				save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
			)
			. with_ability_mastery(mastery)
		)
	)
	without_waves()


## Glyphenkreis: Nach fünf Mal Legen liegen die kleinen Minen des Rings.
func test_the_main_mine_lays_the_glyph_ring() -> void:
	_start_with(3, [0, 0, 0, 1] as Array[int])
	var world := build_world()
	var mines := world._caster.spell as RuneMineStartSpell
	var aim := world.get_player().position + Vector2(250, 0)
	var enemy := spawn_enemy(world, "skeleton_melee", aim)
	enemy.hp = 1000000.0
	var frames := 0
	while _ring_count(mines) == 0 and frames < MAX_FRAMES:
		enemy.position = aim
		world.run_frame(FRAME_S)
		frames += 1

	assert_lt(frames, MAX_FRAMES, "der Ring liegt")
	assert_true(mines.is_main)


## Minenläufer: Die Figur steht auf ihrer eigenen scharfen Mine und wird schneller.
func test_the_mine_runner_speeds_up_the_figure() -> void:
	_start_with(5, [0, 0, 0, 0, 0, 1] as Array[int])
	var world := build_world()
	var mines := world._caster.spell as RuneMineStartSpell
	var aim := world.get_player().position + Vector2(250, 0)
	var enemy := spawn_enemy(world, "skeleton_melee", aim)
	enemy.hp = 1000000.0
	var frames := 0
	while mines.get_move_speed_factor() == 1.0 and frames < MAX_FRAMES:
		enemy.position = aim
		world.run_frame(FRAME_S)
		frames += 1

	assert_lt(frames, MAX_FRAMES, "die Figur ist schneller")
	assert_gt(world.get_player().channel_speed_factor, 1.0)


func _ring_count(mines: RuneMineStartSpell) -> int:
	var count := 0
	for mine in mines.get_mines():
		if mine.group == RuneMineTalentState.GROUP_RING:
			count += 1
	return count
