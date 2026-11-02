class_name HealingCalc
extends RefCounted
## Die Heilung nach Abzug der Heilungsreduktion (PRD Fähigkeiten-Upgrades 10.3). Reine Rechnung
## (Regel 5): `tatsächliche Heilung = Menge mal (1 - stärkste aktive Reduktion)`. Mehrere
## Reduktionen derselben Art stapeln sich nicht (das regelt `PlayerDebuffs`); hier gilt immer die
## stärkste der übergebenen.


## Die Menge nach Abzug der stärksten Reduktion in `active_reductions` (je 0 bis 1). Ohne Reduktion
## unverändert; auch bei einer Reduktion von 1 nie unter 0.
static func apply(amount: float, active_reductions: Array[float]) -> float:
	var strongest := 0.0
	for reduction in active_reductions:
		strongest = maxf(strongest, reduction)
	return maxf(amount, 0.0) * (1.0 - clampf(strongest, 0.0, 1.0))
