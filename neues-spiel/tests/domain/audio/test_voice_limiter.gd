extends GutTest

# Neu, ohne TS-Vorlage (PRD Sound-System 2.4): Der `VoiceLimiter` entscheidet rein rechnerisch, ob
# ein Ereignis klingen darf. Zeit und Zufall kommen als Parameter.

var _rng: RandomNumberGenerator


func before_each() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = 12345


func _build_def(
	event: SoundEvent.Id = SoundEvent.Id.ENEMY_HIT, stream_count: int = 1
) -> SoundEventDef:
	var event_def := SoundEventDef.new()
	event_def.event = event
	for _stream_number in stream_count:
		event_def.streams.append(AudioStreamWAV.new())
	return event_def


## Plant und trägt den Start ein (wie der Service); gibt den Plan zurück.
func _play(
	limiter: VoiceLimiter, event_def: SoundEventDef, voice_id: int, elapsed_ms: int
) -> PlayPlan:
	var plan := limiter.plan_play(event_def, elapsed_ms, _rng)
	if PlayPlan.plays_sound(plan.decision):
		limiter.apply_play(plan, event_def, voice_id, elapsed_ms)
	return plan


func test_a_first_play_is_allowed() -> void:
	var limiter := VoiceLimiter.new(24)

	var plan := limiter.plan_play(_build_def(), 0, _rng)

	assert_eq(plan.decision, PlayPlan.Decision.PLAY)
	assert_eq(plan.steal_voice_id, PlayPlan.NO_VOICE)


func test_planning_changes_nothing() -> void:
	var limiter := VoiceLimiter.new(24)

	limiter.plan_play(_build_def(), 0, _rng)

	assert_eq(limiter.get_voice_count(), 0)


func test_a_start_within_the_min_interval_is_skipped() -> void:
	var limiter := VoiceLimiter.new(24)
	var event_def := _build_def()
	event_def.min_interval_ms = 100
	_play(limiter, event_def, 1, 1000)

	var too_early := limiter.plan_play(event_def, 1099, _rng)
	var in_time := limiter.plan_play(event_def, 1100, _rng)

	assert_eq(too_early.decision, PlayPlan.Decision.SKIP_INTERVAL)
	assert_eq(in_time.decision, PlayPlan.Decision.PLAY)


func test_the_min_interval_counts_per_event() -> void:
	var limiter := VoiceLimiter.new(24)
	var hit_def := _build_def(SoundEvent.Id.ENEMY_HIT)
	hit_def.min_interval_ms = 100
	var death_def := _build_def(SoundEvent.Id.ENEMY_DEATH)
	_play(limiter, hit_def, 1, 1000)

	var plan := limiter.plan_play(death_def, 1010, _rng)

	assert_eq(plan.decision, PlayPlan.Decision.PLAY)


func test_a_full_event_skips_with_skip() -> void:
	var limiter := VoiceLimiter.new(24)
	var event_def := _build_def()
	event_def.max_voices = 2
	_play(limiter, event_def, 1, 0)
	_play(limiter, event_def, 2, 10)

	var plan := limiter.plan_play(event_def, 20, _rng)

	assert_eq(plan.decision, PlayPlan.Decision.SKIP_EVENT_FULL)


func test_a_full_event_steals_the_oldest_own_voice_with_steal_oldest() -> void:
	var limiter := VoiceLimiter.new(24)
	var event_def := _build_def()
	event_def.max_voices = 2
	event_def.when_full = SoundEventDef.WhenFull.STEAL_OLDEST
	_play(limiter, event_def, 1, 0)
	_play(limiter, event_def, 2, 10)

	var plan := _play(limiter, event_def, 3, 20)

	assert_eq(plan.decision, PlayPlan.Decision.PLAY_STEAL)
	assert_eq(plan.steal_voice_id, 1)
	assert_eq(limiter.get_event_voice_count(event_def.event), 2)


func test_the_global_limit_skips_an_event_without_higher_priority() -> void:
	var limiter := VoiceLimiter.new(2)
	_play(limiter, _build_def(SoundEvent.Id.ENEMY_HIT), 1, 0)
	_play(limiter, _build_def(SoundEvent.Id.ENEMY_DEATH), 2, 10)

	var plan := limiter.plan_play(_build_def(SoundEvent.Id.BLINK), 20, _rng)

	assert_eq(plan.decision, PlayPlan.Decision.SKIP_GLOBAL_FULL)


func test_the_global_limit_lets_a_higher_priority_replace_the_oldest_lower_one() -> void:
	var limiter := VoiceLimiter.new(2)
	var hit_def := _build_def(SoundEvent.Id.ENEMY_HIT)
	var important_def := _build_def(SoundEvent.Id.PLAYER_DEATH)
	important_def.priority = 10
	_play(limiter, hit_def, 1, 0)
	_play(limiter, _build_def(SoundEvent.Id.ENEMY_DEATH), 2, 10)

	var plan := _play(limiter, important_def, 3, 20)

	assert_eq(plan.decision, PlayPlan.Decision.PLAY_STEAL)
	assert_eq(plan.steal_voice_id, 1)
	assert_eq(limiter.get_voice_count(), 2)


func test_an_equal_priority_never_replaces_at_the_global_limit() -> void:
	var limiter := VoiceLimiter.new(1)
	_play(limiter, _build_def(SoundEvent.Id.ENEMY_HIT), 1, 0)

	var plan := limiter.plan_play(_build_def(SoundEvent.Id.BLINK), 10, _rng)

	assert_eq(plan.decision, PlayPlan.Decision.SKIP_GLOBAL_FULL)


func test_releasing_a_voice_makes_room_again() -> void:
	var limiter := VoiceLimiter.new(24)
	var event_def := _build_def()
	event_def.max_voices = 1
	_play(limiter, event_def, 1, 0)
	assert_eq(limiter.plan_play(event_def, 10, _rng).decision, PlayPlan.Decision.SKIP_EVENT_FULL)

	limiter.release(1)

	assert_eq(limiter.get_voice_count(), 0)
	assert_eq(limiter.plan_play(event_def, 10, _rng).decision, PlayPlan.Decision.PLAY)


func test_releasing_an_unknown_voice_is_ignored() -> void:
	var limiter := VoiceLimiter.new(24)
	_play(limiter, _build_def(), 1, 0)

	limiter.release(99)

	assert_eq(limiter.get_voice_count(), 1)


func test_the_same_variant_is_never_played_twice_in_a_row() -> void:
	var limiter := VoiceLimiter.new(1000)
	var event_def := _build_def(SoundEvent.Id.PLAYER_HURT, 3)
	event_def.max_voices = 1000
	var previous_index := -1

	for voice_id in 200:
		var plan := _play(limiter, event_def, voice_id, voice_id)
		assert_ne(plan.stream_index, previous_index, "Aufruf %d" % voice_id)
		assert_between(plan.stream_index, 0, 2)
		previous_index = plan.stream_index


func test_with_two_variants_they_alternate() -> void:
	var limiter := VoiceLimiter.new(1000)
	var event_def := _build_def(SoundEvent.Id.PLAYER_HURT, 2)
	event_def.max_voices = 1000

	var first := _play(limiter, event_def, 1, 0).stream_index
	var second := _play(limiter, event_def, 2, 1).stream_index
	var third := _play(limiter, event_def, 3, 2).stream_index

	assert_ne(first, second)
	assert_eq(first, third)


func test_a_single_variant_is_always_index_zero() -> void:
	var limiter := VoiceLimiter.new(1000)
	var event_def := _build_def()
	event_def.max_voices = 1000

	assert_eq(_play(limiter, event_def, 1, 0).stream_index, 0)
	assert_eq(_play(limiter, event_def, 2, 1).stream_index, 0)


func test_the_pitch_is_within_the_range() -> void:
	var limiter := VoiceLimiter.new(1000)
	var event_def := _build_def()
	event_def.max_voices = 1000
	event_def.pitch_min = 0.9
	event_def.pitch_max = 1.1

	for voice_id in 100:
		var plan := _play(limiter, event_def, voice_id, voice_id)
		assert_between(plan.pitch, 0.9, 1.1)


func test_an_equal_pitch_range_gives_that_pitch() -> void:
	var limiter := VoiceLimiter.new(24)
	var event_def := _build_def()
	event_def.pitch_min = 1.25
	event_def.pitch_max = 1.25

	assert_almost_eq(limiter.plan_play(event_def, 0, _rng).pitch, 1.25, 0.0001)


func test_the_same_seed_gives_the_same_draws() -> void:
	var event_def := _build_def(SoundEvent.Id.PLAYER_HURT, 3)
	event_def.pitch_min = 0.8
	event_def.pitch_max = 1.2
	var first_rng := RandomNumberGenerator.new()
	first_rng.seed = 7
	var second_rng := RandomNumberGenerator.new()
	second_rng.seed = 7

	var first_plan := VoiceLimiter.new(24).plan_play(event_def, 0, first_rng)
	var second_plan := VoiceLimiter.new(24).plan_play(event_def, 0, second_rng)

	assert_eq(first_plan.pitch, second_plan.pitch)
	assert_eq(first_plan.stream_index, second_plan.stream_index)


func test_a_horde_never_exceeds_the_event_limit() -> void:
	# Die Entscheidung greift vor jedem Node-Zugriff (PRD 7): 100 Treffer, höchstens 4 Stimmen.
	var limiter := VoiceLimiter.new(24)
	var event_def := _build_def()
	event_def.max_voices = 4

	for voice_id in 100:
		_play(limiter, event_def, voice_id, 0)

	assert_eq(limiter.get_event_voice_count(event_def.event), 4)
