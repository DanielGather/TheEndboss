class_name GameEvent
extends RefCounted
## Rückmeldung an die UI nach einer Spieleraktion (ResolveEvent in resolveActions.ts). Ereignisse
## werden nie gespeichert, `GameState` hält nur die letzten (Phase 5, `MAX_KEPT_EVENTS`). Die Art
## ist ein Enum (Regel 4): `CRAFTED` ersetzt "processed". "gathered" und "processing_stopped"
## entfallen mit Gathering und Tick, "level_up" mit den Stations-Leveln (Daniel, 06.12.2026).

enum Kind {
	CRAFTED,
}

## Was passiert ist.
var kind: Kind
## Der Skill, zu dem das Ereignis gehört.
var skill_type: Skills.SkillType
## Text für die UI. Nie leer.
var message: String


static func create(
	event_kind: Kind, event_skill_type: Skills.SkillType, event_message: String
) -> GameEvent:
	assert(not event_message.is_empty(), "Ein Ereignis braucht eine Meldung.")
	var event := GameEvent.new()
	event.kind = event_kind
	event.skill_type = event_skill_type
	event.message = event_message
	return event


## Ein Stück oder eine Menge wurde hergestellt: "+1x ingot_copper".
static func crafted(
	crafting_skill: Skills.SkillType, output_item_id: String, output_quantity: int
) -> GameEvent:
	return create(Kind.CRAFTED, crafting_skill, "+%dx %s" % [output_quantity, output_item_id])
