class_name TaggedNoCritEffect
extends AbilityUpgradeEffect
## „Nie kritisch“ ohne Schadens-Zuschlag und nur für Zauber mit bestimmten Tags: der Preis der
## Splitterhandschuhe (PRD Boss-Ressourcen und Unikate 5.2: Zauber mit Geschossen treffen nie
## kritisch). Beansprucht die Krit-Regel wie Kalte Präzision (`NoCritEffect`); es gilt die vordere.
## Weil die Effekte der Unikate vor den Runen stehen, wirkt Alles auf Krit danach bei diesen Zaubern
## nicht. Krit-Chance und Krit-Schaden bleiben für Zauber ohne diese Tags.

## Für Zauber mit mindestens einem dieser Tags (`AbilityTag`-Bitfeld, Pflicht). Beispiel:
## Projektil.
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
var affected_tags: int = AbilityTag.Tag.PROJECTILE
## Der Text im Level-up-Overlay und in Übersichten.
@export var strength_text: String = "Trifft nie kritisch"


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.claim_crit_rule(TradeShape.CritRule.NO_CRIT)


func applies_to_tags(ability_tags: int) -> bool:
	return AbilityTag.matches_any(ability_tags, affected_tags)


func is_price() -> bool:
	return true


func describe_strength(_texts: UpgradeStrengthTexts) -> String:
	return strength_text


func validate() -> Array[String]:
	var problems: Array[String] = []
	if affected_tags == 0:
		problems.append("affected_tags fehlt (ohne Tag wirkt der Effekt auf nichts).")
	if strength_text.strip_edges().is_empty():
		problems.append("strength_text fehlt.")
	return problems
