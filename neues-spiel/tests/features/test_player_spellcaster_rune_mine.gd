extends ArenaCombatTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 4.4, Etappe 4): Mit der Fertigkeits-Rune Runenmine im Stab
# wirft die Figur im Boss-Kampf mit `fire` Minen zum Mauszeiger. Sie werden scharf und zünden bei
# Berührung durch den Boss oder von selbst nach ihrer Zündschnur; die Explosion trifft das Ziel.

const MINE_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"
const MAX_FRAMES: int = 600

var _mine: RuneMineConfig


func before_all() -> void:
	super.before_all()
	_mine = load(MINE_PATH) as RuneMineConfig


func before_each() -> void:
	super.before_each()
	var staff := GridItemEntry.create("staff-mine", "novice_staff", 0, 0, 0)
	var save := new_character_with_inventory({}).with_active_grid([staff] as Array[GridItemEntry])
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		"staff-mine": StaffRuneSet.create(AbilityHit.SOURCE_RUNE_MINE)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


func test_the_arena_throws_rune_mines_with_the_values_of_the_config() -> void:
	var arena := build_arena()
	var caster := arena._caster

	assert_true(caster._spell is RuneMineArenaSpell)
	assert_eq(caster.get_ability_id(), DungeonAbility.Id.RUNE_MINE)
	assert_almost_eq(caster.get_base_cooldown_s(), _mine.base_cooldown_ms / 1000.0, 0.0001)


func test_a_thrown_mine_explodes_at_the_target_and_no_fireball_flies() -> void:
	var arena := build_arena()
	var center := target_of(arena).get_hitbox().center
	player_of(arena).place_at(center + Vector2(-200, 0))

	Input.action_press(&"fire")
	arena.run_frame_with_aim(FRAME_S, center)
	Input.action_release(&"fire")
	var frames := 0
	while target_of(arena).state.hit_count == 0 and frames < MAX_FRAMES:
		arena.run_frame_with_aim(FRAME_S, center)
		frames += 1

	assert_lt(frames, MAX_FRAMES, "die Mine explodiert")
	assert_eq(target_of(arena).state.hit_count, 1)
	assert_gt(target_of(arena).state.total_damage, 0.0)
	assert_true(weapon_of(arena).get_volley().get_flights().is_empty(), "kein Feuerball")
	assert_eq(arena._caster._mines_view.get_visible_mine_count(), 0)
