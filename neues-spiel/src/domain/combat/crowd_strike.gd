class_name CrowdStrike
extends RefCounted
## Was ein Feuerball in einer Menge von Gegnern bei einem Treffer anrichtet (`advanceProjectiles` in
## AbilityController.ts in TheIdle): der Treffer am getroffenen Gegner zuerst, danach der
## Flächenschaden der Explosion an den anderen im Radius; und ob der Feuerball danach weg ist (kein
## Durchschlag mehr übrig). Nach `create` nie verändert.

## Die Treffer, der direkte zuerst.
var hits: Array[AbilityHit]
## Ist der Feuerball nach diesem Treffer zu Ende (er schlägt ein)?
var ends_flight: bool


static func create(strike_hits: Array[AbilityHit], is_last_hit: bool) -> CrowdStrike:
	var strike := CrowdStrike.new()
	strike.hits = strike_hits
	strike.ends_flight = is_last_hit
	return strike
