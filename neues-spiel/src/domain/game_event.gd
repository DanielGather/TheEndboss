class_name GameEvent
extends RefCounted
## Rückmeldung an die UI nach einer Spieleraktion (ResolveEvent in resolveActions.ts). Ereignisse
## werden nie gespeichert, `GameState` hält nur die letzten (Phase 5, `MAX_KEPT_EVENTS`). Die Art
## ist ein Enum (Regel 4): `CRAFTED` ersetzt "processed", `LEVEL_UP` bleibt. "gathered" und
## "processing_stopped" entfallen mit Gathering und Tick.

enum Kind {
	CRAFTED,
	LEVEL_UP,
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


## Ein Stück oder eine Menge wurde hergestellt: "+1x iron_hat (+30 XP)".
static func crafted(
	crafting_skill: Skills.SkillType, output_item_id: String, output_quantity: int, xp_reward: int
) -> GameEvent:
	return create(
		Kind.CRAFTED,
		crafting_skill,
		"+%dx %s (+%d XP)" % [output_quantity, output_item_id, xp_reward]
	)


## Der Skill hat ein neues Level erreicht: "smithing ist jetzt Level 2!". Schaltet das Level
## Inhalte frei, nennt `unlocked_names` sie: "jewelcrafting ist jetzt Level 5! Neu: Kreuz, Riegel".
static func level_up(
	leveled_skill: Skills.SkillType, new_level: int, unlocked_names: Array[String] = []
) -> GameEvent:
	var message := (
		"%s ist jetzt Level %d!" % [Skills.get_key_name(leveled_skill).to_lower(), new_level]
	)
	if not unlocked_names.is_empty():
		message += " Neu: %s" % ", ".join(unlocked_names)
	return create(Kind.LEVEL_UP, leveled_skill, message)
