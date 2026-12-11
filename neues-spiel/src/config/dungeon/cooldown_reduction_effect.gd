class_name CooldownReductionEffect
extends AbilityUpgradeEffect
## Kürzere Abklingzeit (`cooldownReduction`, Upgrade "Schnellere Zauber"): jeder Stapel verkürzt die
## verbleibende Abklingzeit um `percent`. Wie sich Stapel verbinden, sagt `stacking`; eine
## Untergrenze für alles zusammen setzt `UpgradeLimits.min_cooldown_multiplier`. Mit `affected_tags`
## gilt sie nur für Fähigkeiten mit einem dieser Tags (PRD Karten 5.2, „Taktwerk“).

## Wie sich mehrere Stapel verbinden (`stacking` in PRD_Dungeon_Skalierung 12).
enum Stacking {
	## Jeder Stapel wirkt auf die verbleibende Zeit (zwei Stapel mit 50 % ergeben 25 % der Zeit).
	MULTIPLICATIVE,
	## Die Prozente addieren sich (zwei Stapel mit 20 % ergeben 60 % der Zeit, nie unter 0).
	ADDITIVE,
}

@export_group("Abklingzeit")
## Verkürzung in Prozent (größer als 0, höchstens 100), multiplikativ auf die verbleibende
## Abklingzeit. Referenzwert (percent): 5.
@export var percent: float = 0.0
## Wie sich mehrere Stapel dieser Option verbinden. Referenz: `MULTIPLICATIVE`.
@export var stacking: Stacking = Stacking.MULTIPLICATIVE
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
	tally.add_cooldown_reduction(percent, stacking)


func applies_to_tags(ability_tags: int) -> bool:
	return AbilityTag.matches_any(ability_tags, affected_tags)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_cooldown_reduction(percent)


func validate() -> Array[String]:
	return _find_percent_problems(percent)


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
