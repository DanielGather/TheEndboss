class_name ArtworkEffectPool
extends Resource
## Der Pool, aus dem ein neues Kunstwerk seinen einen Effekt zieht (PRD Crafting-Qualität 5.1).
## Die Ziehung selbst kommt in einer späteren Etappe in die Domain.

## Alle Effekte mit Gewicht. Jeder Effekt höchstens einmal.
@export var entries: Array[ArtworkEffectPoolEntry] = []


## Der Effekt mit dieser Kennung, oder null, wenn der Pool ihn nicht kennt.
func get_effect(effect_id: String) -> ArtworkEffectDef:
	for entry in entries:
		if entry != null and entry.effect != null and entry.effect.id == effect_id:
			return entry.effect
	return null


## Die Chance dieses Effekts bei einer Ziehung (Gewicht durch Summe der Gewichte, 0 bis 1); 0, wenn
## der Pool ihn nicht kennt.
func get_chance(effect_id: String) -> float:
	var total_weight := get_total_weight()
	for entry in entries:
		if entry != null and entry.effect != null and entry.effect.id == effect_id:
			return float(entry.weight) / total_weight if total_weight > 0 else 0.0
	return 0.0


## Die Summe aller Gewichte.
func get_total_weight() -> int:
	var total_weight := 0
	for entry in entries:
		if entry != null:
			total_weight += entry.weight
	return total_weight


## Prüft sich selbst und alle Effekte (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if entries.is_empty():
		problems.append("entries darf nicht leer sein, ein Kunstwerk braucht einen Effekt.")
	var seen_ids: Dictionary[String, bool] = {}
	for entry_index in entries.size():
		var entry := entries[entry_index]
		if entry == null or entry.effect == null:
			problems.append("entries[%d]: effect fehlt." % entry_index)
			continue
		var prefix := 'Effekt "%s"' % entry.effect.id
		for effect_problem in entry.effect.validate():
			problems.append("%s: %s" % [prefix, effect_problem])
		if entry.weight < 1:
			problems.append("%s: weight muss mindestens 1 sein (ist %d)." % [prefix, entry.weight])
		if seen_ids.has(entry.effect.id):
			problems.append("%s ist doppelt im Pool." % prefix)
		seen_ids[entry.effect.id] = true
	return problems
