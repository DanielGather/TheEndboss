class_name CooldownReductionEffect
extends AbilityUpgradeEffect
## Kürzere Abklingzeit (`cooldownReduction`, Upgrade "Schnellere Zauber"): jeder Stapel verkürzt die
## verbleibende Abklingzeit um `percent`. Stapel **multiplizieren** sich (zwei Stapel mit 50 %
## ergeben 25 % der Zeit), damit sie nie unter 0 fällt.

@export_group("Abklingzeit")
## Verkürzung in Prozent (größer als 0, höchstens 100), multiplikativ auf die verbleibende
## Abklingzeit. Referenzwert (percent): 5.
@export var percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_cooldown_reduction(percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_cooldown_reduction(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
