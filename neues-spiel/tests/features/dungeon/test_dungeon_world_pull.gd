extends DungeonWorldTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 4): Die Rune Sog im Feuerball-Stab zieht im
# ganzen Lauf einen Gegner neben der Bahn in sie hinein, sodass ein Feuerball ihn trifft; ohne Sog
# fliegt er an ihm vorbei. Der Zug selbst macht keinen Schaden (`DungeonHitApplier` wendet einen
# Treffer ohne Schaden nur als Verschiebung an).

const STAFF: String = "staff-pull"
const FULL_HP: float = 1000000.0
const FRAMES: int = 40


func _start_with(supports: Dictionary[int, SocketedRune]) -> void:
	var staff := GridItemEntry.create(STAFF, "novice_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(AbilityHit.SOURCE_FIREBALL, supports)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


## Das Ziel liegt vorn auf der Bahn, ein zweiter Gegner etwas weiter weg daneben. Gibt den zweiten
## nach `FRAMES` Bildern zurück.
func _run_beside_the_path() -> DungeonEnemy:
	without_waves()
	var world := build_world()
	var player := world.get_player().position
	var target := spawn_enemy(world, "skeleton_melee", player + Vector2(250, 0))
	var beside := spawn_enemy(world, "skeleton_melee", player + Vector2(240, 90))
	target.hp = FULL_HP
	beside.hp = FULL_HP
	for frame in FRAMES:
		world.run_frame(FRAME_S)
	assert_true(target.hp < FULL_HP or beside.hp < FULL_HP, "ein Feuerball hat getroffen")
	return beside


func test_without_the_pull_the_fireball_passes_the_enemy_beside_its_path() -> void:
	_start_with({} as Dictionary[int, SocketedRune])

	assert_eq(_run_beside_the_path().hp, FULL_HP)


func test_the_pull_draws_the_enemy_beside_the_path_into_it() -> void:
	var supports: Dictionary[int, SocketedRune] = {0: SocketedRune.create(&"pull", 3)}
	_start_with(supports)

	assert_lt(_run_beside_the_path().hp, FULL_HP, "in die Bahn gezogen und getroffen")
