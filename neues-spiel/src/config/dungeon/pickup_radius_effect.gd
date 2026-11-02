class_name PickupRadiusEffect
extends AbilityUpgradeEffect
## Größerer Aufsammelradius für EXP-Orbs (PRD Fähigkeiten-Upgrades 6, "Magnetismus"): Stapel
## **addieren** sich und wirken einmal auf `ExpOrbLootConfig.pickup_radius_px`. Gilt für den ganzen
## Lauf, nicht für eine Fähigkeit.

@export_group("Radius")
## Zuschlag in Prozent (größer als 0, höchstens 100), additiv über alle Stapel. Beispiel: 30.
@export var percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_pickup_radius_bonus(percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_pickup_radius(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
