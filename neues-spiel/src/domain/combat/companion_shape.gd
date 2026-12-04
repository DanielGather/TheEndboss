class_name CompanionShape
extends RefCounted
## Was die Begleiter-Runen an den Glutgeistern ändern (PRD Zauber, Auslöser, Runenwörter 4.6, Etappe
## 3), im Dungeon und im Boss-Kampf gleich: mehr Geister (Rudel) und frühes Erlöschen mit Explosion
## (Opferglut). Die Summe der Effekte (`AbilityEffectTally`) füllt das Objekt; danach wird es nur
## gelesen. Ohne Rune ändert es nichts.

## Rudel: So viele Geister mehr, additiv.
var extra_spirits: int = 0
## Opferglut: Lebensdauer eines Geists in Millisekunden; 0 = ohne Opferglut.
var burnout_lifetime_ms: float = 0.0
## Opferglut: Schaden der Explosion in Prozent eines Stoßes.
var burnout_percent: float = 0.0
## Opferglut: Umkreis der Explosion.
var burnout_radius_px: float = 0.0


## Explodieren die Geister beim Erlöschen (Opferglut)?
func has_burnout() -> bool:
	return burnout_lifetime_ms > 0.0


## Die Lebensdauer eines Geists: die der Config, mit Opferglut höchstens deren.
func get_lifetime_ms(config_lifetime_ms: float) -> float:
	return minf(config_lifetime_ms, burnout_lifetime_ms) if has_burnout() else config_lifetime_ms


## Faktor auf einen Stoß für die Explosion.
func get_burnout_factor() -> float:
	return burnout_percent / 100.0
