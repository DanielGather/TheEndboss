class_name VoiceSlot
extends RefCounted
## Eine laufende Stimme im `VoiceLimiter`: welches Ereignis, seit wann und mit welcher Priorität.
## Nach `create` wird das Objekt nie verändert.

var voice_id: int
var event: SoundEvent.Id
var started_at_ms: int
var priority: int


static func create(
	new_voice_id: int, started_event: SoundEvent.Id, start_ms: int, event_priority: int
) -> VoiceSlot:
	var slot := VoiceSlot.new()
	slot.voice_id = new_voice_id
	slot.event = started_event
	slot.started_at_ms = start_ms
	slot.priority = event_priority
	return slot
