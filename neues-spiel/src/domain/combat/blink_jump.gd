class_name BlinkJump
extends RefCounted
## Das Ergebnis eines gelungenen Blinks (das `BlinkPosition` von `BlinkAbility.use` in
## blink.behavior.ts in TheIdle, dazu die Unverwundbarkeit nach dem Sprung, die `BossGame.tryBlink`
## dort selbst aus der Config liest): wohin die Figur springt und wie lange sie danach unverwundbar
## ist. Nach `create` wird das Objekt nie verändert.

## Wohin die Figur springt (Mitte, Arena-Einheiten).
var target_position: Vector2
## So lange ist sie nach dem Sprung unverwundbar, in Millisekunden.
var invulnerability_ms: float


static func create(target: Vector2, invulnerable_for_ms: float) -> BlinkJump:
	var jump := BlinkJump.new()
	jump.target_position = target
	jump.invulnerability_ms = invulnerable_for_ms
	return jump
