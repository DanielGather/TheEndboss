class_name VoiceLimiter
extends RefCounted
## Schutz vor Lärm-Brei: Entscheidet rein rechnerisch, ob ein Ereignis jetzt klingen darf (Regel 5).
## Zeit (`elapsed_ms`) und Zufall (`RandomNumberGenerator`) kommen als Parameter. `plan_play`
## entscheidet und ändert nichts am Zustand; `apply_play` trägt den Start ein, `release` gibt eine
## Stimme frei, wenn sie verklungen ist.
##
## Prüfreihenfolge: Mindestabstand, dann Stimmen dieses Ereignisses (überspringen oder die älteste
## eigene verdrängen), dann die Stimmen insgesamt (die älteste mit niedrigerer Priorität weicht,
## sonst wird übersprungen).

var _global_max_voices: int
## Laufende Stimmen, die älteste zuerst.
var _voices: Array[VoiceSlot] = []
var _last_start_ms_by_event: Dictionary[SoundEvent.Id, int] = {}
var _last_stream_index_by_event: Dictionary[SoundEvent.Id, int] = {}


func _init(global_max_voices: int) -> void:
	assert(global_max_voices >= 1, "Mindestens eine Stimme insgesamt: %d" % global_max_voices)
	_global_max_voices = global_max_voices


## Wie viele Stimmen laufen gerade (alle Ereignisse zusammen).
func get_voice_count() -> int:
	return _voices.size()


## Wie viele Stimmen dieses Ereignisses laufen gerade.
func get_event_voice_count(event: SoundEvent.Id) -> int:
	var count := 0
	for voice in _voices:
		if voice.event == event:
			count += 1
	return count


## Entscheidet, ob das Ereignis jetzt starten darf. Ändert nichts (bis auf den Zufallsgenerator).
func plan_play(event_def: SoundEventDef, elapsed_ms: int, rng: RandomNumberGenerator) -> PlayPlan:
	if _is_within_min_interval(event_def, elapsed_ms):
		return PlayPlan.create_skip(PlayPlan.Decision.SKIP_INTERVAL)

	if get_event_voice_count(event_def.event) >= event_def.max_voices:
		if event_def.when_full == SoundEventDef.WhenFull.SKIP:
			return PlayPlan.create_skip(PlayPlan.Decision.SKIP_EVENT_FULL)
		return _plan_steal(event_def, _find_oldest_voice_id(event_def.event), rng)

	if _voices.size() >= _global_max_voices:
		var global_victim_id := _find_oldest_lower_priority_voice_id(event_def.priority)
		if global_victim_id == PlayPlan.NO_VOICE:
			return PlayPlan.create_skip(PlayPlan.Decision.SKIP_GLOBAL_FULL)
		return _plan_steal(event_def, global_victim_id, rng)

	return PlayPlan.create(
		PlayPlan.Decision.PLAY,
		PlayPlan.NO_VOICE,
		_draw_pitch(event_def, rng),
		_draw_stream_index(event_def, rng)
	)


## Trägt den Start ein; bei `PLAY_STEAL` wird die verdrängte Stimme freigegeben.
func apply_play(plan: PlayPlan, event_def: SoundEventDef, voice_id: int, elapsed_ms: int) -> void:
	assert(PlayPlan.plays_sound(plan.decision), "Ein übersprungenes Ereignis hat keinen Start.")
	if plan.decision == PlayPlan.Decision.PLAY_STEAL:
		release(plan.steal_voice_id)
	_voices.append(VoiceSlot.create(voice_id, event_def.event, elapsed_ms, event_def.priority))
	_last_start_ms_by_event[event_def.event] = elapsed_ms
	_last_stream_index_by_event[event_def.event] = plan.stream_index


## Gibt die Stimme frei (verklungen oder verdrängt). Eine unbekannte Stimme wird ignoriert.
func release(voice_id: int) -> void:
	for voice_index in _voices.size():
		if _voices[voice_index].voice_id == voice_id:
			_voices.remove_at(voice_index)
			return


func _is_within_min_interval(event_def: SoundEventDef, elapsed_ms: int) -> bool:
	if event_def.min_interval_ms <= 0 or not _last_start_ms_by_event.has(event_def.event):
		return false
	return elapsed_ms - _last_start_ms_by_event[event_def.event] < event_def.min_interval_ms


func _plan_steal(
	event_def: SoundEventDef, victim_voice_id: int, rng: RandomNumberGenerator
) -> PlayPlan:
	return PlayPlan.create(
		PlayPlan.Decision.PLAY_STEAL,
		victim_voice_id,
		_draw_pitch(event_def, rng),
		_draw_stream_index(event_def, rng)
	)


func _find_oldest_voice_id(event: SoundEvent.Id) -> int:
	for voice in _voices:
		if voice.event == event:
			return voice.voice_id
	return PlayPlan.NO_VOICE


func _find_oldest_lower_priority_voice_id(priority: int) -> int:
	for voice in _voices:
		if voice.priority < priority:
			return voice.voice_id
	return PlayPlan.NO_VOICE


func _draw_pitch(event_def: SoundEventDef, rng: RandomNumberGenerator) -> float:
	if is_equal_approx(event_def.pitch_min, event_def.pitch_max):
		return event_def.pitch_min
	return rng.randf_range(event_def.pitch_min, event_def.pitch_max)


## Zufällig, nie zweimal dieselbe Variante hintereinander (bei mindestens zwei).
func _draw_stream_index(event_def: SoundEventDef, rng: RandomNumberGenerator) -> int:
	var stream_count := event_def.streams.size()
	if stream_count <= 1:
		return 0
	if not _last_stream_index_by_event.has(event_def.event):
		return rng.randi_range(0, stream_count - 1)
	# Eine Variante weniger zur Wahl; die zuletzt gespielte wird übersprungen.
	var drawn_index := rng.randi_range(0, stream_count - 2)
	if drawn_index >= _last_stream_index_by_event[event_def.event]:
		drawn_index += 1
	return drawn_index
