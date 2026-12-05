class_name StaffRuneRule
extends PassiveRuleDef
## Regeln der Figur am Stab und an den Runen (Runenmeister und Seelenrufer, PRD Zauber, Auslöser,
## Runenwörter 4.8). Sie wirken, wo der Stab aufgebaut, verschmolzen oder verderbt wird
## (`StaffRuneRules`, von `GameState` aus den vergebenen Knoten gebaut), der Schaden je wirkender
## Rune als Schadens-Regel je Treffer (`CharacterRules`). Ein Knoten setzt meist ein Feld; mehrere
## Regeln zählen zusammen.

@export_group("Handwerk")
## Verschmelzen kostet kein Material (die Juwelier-EP gibt es weiter).
@export var free_merge: bool = false
## Verderben zerbricht keine Rune mehr: Der Ausgang „Zerbricht“ wird zu „Nichts“.
@export var corruption_never_shatters: bool = false

@export_group("Schaden")
## So viel Prozent mehr Schaden je wirkender Unterstützungs-Rune im Stab (ab 0). Beispiel: 5.
@export var damage_percent_per_active_rune: float = 0.0

@export_group("Preise")
## Um so viel Prozent sind die Preise der Runen auf die Abklingzeit kleiner (0 bis 100). Beispiel:
## 20 (ein Fünftel).
@export var cooldown_price_reduction_percent: float = 0.0
## Um so viel Prozent sind die Preise der Runen auf den Schaden kleiner (0 bis 100). Beispiel: 20.
@export var damage_price_reduction_percent: float = 0.0

@export_group("Plätze")
## So viele Plätze für Unterstützungs-Runen mehr in jedem Stab, auch über
## `StaffConfig.max_support_slots` hinaus (ab 0). Beispiel: 1 (Fünfter Platz).
@export var extra_support_slots: int = 0

@export_group("Verderbnis")
## Zweischneidige Zusatzboni verlieren ihren Nachteil (`CorruptionBonusDef.tamed`, Gebändigte
## Glut).
@export var tames_corruption: bool = false

@export_group("Runenwörter")
## Um so viele Stufen höher zählen Runenwörter (ab 0; wirkt, sobald es Runenwörter gibt, PRD 6).
## Beispiel: 1.
@export var rune_word_level_bonus: int = 0

@export_group("Begleiter")
## Erbe (Seelenrufer): Diese Unterstützungs-Runen passen auch zu Begleitern, obwohl ihre Tags es
## nicht tun (IDs im Runen-Katalog; leer = kein Erbe). Was sie an den Geistern tun, steht in
## `CompanionShape`.
@export var inherited_rune_ids: Array[StringName] = []


func validate() -> Array[String]:
	var problems: Array[String] = []
	for field_name: String in [
		"damage_percent_per_active_rune",
		"cooldown_price_reduction_percent",
		"damage_price_reduction_percent",
	]:
		problems.append_array(ConfigChecks.find_non_negative_problems(field_name, get(field_name)))
	for field_name: String in [
		"cooldown_price_reduction_percent", "damage_price_reduction_percent"
	]:
		if float(get(field_name)) > 100.0:
			problems.append("%s darf höchstens 100 sein." % field_name)
	if extra_support_slots < 0 or rune_word_level_bonus < 0:
		problems.append("extra_support_slots und rune_word_level_bonus dürfen nicht negativ sein.")
	if not _gives_anything():
		problems.append("gibt nichts (alle Werte leer).")
	return problems


func _gives_anything() -> bool:
	return (
		free_merge
		or corruption_never_shatters
		or tames_corruption
		or damage_percent_per_active_rune > 0.0
		or cooldown_price_reduction_percent > 0.0
		or damage_price_reduction_percent > 0.0
		or extra_support_slots > 0
		or rune_word_level_bonus > 0
		or not inherited_rune_ids.is_empty()
	)
