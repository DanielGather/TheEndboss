class_name CritDamageBonusEffect
extends AbilityUpgradeEffect
## Mehr Krit-Schaden der Fähigkeiten im Lauf (Karte "Tödliche Wucht" in mehreren Seltenheiten).
## Stapel **addieren** sich in Prozentpunkten auf den Krit-Schaden aus den Endwerten (200 % + 15 %
## = 215 %, also Faktor 2,15). Gilt für alle Fähigkeiten (Regel 9), mit `affected_tags` nur für
## Fähigkeiten mit einem dieser Tags (PRD Karten 5.2, „Glutfokus“).

@export_group("Krit-Schaden")
## Zuschlag in Prozentpunkten (größer als 0, höchstens 100), additiv über alle Stapel. Beispiel: 15.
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
		tally.add_crit_damage_bonus(percent)
	else:
		tally.tagged_crit_damage_bonus_percent += percent


func applies_to_tags(ability_tags: int) -> bool:
	return AbilityTag.matches_any(ability_tags, affected_tags)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_crit_damage(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
