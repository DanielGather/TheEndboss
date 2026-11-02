class_name InstantHealEffect
extends AbilityUpgradeEffect
## Eine Sofortheilung als Ersatzkarte (PRD Fähigkeiten-Upgrades 4.5 und 10.3): Ist nichts anderes
## mehr ziehbar, heilt die Karte einen Teil des fehlenden Lebens. Eine Belohnung: Geisterbrand
## mindert sie nicht (`SOURCE_REWARD`).

@export_group("Heilung")
## Anteil des fehlenden Lebens, der sofort geheilt wird (größer als 0, höchstens 1). Beispiel: 0,5.
@export_range(0.01, 1.0, 0.01) var missing_fraction: float = 0.5


func accumulate_into(_tally: AbilityEffectTally) -> void:
	pass


func get_instant_heal_missing_fraction() -> float:
	return missing_fraction


func get_heal_source() -> StringName:
	return PlayerVitals.SOURCE_REWARD


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_instant_heal(missing_fraction)


func validate() -> Array[String]:
	return ConfigChecks.find_range_problems("missing_fraction", missing_fraction, 0.01, 1.0)
