extends DungeonWorldTestCase

# Neu (PRD Talentbäume der Zauber 7.3, Etappe 11): Die Formen der Glutgeister auf dem echten Weg
# durch die Welt. Echte Kills kommen über den Tod der Gegner bei den Geistern an (der
# Geisterschwarm ruft Geister auf Zeit, die Ansicht zeigt sie), der Koloss kreist als ein Geist,
# die Kugeln der Irrlichter treffen.

const STAFF: String = "staff-spirit-forms"
const MAX_FRAMES: int = 400


func _start_with_form(form_index: int) -> void:
	var staff := GridItemEntry.create(STAFF, "novice_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(AbilityHit.SOURCE_EMBER_SPIRITS)
	}
	var tree := game_content.mastery.get_tree(AbilityHit.SOURCE_EMBER_SPIRITS)
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		AbilityHit.SOURCE_EMBER_SPIRITS:
		AbilityMasteryProgress.create(
			AbilityHit.SOURCE_EMBER_SPIRITS,
			tree.ranks[3].required_kills,
			[0, 0, 0, form_index] as Array[int]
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


func _spawn_weak(world: DungeonWorld, count: int) -> void:
	for index in count:
		var offset := Vector2.from_angle(TAU * index / count) * 150.0
		spawn_enemy(world, "skeleton_melee", world.get_player().position + offset).hp = 0.01


## Geisterschwarm: Ein echter Kill der Geister ruft einen Geist auf Zeit, die Ansicht zeigt ihn.
func test_a_real_kill_calls_a_swarm_spirit() -> void:
	_start_with_form(0)
	var world := build_world()
	_spawn_weak(world, 8)
	var spirits := world._caster.spell as EmberSpiritsStartSpell
	for _frame in MAX_FRAMES:
		world.run_frame(FRAME_S)
		if spirits.get_pack().get_temporary_count() > 0:
			break

	assert_gt(spirits.get_pack().get_temporary_count(), 0, "ein Kill hat einen Geist gerufen")
	assert_gt(world.get_run().get_kills_by_ability().get(AbilityHit.SOURCE_EMBER_SPIRITS, 0), 0)
	world.run_frame(FRAME_S)
	assert_gt(world._caster._spirits_view.get_visible_spirit_count(), 2)


## Koloss: ein einziger Geist kreist und trifft.
func test_the_colossus_circles_alone_and_strikes() -> void:
	_start_with_form(1)
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(200, 0))
	enemy.hp = 1000000.0
	for _frame in 10:
		world.run_frame(FRAME_S)

	assert_eq(world._caster._spirits_view.get_visible_spirit_count(), 1)
	assert_lt(enemy.hp, 1000000.0, "der Koloss hat getroffen")


## Irrlichter: Die Kugeln fliegen und treffen den Gegner im Umkreis.
func test_the_wisps_hit_with_their_orbs() -> void:
	_start_with_form(2)
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(300, 0))
	enemy.hp = 1000000.0
	for _frame in 60:
		world.run_frame(FRAME_S)

	assert_lt(enemy.hp, 1000000.0, "die Kugeln haben getroffen")
