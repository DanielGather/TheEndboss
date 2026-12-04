class_name ChainShape
extends RefCounted
## Was die Ketten-Runen am Kettenblitz ändern (PRD Kettenblitz/Pulsschlag 6, Etappe 7), im Dungeon
## und im Boss-Kampf gleich: weitere Sprünge (Verzweigung), Gabeln am ersten Einschlag (Gabelblitz)
## und Sprünge, die stärker statt schwächer werden (Überspannung). Die Summe der Effekte
## (`AbilityEffectTally`) füllt das Objekt; danach wird es nur gelesen. Ohne Rune ändert es nichts.

## Sprünge zusätzlich zu `ChainLightningConfig.jump_count` (Verzweigung), additiv.
var extra_jumps: int = 0
## So viele Gegner neben dem ersten Ziel trifft der erste Einschlag zusätzlich (Gabelblitz); jeder
## springt für sich weiter. Additiv.
var fork_count: int = 0
## Überspannung: Jeder Sprung macht so viel Prozent mehr als der vorige (statt
## `jump_damage_percent` des vorigen); 0 = ohne Überspannung.
var jump_growth_percent: float = 0.0
## Überspannung: Abzug vom ersten Treffer in Prozent (der Preis der Rune).
var first_hit_price_percent: float = 0.0


## Sprünge eines Wurfs mit diesem Kettenblitz.
func get_jump_count(config: ChainLightningConfig) -> int:
	return config.jump_count + extra_jumps


## Faktor eines Sprungs auf den Schaden des vorigen.
func get_jump_factor(config: ChainLightningConfig) -> float:
	if jump_growth_percent > 0.0:
		return 1.0 + jump_growth_percent / 100.0
	return config.jump_damage_percent / 100.0


## Faktor auf den ersten Treffer (und die Gabeln, die zu ihm gehören).
func get_first_hit_factor() -> float:
	return 1.0 - first_hit_price_percent / 100.0


## Faktor, um den ein erneuter Einschlag im selben Ziel (Boss-Kampf) je Sprung wächst: Mit
## Überspannung wächst er wie ein Sprung, sonst bleibt er gleich.
func get_repeat_growth() -> float:
	return 1.0 + jump_growth_percent / 100.0
