class_name LifestealCalc
extends RefCounted
## Die Heilung durch Lebensraub im Dungeon (PRD Fähigkeiten-Upgrades 10.2): Reine Rechnung
## (Regel 5). Das Heilbudget (`budget`) begrenzt, wie viel Lebensraub je Sekunde heilen darf; der
## Zustand dazu steht in `LifestealBudget`.


## Heilung eines Treffers: `damage mal lifesteal mal coefficient`, höchstens das Budget. Gibt die
## Heilung und das Budget danach zurück (es sinkt nur um die tatsächliche Heilung).
static func heal_for_hit(
	damage: float, lifesteal: float, coefficient: float, budget: float
) -> LifestealHeal:
	var wanted := maxf(damage, 0.0) * maxf(lifesteal, 0.0) * maxf(coefficient, 0.0)
	var healed := minf(wanted, maxf(budget, 0.0))
	return LifestealHeal.create(healed, maxf(budget, 0.0) - healed)
