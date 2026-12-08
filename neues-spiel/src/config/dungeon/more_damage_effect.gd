class_name MoreDamageEffect
extends AbilityUpgradeEffect
## „Mehr Schaden“ (PRD Karten, Builds und Entwicklungen 4.7): ein eigener Topf, in dem jeder Bonus
## **einzeln multipliziert** wird (30 % und 40 % mehr ergeben Faktor 1,3 × 1,4 = 1,82), anders als
## der erhöhte Schaden (`DamageBonusEffect`, alle Prozente in einem Topf). Nur epische und legendäre
## Karten, Pfade, Schlüsselsteine und Pakte. Alle zusammen höchstens
## `UpgradeLimits.max_more_damage_factor`.

## Der größte Bonus einer Quelle in Prozent.
const MAX_PERCENT: float = 200.0

@export_group("Schaden")
## Mehr Schaden in Prozent, größer als 0 und höchstens 200. Beispiel: 30 = Schaden × 1,3.
@export var percent: float = 0.0
## Welche Fähigkeiten betroffen sind: mindestens ein Tag muss passen. 0 = alle.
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
## Gilt nur, solange alle aktiven Fähigkeiten dasselbe Element haben (Reinheit, PRD Karten 5.4);
## die Welt lässt den Effekt sonst weg (`RunBuild.get_element_count`).
@export var requires_single_element: bool = false


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_more_damage(percent)


func applies_to_tags(ability_tags: int) -> bool:
	return AbilityTag.matches_any(ability_tags, affected_tags)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_more_damage(percent, requires_single_element)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(percent) or percent <= 0.0 or percent > MAX_PERCENT:
		problems.append(
			"percent muss größer als 0 und höchstens %d sein (ist %s)." % [MAX_PERCENT, percent]
		)
	return problems


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
