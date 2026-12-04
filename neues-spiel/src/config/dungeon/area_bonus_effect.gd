class_name AreaBonusEffect
extends AbilityUpgradeEffect
## Größere Flächen (PRD Fähigkeiten-Upgrades 6, "Weite Flammen"): Stapel **addieren** sich und
## wirken einmal auf den Radius jeder Fähigkeit, die einen der `affected_tags` hat (Fläche, Aura).
## Der Feuerball hat keinen davon und bleibt unverändert. Wie `DamageBonusEffect` ohne
## exponentielles Wachstum.

@export_group("Fläche")
## Zuschlag in Prozent (größer als 0, höchstens 100), additiv über alle Stapel. Beispiel: 20.
@export var percent: float = 0.0
## Welche Fähigkeiten profitieren: mindestens ein Tag muss passen. Beispiel: Fläche + Aura.
@export_flags(
	"Projektil:1", "AOE:2", "Feuer:4", "Aura:8", "Bewegung:16", "Frost:32", "Blitz:64", "Kette:128"
)
var affected_tags: int = AbilityTag.Tag.AREA | AbilityTag.Tag.AURA


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_area_bonus(percent)


func applies_to_tags(ability_tags: int) -> bool:
	return AbilityTag.matches_any(ability_tags, affected_tags)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_area_bonus(percent)


func validate() -> Array[String]:
	var problems := _find_percent_problems(percent)
	if affected_tags == 0:
		problems.append("affected_tags fehlt (ohne Tag wirkt der Effekt auf nichts).")
	return problems


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
