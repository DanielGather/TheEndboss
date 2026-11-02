class_name RegenBonusEffect
extends AbilityUpgradeEffect
## Mehr Regeneration im Lauf (PRD Fähigkeiten-Upgrades 6, "Glutherz"): Stapel **addieren** sich
## und kommen zur Regeneration der Figur dazu. Die Heilung läuft wie jede andere durch `heal()`
## und wird von Geisterbrand gemindert. Erhöht nie das maximale Leben.

@export_group("Regeneration")
## Leben pro Sekunde je Stapel (größer als 0). Beispiel: 0,2.
@export var amount_per_s: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_regen_bonus(amount_per_s)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_regen_bonus(amount_per_s)


func validate() -> Array[String]:
	return ConfigChecks.find_positive_problems("amount_per_s", amount_per_s)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
