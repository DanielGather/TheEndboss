class_name AreaBonusEffect
extends AbilityUpgradeEffect
## Größere Flächen (PRD Fähigkeiten-Upgrades 6, "Weite Flammen"): Stapel **addieren** sich und
## wirken einmal auf den Radius jeder Fähigkeit, die einen der `affected_tags` hat (Fläche, Aura).
## Der Feuerball hat keinen davon und bleibt unverändert. Wie `DamageBonusEffect` ohne
## exponentielles Wachstum.
##
## Seit dem PRD Kettenblitz/Pulsschlag (6, Etappe 8) auch ein Abzug (negativer Wert, der
## Radius-Preis der Runen Sammellinse und Pulsieren). Die Summe aller Zuschläge und Abzüge senkt
## den Radius nie unter `UpgradeLimits.min_area_factor`.

## Der größte Abzug in Prozent.
const MIN_PERCENT: float = -90.0
## Der größte Zuschlag in Prozent (seit PRD Barriere/Schwarzglut/Verderben 6.3 über 100: Ausdehnung
## Stufe 6 gibt +105 %).
const MAX_PERCENT: float = 200.0

@export_group("Fläche")
## Zuschlag in Prozent, additiv über alle Stapel; negativ = Abzug. Von −90 bis 200, nicht 0.
## Beispiel: 20.
@export var percent: float = 0.0
## Welche Fähigkeiten profitieren: mindestens ein Tag muss passen. Beispiel: Fläche + Aura.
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
var affected_tags: int = AbilityTag.Tag.AREA | AbilityTag.Tag.AURA


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_area_bonus(percent)


func applies_to_tags(ability_tags: int) -> bool:
	return AbilityTag.matches_any(ability_tags, affected_tags)


func is_price() -> bool:
	return percent < 0.0


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_area_bonus(percent)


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
	if affected_tags == 0:
		problems.append("affected_tags fehlt (ohne Tag wirkt der Effekt auf nichts).")
	return problems


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
