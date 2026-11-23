class_name ItemRefinement
extends RefCounted
## Was eine Essenz einem Stück beim Schmieden gebracht hat (PRD Essenzen 2, 5): verstärkte Werte
## ("Veredelt") und Extra-Sockel. Liegt je Instanz in `MetaProgressionState.item_refinements`;
## Einschmelzen und Zerstören vergessen es. Nach `create` nie verändert.

## Bonus je verstärktem Wert (0,1 = +10 %), zusätzlich zu Qualität und Upgrade.
var stat_bonuses: Dictionary[Stats.StatKey, float] = {}
## Sockel zusätzlich zu denen aus Item-Art und Qualität.
var extra_sockets: int = 0


static func create(bonuses: Dictionary[Stats.StatKey, float], sockets: int = 0) -> ItemRefinement:
	assert(sockets >= 0, "Extra-Sockel sind nie negativ: %d" % sockets)
	var refinement := ItemRefinement.new()
	refinement.stat_bonuses = bonuses.duplicate()
	refinement.extra_sockets = sockets
	return refinement


## Bringt sie nichts (kein Wert, kein Sockel)?
func is_empty() -> bool:
	return stat_bonuses.is_empty() and extra_sockets == 0


## Die Boni als Werteblock (fehlende Werte 0).
func get_stat_bonus() -> StatBlock:
	return StatBlock.with_values(stat_bonuses)


func to_dict() -> Dictionary:
	var stats := {}
	for stat_key in stat_bonuses:
		stats[Stats.get_key_name(stat_key)] = stat_bonuses[stat_key]
	return {"stats": stats, "extra_sockets": extra_sockets}


## Aus dem Dokument; `null`, wenn Schlüssel, Werte-Namen oder Zahlen nicht passen.
static func from_dict(raw: Variant) -> ItemRefinement:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var document := raw as Dictionary
	if document.size() != 2 or not document.has("stats") or not document.has("extra_sockets"):
		return null
	var raw_sockets: Variant = document["extra_sockets"]
	if typeof(raw_sockets) not in [TYPE_INT, TYPE_FLOAT] or float(raw_sockets) < 0.0:
		return null
	if typeof(document["stats"]) != TYPE_DICTIONARY:
		return null
	var bonuses: Dictionary[Stats.StatKey, float] = {}
	var raw_stats := document["stats"] as Dictionary
	for stat_name: Variant in raw_stats:
		var key_index := Stats.StatKey.keys().find(stat_name)
		var raw_bonus: Variant = raw_stats[stat_name]
		if key_index < 0 or typeof(raw_bonus) not in [TYPE_INT, TYPE_FLOAT]:
			return null
		bonuses[key_index as Stats.StatKey] = float(raw_bonus)
	return create(bonuses, int(raw_sockets))
