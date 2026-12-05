class_name SupportTriggerShape
extends RefCounted
## Was die auslösenden Unterstützungs-Runen am Hauptzauber ändern (PRD Zauber, Auslöser,
## Runenwörter 5.4, Etappe 11), im Dungeon und im Boss-Kampf gleich: Widerhall (ein Krit trifft
## dasselbe Ziel noch einmal), Todesfunke (ein Kill löst eine Nova aus) und Überladung (jeder n-te
## Wurf stärker und größer). Sie passen zu jedem Zauber. Die Summe der Effekte
## (`AbilityEffectTally`) füllt das Objekt; danach wird es nur gelesen. Ohne Rune ändert es nichts.

## Widerhall: Anteil des Krit-Treffers in Prozent, mit dem er dasselbe Ziel noch einmal trifft;
## 0 = kein Widerhall.
var reverb_percent: float = 0.0
## Widerhall: höchstens so oft je Sekunde.
var reverb_per_second: int = 0
## Todesfunke: Schaden der Nova in Prozent eines Treffers des Zaubers; 0 = keine Nova.
var spark_percent: float = 0.0
## Todesfunke: Umkreis der Nova.
var spark_radius_px: float = 0.0
## Todesfunke: höchstens so viele Novas je Sekunde.
var spark_per_second: int = 0
## Überladung: jeder wievielte Wurf; 0 = keine Überladung.
var overcharge_every: int = 0
## Überladung: Schaden dieses Wurfs in Prozent (250 = das 2,5-Fache).
var overcharge_damage_percent: float = 100.0
## Überladung: Faktor auf die Flächen dieses Wurfs (2 = doppelt so groß).
var overcharge_size_factor: float = 1.0


func has_reverb() -> bool:
	return reverb_percent > 0.0 and reverb_per_second > 0


func has_death_spark() -> bool:
	return spark_percent > 0.0 and spark_radius_px > 0.0 and spark_per_second > 0


func has_overcharge() -> bool:
	return overcharge_every > 0
