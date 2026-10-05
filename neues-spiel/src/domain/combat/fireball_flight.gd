class_name FireballFlight
extends RefCounted
## Ein fliegender Feuerball als reine Entscheidung (`launch` und `update` in fireball.behavior.ts in
## TheIdle): wo er ist, wohin er fliegt, welchen Schaden er mitbringt und ob er etwas getroffen hat
## oder die Arena verlassen hat. Die Szene zeigt ihn (Sprite) und räumt ihn auf; was er trifft,
## entscheidet diese Klasse mit reiner Kreis-Mathematik (Regel 10, keine Godot-Physik).
##
## Der Schaden wird beim Abschuss gewürfelt (`FireballAttack.launch`, "Pro Treffer würfeln") und
## fliegt mit: Wurf und Trefferauswertung sehen nie verschiedene Werte. Die Position wird mit
## `advance` verändert (ein Echtzeit-Lauf führt sie über die Frames); die Richtung ändert sich nie.

## Wie es dem Feuerball nach einem Schritt geht.
enum Status {
	## Noch in der Luft.
	FLYING,
	## Das Ziel getroffen.
	HIT,
	## Die Arena verlassen, ohne etwas zu treffen (verfehlt).
	LEFT_ARENA,
}

## Wo der Feuerball ist (Mitte, Arena-Einheiten).
var position: Vector2
## Flugrichtung mal Fluggeschwindigkeit (Einheiten pro Sekunde).
var velocity: Vector2
## Der beim Abschuss gewürfelte Schaden.
var damage_roll: DamageRoll


## Ein Feuerball an `origin` (die Stabspitze) mit fester Flugrichtung `direction_rad` (Bogenmaß,
## `Aim.launch_angle_rad`).
static func launch(
	origin: Vector2, direction_rad: float, speed: float, rolled_damage: DamageRoll
) -> FireballFlight:
	var flight := FireballFlight.new()
	flight.position = origin
	flight.velocity = Vector2(cos(direction_rad), sin(direction_rad)) * speed
	flight.damage_roll = rolled_damage
	return flight


## Ein Schritt: Position plus Geschwindigkeit mal Zeit (das auf `max_frame_delta_ms` gedeckelte
## Delta des Frames, in Sekunden).
func advance(delta_s: float) -> void:
	position += velocity * delta_s


## Was ist mit dem Feuerball? Ein Treffer ist: Abstand der Mitten <= Radius des Feuerballs plus
## Radius des Ziels. Er zählt vor dem Verlassen der Arena. Verlassen hat er sie, sobald er mehr als
## `exit_margin` außerhalb liegt (genau auf dem Rand fliegt er noch). `target` ist `null`, wenn es
## nichts zu treffen gibt (ein Release-Build ohne Gegner): Der Feuerball fliegt dann nur.
func get_status(
	target: CircleHitbox, hit_radius: float, arena_size: Vector2, exit_margin: float
) -> Status:
	if target != null and position.distance_to(target.center) <= hit_radius + target.radius:
		return Status.HIT

	var has_left_the_arena := (
		position.x < -exit_margin
		or position.x > arena_size.x + exit_margin
		or position.y < -exit_margin
		or position.y > arena_size.y + exit_margin
	)
	return Status.LEFT_ARENA if has_left_the_arena else Status.FLYING


## Wo der Einschlag gezeigt wird: dort, wo der Feuerball ist, bei einem Fehlschuss am Rand der
## Arena statt außerhalb des sichtbaren Bereichs (PRD 6.2: "Bahnende: Einschlag am Kartenrand").
func get_impact_position(arena_size: Vector2) -> Vector2:
	return Vector2(clampf(position.x, 0.0, arena_size.x), clampf(position.y, 0.0, arena_size.y))
