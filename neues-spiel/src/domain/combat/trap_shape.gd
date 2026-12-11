class_name TrapShape
extends RefCounted
## Was die Fallen-Runen an der Runenmine ändern (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe 4),
## im Dungeon und im Boss-Kampf gleich: Kettenzündung (eine explodierende Mine zündet Minen im
## Umkreis, die so gezündeten machen mehr Schaden). Die Summe der Effekte (`AbilityEffectTally`)
## füllt das Objekt; danach wird es nur gelesen. Ohne Rune ändert es nichts.

## Kettenzündung: Umkreis, in dem eine explodierende Mine weitere zündet; 0 = keine Kette.
var chain_radius_px: float = 0.0
## Kettenzündung: so viel Prozent mehr Schaden macht eine so gezündete Mine.
var chain_bonus_percent: float = 0.0
## Zauberkarte Scharfmachen (PRD Karten, Builds und Entwicklungen 9.2): Zeit bis scharf in Prozent,
## negativ = kürzer; nie unter 10 % der Grundzeit.
var arm_time_percent: float = 0.0
## Fallenvorrat (Mechanik-Karte, PRD Karten 7): so viele Fallen mehr dürfen liegen; Engführung zieht
## ab (nie unter eine).
var extra_traps: int = 0
## Minenleger (Mechanik-Karte): Jeder Blink legt eine Falle am Startpunkt.
var lays_on_blink: bool = false


## Zündet eine Mine weitere (Kettenzündung)?
func has_chain_fuse() -> bool:
	return chain_radius_px > 0.0


## Faktor auf die Zeit, bis eine Mine scharf ist (Scharfmachen; mindestens 0,1).
func get_arm_factor() -> float:
	return maxf(0.1, 1.0 + arm_time_percent / 100.0)


## Faktor auf den Schaden einer Mine: mit Zuschlag, wenn eine andere sie gezündet hat.
func get_damage_factor(is_chained: bool) -> float:
	return 1.0 + chain_bonus_percent / 100.0 if is_chained else 1.0
