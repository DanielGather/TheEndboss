class_name FlightFixture
extends RefCounted
## Test-Hilfe für die Tests von `FireballFlight`: die Zahlen der echten Configs (Arena 1800 x 1013,
## Rand 30, Trefferradius 22,5, Geschwindigkeit 700) und kurze Konstruktoren für Würfe, Feuerbälle
## und Ziele.

const ARENA: Vector2 = Vector2(1800.0, 1013.0)
const HIT_RADIUS: float = 22.5
const MARGIN: float = 30.0
const SPEED: float = 700.0


static func roll(damage: float = 10.0, is_crit: bool = false) -> DamageRoll:
	return DamageRoll.create(damage, is_crit)


## Ein Feuerball an dieser Stelle, der nach rechts fliegt.
static func flight_at(position: Vector2) -> FireballFlight:
	return FireballFlight.launch(position, 0.0, SPEED, roll())


## Ein Ziel in der Mitte der Arena, weit weg von den Rändern.
static func far_target() -> CircleHitbox:
	return CircleHitbox.create(Vector2(900.0, 500.0), 10.0)


static func status_at(position: Vector2, target: CircleHitbox) -> FireballFlight.Status:
	return flight_at(position).get_status(target, HIT_RADIUS, ARENA, MARGIN)
