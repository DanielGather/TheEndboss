class_name RelicEffectSet
extends RefCounted
## Die Relikte eines Dungeon-Laufs (PRD_Sockel_Praegen 4.4 und 7), wie `ArtworkEffectSet`: aus den
## geprägten Relikten der Items im aktiven Raster, entdoppelt nach ID (es wirkt nur der beste Wurf),
## ohne die, die nicht mehr auf ihr Item passen. Rein; während des Laufs unverändert. Der Bosskampf
## bekommt keins.

var relics: Array[ActiveRelic] = []


static func create_empty() -> RelicEffectSet:
	return RelicEffectSet.new()


## Entdoppelt die Kandidaten: Je ID wirkt der beste Wurf (bei Gleichstand der erste), die übrigen
## sind `DUPLICATE`. Nicht passende (`NO_ROOM`) bleiben, wie sie sind, und zählen nicht mit.
static func build(candidates: Array[ActiveRelic]) -> RelicEffectSet:
	var effect_set := RelicEffectSet.new()
	var best_by_id: Dictionary[String, ActiveRelic] = {}
	for candidate in candidates:
		effect_set.relics.append(candidate)
		if not candidate.is_active():
			continue
		var best: ActiveRelic = best_by_id.get(candidate.relic.id, null)
		if best == null:
			best_by_id[candidate.relic.id] = candidate
		elif candidate.get_quality() > best.get_quality():
			best.status = ActiveRelic.Status.DUPLICATE
			best_by_id[candidate.relic.id] = candidate
		else:
			candidate.status = ActiveRelic.Status.DUPLICATE
	return effect_set


## Die wirkenden Relikte.
func get_active() -> Array[ActiveRelic]:
	var active: Array[ActiveRelic] = []
	for relic in relics:
		if relic.is_active():
			active.append(relic)
	return active


## Addiert die Wirkung aller wirkenden Relikte auf `modifiers`. Relikte, die auf eine Fähigkeit
## warten, wirken mit: Ihre Werte greifen nur an dieser Fähigkeit, also erst, wenn sie im Lauf da
## ist.
func apply_to(modifiers: RunModifiers) -> void:
	for active in get_active():
		for effect in active.relic.effects:
			var modifier := effect as RelicModifierEffect
			if modifier != null:
				modifier.apply_to(modifiers, effect.resolve_value(active.rolls_t, active.relic))
