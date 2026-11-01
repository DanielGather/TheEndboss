class_name FlatDamageBonusEffect
extends AbilityUpgradeEffect
## Mehr Grundschaden (`flatDamageBonus`, Upgrade "Grundschaden erhöhen", "Variante A"): wird zum
## Grundschaden der Fähigkeit addiert, **bevor** die Skalierung mit `attack_damage` und ein
## Prozent-Zuschlag wirken. Ein höherer Grundschaden wirkt sich also auch verstärkt aus, wenn der
## Charakter viel Angriffsschaden hat. Stapel addieren sich.

@export_group("Schaden")
## Zuschlag auf den Grundschaden (in Schaden bei Basiswert des Angriffsschadens), größer als 0.
## Referenzwert (amount): 0.5.
@export var amount: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_flat_damage_bonus(amount)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_flat_damage_bonus(amount)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("amount", amount)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
