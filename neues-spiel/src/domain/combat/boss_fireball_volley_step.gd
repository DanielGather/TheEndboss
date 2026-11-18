class_name BossFireballVolleyStep
extends RefCounted
## Was in einem Frame der Feuerbälle geschah (`BossFireballVolley.advance`): die Ereignisse in ihrer
## Reihenfolge und die Zwillinge, die jetzt losfliegen.

## Art eines Ereignisses.
enum Kind {
	## Ein Feuerball schlägt ein (am Ziel oder am Rand der Arena), nur zum Zeigen.
	IMPACT,
	## Ein Feuerball trifft ein Ziel.
	HIT,
	## Ein Kunstwerk- oder Schlüsselknoten-Effekt trifft (Zwilling, Explosion), ohne
	## Fehlschuss-Folgen.
	EFFECT_HIT,
	## Ein Feuerball verlässt die Arena, ohne zu treffen.
	MISS,
}

## Die Ereignisse in ihrer Reihenfolge.
var events: Array[Event] = []
## Die Zwillinge, die in diesem Frame losfliegen.
var released_flights: Array[FireballFlight] = []


## Ein Ereignis: wo, mit welchem Wurf, welchem Anteil des Lebensraubs und an welchem Ziel (je nach
## Art).
class Event:
	var kind: Kind
	var position: Vector2
	var damage_roll: DamageRoll = null
	var lifesteal_coefficient: float = 1.0
	var target_id: int = -1


func add_impact(at: Vector2) -> void:
	_add(Kind.IMPACT, at)


func add_hit(at: Vector2, roll: DamageRoll, target_id: int) -> void:
	var event := _add(Kind.HIT, at)
	event.damage_roll = roll
	event.target_id = target_id


func add_effect_hit(
	at: Vector2, roll: DamageRoll, lifesteal_coefficient: float, target_id: int
) -> void:
	var event := _add(Kind.EFFECT_HIT, at)
	event.damage_roll = roll
	event.lifesteal_coefficient = lifesteal_coefficient
	event.target_id = target_id


func add_miss(at: Vector2) -> void:
	_add(Kind.MISS, at)


func _add(kind: Kind, at: Vector2) -> Event:
	var event := Event.new()
	event.kind = kind
	event.position = at
	events.append(event)
	return event
