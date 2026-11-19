class_name BossMoverState
extends RefCounted
## Der Zustand der Bewegung eines Bosses (`BossMoverState` und `BossMoverPhase` in bossMover.ts in
## TheIdle): wo er ist, wie schnell er fährt und ob er gerade zu einem Ziel wandert oder für einen
## Schuss steht. Ein Wertobjekt: Nach `create` ändert niemand ein Feld, ein Schritt
## (`BossMover.tick`) ergibt einen neuen Zustand.

## Was der Boss gerade tut.
enum Mode {
	## Fährt zu einem zufälligen Ziel.
	WANDERING,
	## Bremst ab und steht, weil gleich ein Angriff kommt (Telegraph).
	TELEGRAPHING,
	## Fährt auf die Figur zu (der Deathknight, `BossMover.tick_toward_player`).
	CHASING,
}

## Mitte des Boss in Arena-Einheiten.
var position: Vector2
## Geschwindigkeit in Einheiten pro Sekunde.
var velocity: Vector2
var mode: Mode
## Das Ziel der Fahrt. Beim Telegraph ist es das letzte Ziel; nach dem Telegraph gilt es nicht mehr,
## der nächste Schritt wählt ein neues.
var target: Vector2


static func create(
	boss_position: Vector2, boss_velocity: Vector2, boss_mode: Mode, target_position: Vector2
) -> BossMoverState:
	var state := BossMoverState.new()
	state.position = boss_position
	state.velocity = boss_velocity
	state.mode = boss_mode
	state.target = target_position
	return state


## Ein Boss, der an dieser Stelle steht und dort schon "angekommen" ist (`createBossMoverState`):
## Der erste Schritt wählt ein Ziel.
static func create_at(start_position: Vector2) -> BossMoverState:
	return create(start_position, Vector2.ZERO, Mode.WANDERING, start_position)
