class_name BossAffixDef
extends Resource
## Eine Verschärfung eines Boss-Kampfs (PRD Balancing-Leiter 7.2), ab Boss-Stufe 2 aktiv. Ein Affix
## setzt einen oder mehrere allgemeine Schalter, die jeder Boss kennt; alle stehen auf "neutral",
## bis ein Affix sie ändert. Welche Affixe auf welcher Stufe gelten, steht fest in der
## `BossTierConfig` des Bosses.

@export_group("Anzeige")
## Eindeutige ID im Pool. Beispiel: "armored".
@export var id: String = ""
## Name in Boss-Auswahl und Regeln-Fenster. Beispiel: "Gepanzert".
@export var display_name: String = ""
## Symbol (Emoji oder Zeichen, wie bei Talenten). Beispiel: "🛡".
@export var icon: String = ""
## Beschreibung im Tooltip. Beispiel: "Boss und Ziele haben 40 % mehr Leben."
@export_multiline var description: String = ""

@export_group("Wirkung")
## Faktor auf das Leben des Bosses und seiner Ziele (größer als 0, 1 = neutral). Beispiel: 1,4.
@export var target_hp_multiplier: float = 1.0
## Faktor auf den Schaden aller Angriffe und Mechaniken (größer als 0, 1 = neutral). Beispiel: 1,25.
@export var damage_multiplier: float = 1.0
## Faktor auf Lauf-, Angriffs- und Geschosstempo des Bosses (größer als 0, 1 = neutral). Beispiel:
## 1,15.
@export var speed_multiplier: float = 1.0
## Faktor auf Regeneration und Lebensraub der Figur (0 bis 1, 1 = neutral). Beispiel: 0,5.
@export var player_healing_multiplier: float = 1.0
## Faktor auf die Heilung des Bosses bei einem verfehlten Feuerball (mindestens 0, 1 = neutral).
## Beispiel: 2 = doppelt.
@export var miss_heal_multiplier: float = 1.0
## Wut-Timer: Ab dieser Kampfzeit in Sekunden steigt der Schaden des Bosses stetig; 0 = kein Timer.
## Beispiel: 90.
@export var enrage_after_s: float = 0.0
## Wut-Timer: so viel Prozent mehr Schaden je Sekunde nach `enrage_after_s` (mindestens 0).
## Beispiel: 2 = nach 10 s Wut +20 %.
@export var enrage_damage_percent_per_s: float = 0.0

@export_group("Beute")
## Als Bedingung (PRD Boss-Bedingungen): so viel Prozent mehr Materialmenge, Runen- und
## Unikat-Chance (mindestens 0). Beispiel: 20.
@export var loot_bonus_percent: float = 0.0

@export_group("Spielerstärke (Balancing)")
## Wie viel mehr Stärke der Kampf mit diesem Affix verlangt: Faktor auf die Zielstärke der Stufe
## (größer als 0). Beispiel: 1,15 = 15 % mehr.
@export var power_weight: float = 1.1


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for text_name: String in ["id", "display_name", "icon", "description"]:
		var text: String = get(text_name)
		if text.strip_edges().is_empty():
			problems.append("%s fehlt." % text_name)
	for factor_name: String in [
		"target_hp_multiplier", "damage_multiplier", "speed_multiplier", "power_weight"
	]:
		var factor: float = get(factor_name)
		problems.append_array(ConfigChecks.find_positive_problems(factor_name, factor))
	problems.append_array(
		ConfigChecks.find_range_problems(
			"player_healing_multiplier", player_healing_multiplier, 0.0, 1.0
		)
	)
	for value_name: String in [
		"miss_heal_multiplier",
		"enrage_after_s",
		"enrage_damage_percent_per_s",
		"loot_bonus_percent"
	]:
		var value: float = get(value_name)
		problems.append_array(ConfigChecks.find_non_negative_problems(value_name, value))
	return problems
