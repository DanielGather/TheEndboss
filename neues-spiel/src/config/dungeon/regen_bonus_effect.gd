class_name RegenBonusEffect
extends AbilityUpgradeEffect
## Glutherz (PRD Fähigkeiten-Upgrades 6): Mehr Regeneration im Lauf und eine Sofortheilung bei der
## Wahl. Stapel **addieren** die Regeneration. Beide Heilungen laufen wie jede andere durch `heal()`
## und werden von Geisterbrand gemindert. Erhöht nie das maximale Leben.

@export_group("Regeneration")
## Leben pro Sekunde je Stapel (größer als 0). Beispiel: 0,2.
@export var amount_per_s: float = 0.0

@export_group("Sofortheilung")
## Anteil des fehlenden Lebens, der bei der Wahl sofort geheilt wird (0 bis 1). 0 = keine
## Sofortheilung. Beispiel: 0,25 = ein Viertel des fehlenden Lebens.
@export_range(0.0, 1.0, 0.01) var instant_heal_missing_fraction: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_regen_bonus(amount_per_s)


func get_instant_heal_missing_fraction() -> float:
	return instant_heal_missing_fraction


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_regen_bonus(amount_per_s, instant_heal_missing_fraction)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("amount_per_s", amount_per_s)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"instant_heal_missing_fraction", instant_heal_missing_fraction, 0.0, 1.0
		)
	)
	return problems


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
