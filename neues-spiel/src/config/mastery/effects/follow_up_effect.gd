class_name FollowUpEffect
extends AbilityUpgradeEffect
## Frostlanzen-Talent "Nachsetzen" (Rang 3, PRD Talentbäume der Zauber 7.1): Stirbt das erste Ziel
## einer Lanze kurz nach ihrem Treffer (durch was auch immer), ist die laufende Abklingzeit um einen
## Anteil kürzer, einmal je Wurf. Nur am Hauptzauber (der gebundene hat keine Abklingzeit).

@export_group("Nachsetzen")
## So lange nach dem Treffer zählt der Tod des ersten Ziels, in Millisekunden (größer als 0).
## Beispiel: 1000.
@export var window_ms: float = 1000.0
## Um so viel Prozent der übrigen Zeit wird die laufende Abklingzeit kürzer (größer als 0,
## höchstens 100). Beispiel: 50.
@export var cooldown_percent: float = 50.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.lance_talents
	talents.follow_up_window_ms = maxf(talents.follow_up_window_ms, window_ms)
	talents.follow_up_cooldown_percent = maxf(talents.follow_up_cooldown_percent, cooldown_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.frost_lance_talents.describe_follow_up(window_ms, cooldown_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("window_ms", window_ms)
	problems.append_array(_find_percent_problems(cooldown_percent))
	return problems
