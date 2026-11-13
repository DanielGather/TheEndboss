class_name ShieldBearer
extends RefCounted
## Ein Schildträger (PRD Boss3_Seelenhirte, Abschnitt 3.6): erst ein Bodenkreis am Rand
## (Vorwarnung, kein Ziel, kein Kontakt), dann der Ritter, der zu seinem Wachpunkt vor dem Boss
## läuft (Ziel des Feuerballs, Kontaktschaden). Zustand eines Echtzeit-Laufs; die
## `ShieldBearerAbility` führt ihn.

## Wo der Schildträger steht.
enum State {
	## Der Bodenkreis glüht, der Ritter ist noch nicht da.
	SPAWNING,
	## Der Ritter bewacht den Boss.
	GUARDING,
}

## Nummer des Schildträgers (zugleich seine Ziel-Nummer).
var id: int
var state: State = State.SPAWNING
## Mitte des Bodenkreises bzw. des Ritters (Arena-Einheiten).
var position: Vector2
## Geschwindigkeit im letzten Schritt (Einheiten pro Sekunde; die Szene wählt damit den Clip).
var velocity: Vector2 = Vector2.ZERO
var hp: float
var max_hp: float
## Wie lange der Bodenkreis noch glüht, in Millisekunden.
var spawn_remaining_ms: float


static func create(
	bearer_id: int, bearer_position: Vector2, bearer_hp: float, spawn_ms: float
) -> ShieldBearer:
	assert(bearer_hp > 0.0, "Ein Schildträger hat Leben: %f" % bearer_hp)
	var bearer := ShieldBearer.new()
	bearer.id = bearer_id
	bearer.position = bearer_position
	bearer.hp = bearer_hp
	bearer.max_hp = bearer_hp
	bearer.spawn_remaining_ms = spawn_ms
	return bearer
