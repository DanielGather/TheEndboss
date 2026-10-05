class_name WarlockAbilityTick
extends RefCounted
## Das Ergebnis eines Schritts einer Fähigkeit des Warlock (der Rückgabewert von `updateFrostbolts`,
## `updateWaterWaves` und `updateBlizzard` in warlock.behavior.ts in TheIdle, dazu der Aufruf von
## `triggerCast`, der dort mitten in der Fähigkeit geschah): wie viel Schaden die Figur nimmt und ob
## die Fähigkeit in diesem Schritt ausgelöst hat (der Boss zaubert dann). Ein Wertobjekt.

## Der Schaden an der Figur in diesem Schritt (0, wenn nichts traf).
var damage_to_player: float
## Hat die Fähigkeit in diesem Schritt ein neues Geschoss oder eine neue Welle ausgelöst?
var did_cast: bool


static func create(damage: float, cast: bool) -> WarlockAbilityTick:
	assert(damage >= 0.0, "Schaden ist nicht negativ: %f" % damage)
	var tick := WarlockAbilityTick.new()
	tick.damage_to_player = damage
	tick.did_cast = cast
	return tick
