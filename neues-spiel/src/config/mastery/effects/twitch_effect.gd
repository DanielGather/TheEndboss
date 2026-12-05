class_name TwitchEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Nachzucken" (Rang 3 nach Erdung, PRD Talentbäume der Zauber 5): Jeder Gegner,
## den die Kette trifft, zuckt nach einer Zeit noch einmal mit einem Teil dieses Treffers
## (`ChainTwitches`). Das Zucken ist ein Takt: Es legt keinen Zustand auf und zählt für Auslöser je
## Treffer nicht; ein Kill durch Zucken ist ein Kill des Kettenblitzes.

@export_group("Nachzucken")
## Zeit bis zum Zucken in Millisekunden (größer als 0). Beispiel: 1000 = 1 s.
@export var delay_ms: float = 1000.0
## Schaden des Zuckens in Prozent des Treffers (größer als 0, höchstens 100). Beispiel: 20.
@export var damage_percent: float = 20.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.twitch_delay_ms = delay_ms
	talents.twitch_percent = maxf(talents.twitch_percent, damage_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_twitch(delay_ms, damage_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("delay_ms", delay_ms)
	problems.append_array(_find_percent_problems(damage_percent))
	return problems
