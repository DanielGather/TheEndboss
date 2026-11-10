class_name PlayPlan
extends RefCounted
## Das Ergebnis von `VoiceLimiter.plan_play`: darf das Ereignis jetzt klingen, und wenn ja, mit
## welcher Variante und Tonhöhe, und welche laufende Stimme muss dafür weichen. Nach `create` wird
## das Objekt nie verändert.

enum Decision {
	PLAY,
	SKIP_INTERVAL,
	SKIP_EVENT_FULL,
	SKIP_GLOBAL_FULL,
	PLAY_STEAL,
}

## Keine Stimme wird verdrängt.
const NO_VOICE: int = -1

var decision: Decision
## Die Stimme, die für diese weichen muss. Nur bei `PLAY_STEAL`, sonst `NO_VOICE`.
var steal_voice_id: int
## Die gezogene Tonhöhe (Faktor); bei einem Überspringen 1.
var pitch: float
## Die gezogene Variante in `streams`; bei einem Überspringen -1.
var stream_index: int


static func create(
	plan_decision: Decision, stolen_voice_id: int, chosen_pitch: float, chosen_stream_index: int
) -> PlayPlan:
	assert(
		(stolen_voice_id != NO_VOICE) == (plan_decision == Decision.PLAY_STEAL),
		(
			"Nur PLAY_STEAL verdrängt eine Stimme (Entscheidung %d, Stimme %d)."
			% [plan_decision, stolen_voice_id]
		)
	)
	var plan := PlayPlan.new()
	plan.decision = plan_decision
	plan.steal_voice_id = stolen_voice_id
	plan.pitch = chosen_pitch
	plan.stream_index = chosen_stream_index
	return plan


## Ein übersprungenes Ereignis.
static func create_skip(skip_decision: Decision) -> PlayPlan:
	assert(
		not plays_sound(skip_decision), "create_skip ist nur für Entscheidungen ohne Ton gedacht."
	)
	return create(skip_decision, NO_VOICE, 1.0, -1)


## Klingt das Ereignis bei dieser Entscheidung?
static func plays_sound(plan_decision: Decision) -> bool:
	return plan_decision == Decision.PLAY or plan_decision == Decision.PLAY_STEAL
