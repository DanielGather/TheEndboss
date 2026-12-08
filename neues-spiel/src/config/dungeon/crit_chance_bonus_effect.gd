class_name CritChanceBonusEffect
extends AbilityUpgradeEffect
## Mehr Krit-Chance der Fähigkeiten im Lauf (Karte "Scharfes Auge" in mehreren Seltenheiten). Stapel
## **addieren** sich in Prozentpunkten auf die Krit-Chance aus den Endwerten (5 % + 3 % = 8 %), bei
## höchstens 100 %. Gilt für alle Fähigkeiten (Regel 9), mit `affected_tags` nur für Fähigkeiten mit
## einem dieser Tags (PRD Karten 5.2, „Präzise Geschosse“).

@export_group("Krit-Chance")
## Zuschlag in Prozentpunkten (größer als 0, höchstens 100), additiv über alle Stapel. Beispiel: 3.
@export var percent: float = 0.0
## Welche Fähigkeiten betroffen sind: mindestens ein Tag muss passen. 0 = alle (ganzer Lauf).
@export_flags(
	"Projektil:1",
	"AOE:2",
	"Feuer:4",
	"Aura:8",
	"Bewegung:16",
	"Frost:32",
	"Blitz:64",
	"Kette:128",
	"Kanal:256",
	"Begleiter:512",
	"Falle:1024"
)
var affected_tags: int = 0


func accumulate_into(tally: AbilityEffectTally) -> void:
	if affected_tags == 0:
		tally.add_crit_chance_bonus(percent)
	else:
		tally.add_tagged_crit_chance_bonus(percent)


func applies_to_tags(ability_tags: int) -> bool:
	return AbilityTag.matches_any(ability_tags, affected_tags)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_crit_chance(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
