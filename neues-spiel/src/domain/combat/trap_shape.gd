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


## Zündet eine Mine weitere (Kettenzündung)?
func has_chain_fuse() -> bool:
	return chain_radius_px > 0.0


## Faktor auf den Schaden einer Mine: mit Zuschlag, wenn eine andere sie gezündet hat.
func get_damage_factor(is_chained: bool) -> float:
	return 1.0 + chain_bonus_percent / 100.0 if is_chained else 1.0
