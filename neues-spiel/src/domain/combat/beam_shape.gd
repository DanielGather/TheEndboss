class_name BeamShape
extends RefCounted
## Was die Kanal-Runen am Glutstrahl ändern (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 2), im
## Dungeon und im Boss-Kampf gleich: schnelleres Aufheizen gegen weniger Reichweite (Bündelung) und
## Nebenstrahlen auf weitere Ziele (Streulicht). Die Summe der Effekte (`AbilityEffectTally`)
## füllt das Objekt; danach wird es nur gelesen. Ohne Rune ändert es nichts.

## Bündelung: So viel Prozent schneller heizt der Strahl auf, additiv.
var heat_speed_percent: float = 0.0
## Bündelung: Faktor auf die Reichweite (die Abzüge multiplizieren sich), 1 = unverändert.
var range_factor: float = 1.0
## Streulicht: So viele weitere Ziele trifft der Strahl zugleich; es gilt die stärkste Rune.
var split_count: int = 0
## Streulicht: Schaden eines Nebenstrahls in Prozent des Takts ohne Aufheizen.
var split_damage_percent: float = 0.0


## Faktor auf die Zeit des Aufheizens (1,3 = 30 % schneller).
func get_heat_rate() -> float:
	return 1.0 + heat_speed_percent / 100.0


## Faktor auf den Schaden eines Nebenstrahls (vor dem Krit).
func get_split_factor() -> float:
	return split_damage_percent / 100.0
