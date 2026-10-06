class_name MagnetStep
extends RefCounted
## Ein Schritt des Magnet-Zugs zum Spieler (`OrbMagnetStep` in expOrbFx.ts in TheIdle): neue
## Position, neue Geschwindigkeit und ob der Spieler erreicht ist. Nach `create` nie verändert.

var position: Vector2
var speed: float
## Erst wahr, wenn der Orb den Spieler WIRKLICH erreicht (nicht schon beim Betreten des
## Aufnahmeradius): Dann wird gutgeschrieben.
var reached: bool


static func create(step_position: Vector2, step_speed: float, has_reached: bool) -> MagnetStep:
	var step := MagnetStep.new()
	step.position = step_position
	step.speed = step_speed
	step.reached = has_reached
	return step
