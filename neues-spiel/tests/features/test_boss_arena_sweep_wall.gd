extends ArenaCombatTestCase

# Zur Feuerwand in der Arena (PRD Warlock-Mechaniken, Abschnitte 3, 9 und 10) gibt es keine Referenz
# in TheIdle: alle Tests sind neu. Der Warlock zaubert die Wand unabhängig davon, ob Blink bereit
# ist, und die Arena warnt beim Start, wenn sich die Wand mit Blink nicht überspringen lässt. Blink
# springt 250, die Figur hat Radius 18: Eine Wand bis 213 Breite lässt sich überspringen.

const AIM: Vector2 = Vector2(100.0, 902.0)


func _wall_gameplay() -> WarlockGameplayConfig:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.sweep_wall.enabled = true
	gameplay.sweep_wall.min_phase = 1
	gameplay.sweep_wall.cooldown_s = 0.5
	gameplay.arcane_orb.enabled = false
	return gameplay


func _wall_of(arena: BossArena) -> SweepWallAbility:
	return (arena.get_boss() as WarlockBoss).get_state().get_sweep_wall_ability()


func test_the_wall_is_cast_while_blink_is_on_cooldown() -> void:
	var arena := build_arena_with_boss(_wall_gameplay())
	Input.action_press(&"move_right")
	arena.try_blink()
	Input.action_release(&"move_right")
	assert_false(arena.get_blink().is_ready())

	run_frames(arena, 40, AIM)

	assert_true(_wall_of(arena).is_active())
	assert_false(arena.get_blink().is_ready(), "Blink war die ganze Zeit nicht bereit")


func test_the_wall_is_cast_while_blink_is_ready() -> void:
	var arena := build_arena_with_boss(_wall_gameplay())
	assert_true(arena.get_blink().is_ready())

	run_frames(arena, 40, AIM)

	assert_true(_wall_of(arena).is_active())


func test_a_wall_too_wide_for_the_blink_is_warned_about_at_the_start() -> void:
	var gameplay := _wall_gameplay()
	gameplay.sweep_wall.width_px = 300.0

	build_arena_with_boss(gameplay)

	assert_push_warning("Feuerwand")


func test_a_wall_that_can_be_jumped_gives_no_warning() -> void:
	build_arena_with_boss(_wall_gameplay())

	assert_push_warning_count(0)
