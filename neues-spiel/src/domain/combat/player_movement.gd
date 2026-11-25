class_name PlayerMovement
extends RefCounted
## Bewegung und Blickrichtung der Spielfigur als reine Entscheidung (`normalizeMovementVector` in
## playerMovement.ts, `WizardSprite.update` und `resolveState`, `BossGame.updatePlayerMovement`
## in TheIdle). Die Szene (`PlayerCharacter`) führt aus. Die Eingabe kommt als Vektor
## (`Input.get_vector`, Actions `move_*`), die Geschwindigkeit aus den Endwerten (`move_speed`,
## Regel 9), das Delta ist schon auf `max_frame_delta_ms` gedeckelt (`FrameDelta`).

## Wohin die Figur schaut. Die Sheets zeigen nach rechts, links wird gespiegelt.
enum Facing { RIGHT, LEFT }

## Welche Animation läuft. Die Priorität steht in `resolve_animation_state`.
enum AnimationState { IDLE, WALK, CAST, DEATH }


## Diagonal darf nicht schneller sein als geradeaus (PRD 3.1): Die Richtung wird auf Länge 1
## gebracht, ohne Eingabe bleibt sie null. Nur die Richtung zählt, nicht die Stärke der Eingabe
## (die Referenz kennt nur Tasten); `Input.get_vector` liefert die Diagonale schon normalisiert,
## dann ändert sich hier nichts.
static func normalize_movement_vector(movement_input: Vector2) -> Vector2:
	return movement_input.normalized()


## Die Blickrichtung nach der Eingabe (`WizardSprite.update`): Nur die horizontale Achse ändert sie.
## Stehen und senkrechtes Laufen behalten den letzten Blick; eine Diagonale folgt ihrem
## horizontalen Teil (`diagonalFacing: "horizontal"` der Referenz).
static func resolve_facing(movement_input: Vector2, previous_facing: Facing) -> Facing:
	if is_zero_approx(movement_input.x):
		return previous_facing
	return Facing.RIGHT if movement_input.x > 0.0 else Facing.LEFT


## Die Blickrichtung beim Schuss (`WizardSprite.playCast`): Die Figur schaut zum Ziel. `aim_dx` ist
## Zielpunkt minus Körpermitte; erst ein x-Anteil von mehr als `deadzone_px` dreht sie (gegen
## Flackern, wenn das Ziel fast senkrecht über oder unter ihr liegt), sonst bleibt der letzte Blick.
## Die Totzone steht in der `WizardSpriteConfig` (`facing_deadzone_px`), sie wird nicht mit der
## Skalierung malgenommen.
static func resolve_facing_toward_aim(
	aim_dx: float, previous_facing: Facing, deadzone_px: float
) -> Facing:
	if absf(aim_dx) <= deadzone_px:
		return previous_facing
	return Facing.RIGHT if aim_dx > 0.0 else Facing.LEFT


## 1 für rechts, -1 für links (`facing: 1 | -1` der Referenz): Es spiegelt die Figur und ihren
## Mündungspunkt.
static func get_facing_sign(facing: Facing) -> float:
	return 1.0 if facing == Facing.RIGHT else -1.0


## Die Position nach einem Schritt (`BossGame.updatePlayerMovement`): Richtung mal Geschwindigkeit
## mal Zeit, dann auf die Arena begrenzt; der Radius der Hitbox ist der Rand.
static func advance_position(
	position: Vector2,
	movement_input: Vector2,
	move_speed: float,
	delta_s: float,
	hitbox_radius: float,
	arena_size: Vector2
) -> Vector2:
	var play_rect := Rect2(Vector2.ZERO, arena_size)
	return advance_position_in(
		position, movement_input, move_speed, delta_s, hitbox_radius, play_rect
	)


## Wie `advance_position` für einen Bereich, der nicht im Ursprung beginnt.
static func advance_position_in(
	position: Vector2,
	movement_input: Vector2,
	move_speed: float,
	delta_s: float,
	hitbox_radius: float,
	play_rect: Rect2
) -> Vector2:
	var direction := normalize_movement_vector(movement_input)
	var moved_position := position + direction * move_speed * delta_s
	return ArenaGeometry.clamp_to_rect(moved_position, hitbox_radius, play_rect)


## Die Animation (`WizardSprite.resolveState`), Priorität Tod, Zauber, Laufen, Stehen. Laufen ist
## eine gehaltene Richtung oder eine Geschwindigkeit über der Schwelle (etwas anderes schiebt die
## Figur).
static func resolve_animation_state(
	is_dead: bool,
	is_cast_running: bool,
	has_movement_input: bool,
	speed_px_per_s: float,
	walk_threshold_px_per_s: float
) -> AnimationState:
	if is_dead:
		return AnimationState.DEATH
	if is_cast_running:
		return AnimationState.CAST
	if has_movement_input or speed_px_per_s > walk_threshold_px_per_s:
		return AnimationState.WALK
	return AnimationState.IDLE


## Die Geschwindigkeit aus dem Weg des letzten Frames, in Einheiten pro Sekunde; ohne Zeit null.
static func get_speed_px_per_s(
	previous_position: Vector2, current_position: Vector2, delta_ms: float
) -> float:
	if delta_ms <= 0.0:
		return 0.0
	return previous_position.distance_to(current_position) / (delta_ms / 1000.0)
