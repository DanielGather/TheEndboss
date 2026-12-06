class_name RolledAffix
extends RefCounted
## Ein gewürfelter Platz eines Stücks (PRD Item-Affixe 4.1): welcher Affix, in welchem Tier und wie
## gut der Wurf im Bereich dieses Tiers war. Gespeichert wird nur der normierte Wurf `roll_t`; der
## Wert ergibt sich immer neu aus der Config (`GearAffixValues`), so passen sich alle Stücke an,
## wenn sich ein Bereich ändert. Nach `create` nie verändert.

## Der Tier eines Stückzahl-Affixes: Er hat keinen.
const NO_TIER: int = 0

## Die ID des Affixes in der `GearAffixConfig`.
var affix_id: StringName = &""
## Der Tier von 1 (bester) bis 6, oder `NO_TIER`.
var tier: int = NO_TIER
## Der Wurf im Bereich des Tiers von 0 (kleinster Wert) bis 1 (größter).
var roll_t: float = 0.0


static func create(rolled_affix_id: StringName, rolled_tier: int, rolled_t: float) -> RolledAffix:
	assert(rolled_affix_id != &"", "Ein gewürfelter Affix braucht eine ID.")
	assert(
		rolled_tier >= NO_TIER and rolled_tier <= GearAffixDef.TIER_COUNT,
		"Tier muss 0 bis %d sein: %d" % [GearAffixDef.TIER_COUNT, rolled_tier]
	)
	assert(rolled_t >= 0.0 and rolled_t <= 1.0, "Der Wurf muss von 0 bis 1 liegen: %s" % rolled_t)
	var rolled := RolledAffix.new()
	rolled.affix_id = rolled_affix_id
	rolled.tier = rolled_tier
	rolled.roll_t = rolled_t
	return rolled


func to_dict() -> Dictionary:
	return {"affix": String(affix_id), "tier": tier, "t": roll_t}


## Aus dem Dokument; `null`, wenn Schlüssel oder Werte nicht passen. Ob es den Affix gibt, prüft
## der `SaveContentCheck`.
static func from_dict(raw: Variant) -> RolledAffix:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var document := raw as Dictionary
	if document.size() != 3 or not document.has_all(["affix", "tier", "t"]):
		return null
	var raw_id: Variant = document["affix"]
	var raw_tier: Variant = document["tier"]
	var raw_t: Variant = document["t"]
	if typeof(raw_id) != TYPE_STRING or (raw_id as String).is_empty():
		return null
	if typeof(raw_tier) not in [TYPE_INT, TYPE_FLOAT] or float(raw_tier) != floorf(float(raw_tier)):
		return null
	if int(raw_tier) < NO_TIER or int(raw_tier) > GearAffixDef.TIER_COUNT:
		return null
	if typeof(raw_t) not in [TYPE_INT, TYPE_FLOAT] or float(raw_t) < 0.0 or float(raw_t) > 1.0:
		return null
	return create(StringName(raw_id as String), int(raw_tier), float(raw_t))
