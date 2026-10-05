extends GutTest

# Portiert aus `WizardSprite.resolveState` und `releasePendingIfDue` (TheIdle): Wann läuft der Cast
# noch, und wann ist das Release-Bild erreicht (der Moment, in dem der Feuerball erscheint, wenn
# `cast_sync_projectile_to_release_frame` an ist)? Die Referenz hat dazu keinen Test, alle Tests
# sind neu. Erwartet wird von Hand gerechnet mit dem echten Clip: 5 Bilder bei 16 fps, also
# 5 / 16 s = 312,5 ms; Bild n (0-basiert) beginnt bei n / 16 s = 62,5 ms mal n.

const FRAME_COUNT: int = 5
const FPS: float = 16.0


func test_the_cast_runs_for_the_length_of_its_clip() -> void:
	assert_true(CastTiming.is_cast_running(0.0, FRAME_COUNT, FPS))
	assert_true(CastTiming.is_cast_running(312.4, FRAME_COUNT, FPS))


func test_the_cast_is_over_exactly_after_the_clip_duration() -> void:
	# Die Referenz vergleicht mit `<`: Bei genau 312,5 ms ist er vorbei.
	assert_false(CastTiming.is_cast_running(312.5, FRAME_COUNT, FPS))
	assert_false(CastTiming.is_cast_running(1000.0, FRAME_COUNT, FPS))


func test_a_faster_clip_is_over_sooner() -> void:
	# 5 Bilder bei 32 fps: 156,25 ms.
	assert_true(CastTiming.is_cast_running(156.0, FRAME_COUNT, 32.0))
	assert_false(CastTiming.is_cast_running(156.25, FRAME_COUNT, 32.0))


func test_release_frame_1_is_due_at_once() -> void:
	# `cast_release_frame` 1 ist der Standard: Bild 1, also sofort.
	assert_true(CastTiming.is_release_due(0.0, FRAME_COUNT, FPS, 1))


func test_a_later_release_frame_is_due_when_its_frame_starts() -> void:
	# Release-Bild 3 ist Index 2 und beginnt bei 125 ms.
	assert_false(CastTiming.is_release_due(124.0, FRAME_COUNT, FPS, 3))
	assert_true(CastTiming.is_release_due(125.0, FRAME_COUNT, FPS, 3))
	assert_true(CastTiming.is_release_due(300.0, FRAME_COUNT, FPS, 3))


func test_the_last_frame_is_due_at_four_frames_in() -> void:
	# Bild 5 ist Index 4 und beginnt bei 250 ms.
	assert_false(CastTiming.is_release_due(249.0, FRAME_COUNT, FPS, 5))
	assert_true(CastTiming.is_release_due(250.0, FRAME_COUNT, FPS, 5))


func test_a_release_frame_beyond_the_clip_counts_as_the_last_frame() -> void:
	# Die Referenz begrenzt mit `Math.min(releaseFrame, frames.length)`.
	assert_false(CastTiming.is_release_due(249.0, FRAME_COUNT, FPS, 9))
	assert_true(CastTiming.is_release_due(250.0, FRAME_COUNT, FPS, 9))


func test_a_finished_clip_stays_due() -> void:
	# Eine einmalige Animation bleibt auf dem letzten Bild.
	assert_true(CastTiming.is_release_due(5000.0, FRAME_COUNT, FPS, 4))
