class_name QualityRoll
extends RefCounted
## Der Wurf des Kunstwerk-Effekts (PRD Crafting-Qualität 3). Eine reine Funktion ohne eigenen
## Zufall: Der Zufallswert kommt als Parameter (Regel 5). Seit dem Item-Umbau (PRD Item-Affixe 5)
## würfelt kein Rezept mehr eine Qualität; die Stufe eines Fundes zieht `GearFind`, den Effekt eines
## Kunstwerks zieht es hier.


## Der Effekt zu einem Zufallswert von 0 bis unter 1, nach Gewicht, in der Reihenfolge des Pools.
static func draw_effect(pool: ArtworkEffectPool, random_value: float) -> String:
	var target_weight := random_value * pool.get_total_weight()
	var upper_bound := 0.0
	for entry in pool.entries:
		upper_bound += entry.weight
		if target_weight < upper_bound:
			return entry.effect.id
	return pool.entries[pool.entries.size() - 1].effect.id
