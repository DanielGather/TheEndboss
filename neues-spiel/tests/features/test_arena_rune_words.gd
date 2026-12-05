extends ArenaCombatTestCase

# Neu (PRD Zauber, Auslöser, Runenwörter 6.3, Etappe 13): Runenwörter im echten Boss-Kampf, über den
# Wurf der Figur (`PlayerSpellcaster.launch_at`) bis zur Waffe.

const STAFF: String = "staff-words"


func _arena_with(supports: Dictionary[int, SocketedRune]) -> BossArena:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := new_character_with_inventory({}).with_active_grid([staff] as Array[GridItemEntry])
	var rune_set := StaffRuneSet.create(AbilityHit.SOURCE_FIREBALL, supports)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: rune_set}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)
	return build_arena()


## Wie viele Geschosse jeder der Würfe abschießt.
func _shots_per_cast(arena: BossArena, casts: int) -> Array[int]:
	var center := target_of(arena).get_hitbox().center
	var shots: Array[int] = []
	for _cast in casts:
		var before := weapon_of(arena).get_projectiles().size()
		arena._caster.launch_at(center)
		shots.append(weapon_of(arena).get_projectiles().size() - before)
	return shots


func test_barrage_doubles_every_fifth_cast_in_the_fight() -> void:
	var arena := _arena_with(
		{0: SocketedRune.create(&"multi_projectile", 1), 1: SocketedRune.create(&"rapid_fire", 1)}
	)

	var shots := _shots_per_cast(arena, 5)

	assert_gt(shots[0], 0)
	assert_eq(shots[3], shots[0])
	assert_eq(shots[4], shots[0] * 2, "jeder 5. Wurf doppelt")


func test_without_the_word_every_cast_shoots_the_same() -> void:
	var arena := _arena_with(
		{0: SocketedRune.create(&"rapid_fire", 1), 1: SocketedRune.create(&"multi_projectile", 1)}
	)

	var shots := _shots_per_cast(arena, 5)

	assert_eq(shots[4], shots[0])
