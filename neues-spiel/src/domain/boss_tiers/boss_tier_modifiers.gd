class_name BossTierModifiers
extends RefCounted
## Was eine Boss-Stufe am Kampf ändert (PRD Balancing-Leiter 7): die Kurven der Stufe mal die
## Schalter ihrer Affixe. Jeder Boss liest dieselben Felder. Nach `create` nie verändert; ohne
## Stufe (`neutral`) ist alles wie bisher.

## Faktor auf das Leben von Boss und Zielen.
var target_hp_multiplier: float = 1.0
## Faktor auf den Schaden aller Angriffe und Mechaniken (ohne Wut-Timer).
var damage_multiplier: float = 1.0
## Faktor auf Lauf-, Angriffs- und Geschosstempo des Bosses.
var speed_multiplier: float = 1.0
## Faktor auf Regeneration und Lebensraub der Figur.
var player_healing_multiplier: float = 1.0
## Faktor auf die Heilung des Bosses bei einem verfehlten Feuerball.
var miss_heal_multiplier: float = 1.0
## Wut-Timer: ab dieser Kampfzeit (Sekunden) steigt der Schaden; 0 = kein Timer.
var enrage_after_s: float = 0.0
## Wut-Timer: Prozent mehr Schaden je Sekunde nach `enrage_after_s`.
var enrage_damage_percent_per_s: float = 0.0
## Die aktiven Affixe in der Reihenfolge der Stufe.
var affixes: Array[BossAffixDef] = []


## Keine Stufe: alles neutral.
static func neutral() -> BossTierModifiers:
	return BossTierModifiers.new()


## Die Werte einer Stufe: die Faktoren der Kurven, mal die Faktoren jedes Affixes. Mehrere Wut-Timer
## ergeben den frühesten Beginn und den stärksten Anstieg.
static func create(
	hp_curve_factor: float,
	damage_curve_factor: float,
	speed_curve_factor: float,
	active_affixes: Array[BossAffixDef]
) -> BossTierModifiers:
	var modifiers := BossTierModifiers.new()
	modifiers.target_hp_multiplier = hp_curve_factor
	modifiers.damage_multiplier = damage_curve_factor
	modifiers.speed_multiplier = speed_curve_factor
	modifiers.affixes = active_affixes.duplicate()
	for affix in active_affixes:
		modifiers.target_hp_multiplier *= affix.target_hp_multiplier
		modifiers.damage_multiplier *= affix.damage_multiplier
		modifiers.speed_multiplier *= affix.speed_multiplier
		modifiers.player_healing_multiplier *= affix.player_healing_multiplier
		modifiers.miss_heal_multiplier *= affix.miss_heal_multiplier
		if affix.enrage_after_s > 0.0:
			modifiers.enrage_after_s = (
				affix.enrage_after_s
				if modifiers.enrage_after_s <= 0.0
				else minf(modifiers.enrage_after_s, affix.enrage_after_s)
			)
			modifiers.enrage_damage_percent_per_s = maxf(
				modifiers.enrage_damage_percent_per_s, affix.enrage_damage_percent_per_s
			)
	return modifiers


## Der Faktor auf den Schaden zu dieser Kampfzeit: der Stufe und, nach Beginn des Wut-Timers, je
## Sekunde `enrage_damage_percent_per_s` mehr.
func get_damage_multiplier_at(fight_time_s: float) -> float:
	if enrage_after_s <= 0.0 or fight_time_s <= enrage_after_s:
		return damage_multiplier
	var enrage_factor := 1.0 + (fight_time_s - enrage_after_s) * enrage_damage_percent_per_s / 100.0
	return damage_multiplier * enrage_factor
