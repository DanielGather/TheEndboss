class_name CardHitRules
extends RefCounted
## Was die Bedingungs-Karten (PRD Karten, Builds und Entwicklungen 5.3) am einzelnen Treffer ändern,
## aufsummiert aus den gewählten `CardHitRuleEffect`. Angewandt werden sie erst am Treffer
## (`CardHitEffects`), weil sie vom Ziel abhängen (brennend, geschockt, wenig Leben, erster
## Treffer).

## Erhöhter Schaden gegen brennende Gegner in Prozent (Schwelbrand), zählt in den Topf „erhöht“.
var burning_damage_percent: float = 0.0
## Erhöhter Schaden gegen Gegner unter `low_life_threshold` in Prozent (Hinrichtung).
var low_life_damage_percent: float = 0.0
## Die Lebensschwelle der Hinrichtung (Anteil 0 bis 1; die höchste gewählte gilt).
var low_life_threshold: float = 0.0
## Zusätzliche Krit-Chance gegen geschockte Gegner (Anteil, Spannungsspitze).
var shocked_crit_chance: float = 0.0
## Ist der erste Treffer auf jeden Gegner kritisch (Auftakt)?
var first_hit_crits: bool = false
## Faktor auf die Zustandsstärke bei kritischen Treffern (Funkenzünder; 1 = unverändert).
var crit_status_factor: float = 1.0
## Faktor auf den Lebensraub bei kritischen Treffern (Lebensfunke; 1 = unverändert).
var crit_lifesteal_factor: float = 1.0
## Erhöhter Schaden gegen Eingefrorene in Prozent (Frostbiss).
var frozen_damage_percent: float = 0.0
## Krit-Schaden gegen Eingefrorene als Anteil (Sprödbruch: 0,5 = 50 Punkte).
var frozen_crit_damage: float = 0.0


## Gibt es überhaupt eine Regel? Ohne Regel bleibt jeder Treffer, wie er ist.
func is_empty() -> bool:
	return (
		burning_damage_percent == 0.0
		and frozen_damage_percent == 0.0
		and frozen_crit_damage == 0.0
		and low_life_damage_percent == 0.0
		and shocked_crit_chance == 0.0
		and not first_hit_crits
		and crit_status_factor == 1.0
		and crit_lifesteal_factor == 1.0
	)
