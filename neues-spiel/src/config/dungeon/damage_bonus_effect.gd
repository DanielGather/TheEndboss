class_name DamageBonusEffect
extends AbilityUpgradeEffect
## Mehr Schaden in Prozent (`damageBonus`, Upgrade "Verstärkter Feuerball"). Stapel **addieren**
## sich und wirken einmal als Gesamtprozentsatz (2 mal 5 % = +10 %, nicht 1,05 mal 1,05): Beim
## Schaden gibt es keine Grenze wie bei der Abklingzeit, und "+5 % je Stapel" ist leichter zu
## verstehen.
##
## Seit dem PRD Stäbe/Runen/Passivbaum (5.4) auch ein Abzug (negativer Wert, der Preis einer Rune
## oder eines Schlüsselknotens) und auf Wunsch nur für Fähigkeiten mit bestimmten Tags. Die Summe
## aller Zuschläge und Abzüge fällt nie unter `UpgradeLimits.min_damage_factor`.

## Der größte Abzug in Prozent.
const MIN_PERCENT: float = -90.0
## Der größte Zuschlag in Prozent (seit PRD Barriere/Schwarzglut/Verderben 6.3 über 100: Schwere
## Glut Stufe 6 gibt +105 %).
const MAX_PERCENT: float = 200.0

@export_group("Schaden")
## Zuschlag in Prozent, additiv über alle Stapel; negativ = Abzug. Von −90 bis 200, nicht 0.
## Referenzwert (percent): 5.
@export var percent: float = 0.0
## Welche Fähigkeiten betroffen sind: mindestens ein Tag muss passen. 0 = alle (wie bisher).
## Beispiel: Projektil für „Schaden mit Geschossen“.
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
	tally.add_damage_bonus(percent)


func applies_to_tags(ability_tags: int) -> bool:
	return AbilityTag.matches_any(ability_tags, affected_tags)


func is_price() -> bool:
	return percent < 0.0


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_damage_bonus(percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	var is_in_range := is_finite(percent) and percent >= MIN_PERCENT and percent <= MAX_PERCENT
	if not is_in_range or percent == 0.0:
		problems.append(
			(
				"percent muss von %d bis %d liegen und nicht 0 sein (ist %s)."
				% [roundi(MIN_PERCENT), roundi(MAX_PERCENT), percent]
			)
		)
	return problems


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
