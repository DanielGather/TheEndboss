class_name CritFocusEffect
extends AbilityUpgradeEffect
## Schlüsselstein Kritischer Fokus (PRD Karten, Builds und Entwicklungen 10.3; Daniels Antworten
## vom 08.12.2026): Keine Krits mehr; jeder Punkt Krit-Chance gibt `points_per_crit_point` Punkte
## mehr Schaden auf jeden Treffer, also Faktor 1 + 3 × Krit-Chance (50 % → × 2,5). Der Krit-Schaden
## zählt nicht mehr. Der Faktor steht außerhalb der Grenze des Mehr-Topfs. Er beansprucht die
## Krit-Regel wie Kalte Präzision; mit einer Rune mit eigener Krit-Regel im Stab wird er gar nicht
## angeboten (`WaypointContext`).

@export_group("Krit")
## Punkte mehr Schaden je Punkt Krit-Chance (über 0). Beispiel: 3.
@export var points_per_crit_point: float = 3.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	if tally.claim_crit_rule(TradeShape.CritRule.FOCUS):
		tally.trade_shape.crit_focus_factor = maxf(
			tally.trade_shape.crit_focus_factor, points_per_crit_point
		)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_crit_focus(points_per_crit_point)


func validate() -> Array[String]:
	if not is_finite(points_per_crit_point) or points_per_crit_point <= 0.0:
		return ["points_per_crit_point muss über 0 liegen."] as Array[String]
	return [] as Array[String]


func stacks_with_copies() -> bool:
	return false
