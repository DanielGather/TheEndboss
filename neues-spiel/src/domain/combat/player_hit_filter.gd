class_name PlayerHitFilter
extends RefCounted
## Entscheidet, ob der Treffer einer Mechanik die Figur erreicht (PRD Balancing-Simulation 2.2). Im
## Spiel setzt niemand einen Filter: Dort entscheidet die Position der Figur. Die Simulation setzt
## einen, der mit der Ausweich-Chance je Mechanik würfelt (`DodgeHitFilter`). Die Boss-Zustände und
## die Gegner im Dungeon (`EnemyHorde`) rufen ihn je Treffer, bevor sie den Schaden zusammenzählen
## und bevor Folgen eines Treffers (Seelenbrand, Geisterbrand) greifen. Basisklasse: lässt jeden
## Treffer durch.


## Der Schaden, der von diesem Treffer ankommt (0 = ausgewichen).
func filter(_mechanic: CombatMechanic.Kind, damage: float) -> float:
	return damage


## Der Schaden nach dem Filter. Ohne Filter, ohne Schaden und bei tödlichem Schaden eines
## Schadens-Checks (unendlich) bleibt er, wie er ist.
static func apply(
	hit_filter: PlayerHitFilter, mechanic: CombatMechanic.Kind, damage: float
) -> float:
	if hit_filter == null or damage <= 0.0 or is_inf(damage):
		return damage
	return hit_filter.filter(mechanic, damage)
