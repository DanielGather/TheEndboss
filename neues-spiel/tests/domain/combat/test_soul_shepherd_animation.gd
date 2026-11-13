extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 8.1, Vorbild warlock_animation.gd):
# Zustand → Clip. Der Boss steht (`idle`) oder läuft (`walk`), wirft den Knochenspeer (`throw`,
# 642,86 ms) oder zeigt einen Treffer (`hurt`, 285,71 ms, höchstens alle 600 ms). Vorrang:
# throw > hurt > walk/idle. Beim Wurf schaut er zur Figur, sonst in Laufrichtung.

const THROW_MS: float = 9.0 / 14.0 * 1000.0
const HURT_MS: float = 4.0 / 14.0 * 1000.0


func _advance(animation: SoulShepherdAnimation, delta_ms: float, is_moving: bool = false) -> void:
	animation.advance(delta_ms, is_moving, THROW_MS, HURT_MS)


func test_a_new_boss_stands() -> void:
	assert_eq(SoulShepherdAnimation.new().state, SoulShepherdAnimation.State.IDLE)


func test_a_moving_boss_walks_and_a_still_one_stands() -> void:
	var animation := SoulShepherdAnimation.new()

	_advance(animation, 16.0, true)
	assert_eq(animation.state, SoulShepherdAnimation.State.WALK)
	_advance(animation, 16.0, false)
	assert_eq(animation.state, SoulShepherdAnimation.State.IDLE)


func test_a_throw_plays_for_its_duration_and_restarts_the_clip() -> void:
	var animation := SoulShepherdAnimation.new()

	animation.trigger_throw()
	assert_true(animation.consume_restart())
	assert_false(animation.consume_restart())
	_advance(animation, THROW_MS - 1.0)
	assert_eq(animation.state, SoulShepherdAnimation.State.THROW)
	_advance(animation, 1.5)
	assert_eq(animation.state, SoulShepherdAnimation.State.IDLE)


func test_a_hit_shows_hurt_but_not_within_the_cooldown() -> void:
	var animation := SoulShepherdAnimation.new()

	animation.trigger_hurt(600.0)
	assert_eq(animation.state, SoulShepherdAnimation.State.HURT)
	_advance(animation, HURT_MS)
	assert_eq(animation.state, SoulShepherdAnimation.State.IDLE)
	animation.trigger_hurt(600.0)
	assert_eq(animation.state, SoulShepherdAnimation.State.IDLE, "noch im Mindestabstand")
	_advance(animation, 600.0 - HURT_MS)
	animation.trigger_hurt(600.0)
	assert_eq(animation.state, SoulShepherdAnimation.State.HURT)


func test_a_hit_does_not_interrupt_a_throw() -> void:
	var animation := SoulShepherdAnimation.new()
	animation.trigger_throw()

	animation.trigger_hurt(600.0)

	assert_eq(animation.state, SoulShepherdAnimation.State.THROW)


func test_while_throwing_the_boss_faces_the_player() -> void:
	var animation := SoulShepherdAnimation.new()
	animation.trigger_throw()

	animation.resolve_facing(Vector2(900.0, 500.0), Vector2(100.0, 500.0), 50.0, 1.0)

	assert_false(animation.facing_right)


func test_otherwise_the_boss_faces_where_he_walks() -> void:
	var animation := SoulShepherdAnimation.new()

	animation.resolve_facing(Vector2(900.0, 500.0), Vector2(1500.0, 500.0), -50.0, 1.0)
	assert_false(animation.facing_right)
	animation.resolve_facing(Vector2(900.0, 500.0), Vector2(100.0, 500.0), 0.5, 1.0)
	assert_false(animation.facing_right, "beim Stillstand bleibt der Blick")


func test_the_harvest_pose_wins_and_ignores_throws_and_hits() -> void:
	var animation := SoulShepherdAnimation.new()

	animation.set_harvest_pose(SoulShepherdAnimation.State.CHANNEL)
	animation.trigger_throw()
	animation.trigger_hurt(600.0)
	_advance(animation, 16.0, true)

	assert_eq(animation.state, SoulShepherdAnimation.State.CHANNEL)
	animation.clear_harvest_pose()
	_advance(animation, 16.0, true)
	assert_eq(animation.state, SoulShepherdAnimation.State.WALK, "ohne Ernte wieder normal")


func test_the_harvest_clips_follow_the_prd() -> void:
	var clip_of := SoulShepherdAnimation.get_clip_name
	assert_eq(clip_of.call(SoulShepherdAnimation.State.TELEPORT_OUT), &"teleport_out")
	assert_eq(clip_of.call(SoulShepherdAnimation.State.TELEPORT_IN), &"teleport_in")
	assert_eq(clip_of.call(SoulShepherdAnimation.State.CHANNEL), &"channel")
	assert_eq(clip_of.call(SoulShepherdAnimation.State.EXHAUSTED), &"idle")


func test_every_state_has_its_clip() -> void:
	assert_eq(SoulShepherdAnimation.get_clip_name(SoulShepherdAnimation.State.IDLE), &"idle")
	assert_eq(SoulShepherdAnimation.get_clip_name(SoulShepherdAnimation.State.WALK), &"walk")
	assert_eq(SoulShepherdAnimation.get_clip_name(SoulShepherdAnimation.State.THROW), &"throw")
	assert_eq(SoulShepherdAnimation.get_clip_name(SoulShepherdAnimation.State.HURT), &"hurt")


func test_a_cast_plays_for_its_duration_and_faces_the_player() -> void:
	# Knochengefängnis und Schildträger: `cast` (15 Bilder bei 12 fps = 1250 ms).
	var animation := SoulShepherdAnimation.new()
	animation.facing_right = true

	animation.trigger_cast(1250.0)
	assert_true(animation.consume_restart())
	animation.resolve_facing(Vector2(500.0, 500.0), Vector2(100.0, 500.0), 50.0, 1.0)
	assert_false(animation.facing_right, "zur Figur, nicht in Laufrichtung")
	_advance(animation, 1249.0, true)
	assert_eq(animation.state, SoulShepherdAnimation.State.CAST)
	_advance(animation, 1.5, true)

	assert_eq(animation.state, SoulShepherdAnimation.State.WALK)
	assert_eq(
		SoulShepherdAnimation.get_clip_name(SoulShepherdAnimation.State.CAST),
		SoulShepherdVisualConfig.CLIP_CAST
	)


func test_a_cast_is_not_shown_during_the_harvest() -> void:
	var animation := SoulShepherdAnimation.new()
	animation.set_harvest_pose(SoulShepherdAnimation.State.CHANNEL)

	animation.trigger_cast(1250.0)

	assert_eq(animation.state, SoulShepherdAnimation.State.CHANNEL)
