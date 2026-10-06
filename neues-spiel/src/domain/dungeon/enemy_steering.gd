class_name EnemySteering
extends RefCounted
## Wie sich ein Gegner des Dungeons bewegt (`updateMovement`, `decideKeepDistanceStep`,
## `normalizedDirection` und `containWithinArena` in EnemyController.ts in TheIdle, Mechaniken M1
## bis M4 in PLAN.md): reine Funktionen ohne Szene und Zeit (Regel 5). Die Position eines Gegners
## ist die Mitte seiner Hitbox. Wer wann steht (Schlag, Schuss, Strahl), entscheiden die Angriffe;
## die Szene gibt nur die Werte mit.

## Der Schritt beim Abstand-Halten ("hält Abstand", PRD 6.1): zurück, stehen oder vor.
enum DistanceStep {
	## Weg von der Figur.
	BACK = -1,
	## Stehen bleiben.
	HOLD = 0,
	## Auf die Figur zu.
	FORWARD = 1,
}


## Die Richtung vom Gegner zur Figur mit Länge 1. Auf demselben Punkt gibt es keine Richtung: dann
## nach oben `(0, -1)` wie in der Referenz.
static func direction_to(from: Vector2, to: Vector2) -> Vector2:
	if from == to:
		return Vector2.UP
	return from.direction_to(to)


## Ein Schritt eines Nahkämpfers (M1): gerade auf die Figur zu, Tempo mal Zeit.
static func chase(position: Vector2, target: Vector2, speed: float, delta_s: float) -> Vector2:
	return position + direction_to(position, target) * speed * delta_s


## Vor, zurück oder stehen (M2): Weiter weg als der Wunschabstand plus die Hysterese heißt vor,
## näher als der Wunschabstand minus die Hysterese zurück, dazwischen (die Ränder eingeschlossen)
## stehen. Die kleine Zone verhindert Zittern genau auf dem Wunschabstand.
static func decide_keep_distance_step(
	distance: float, preferred_range: float, hysteresis: float
) -> DistanceStep:
	if distance > preferred_range + hysteresis:
		return DistanceStep.FORWARD
	if distance < preferred_range - hysteresis:
		return DistanceStep.BACK
	return DistanceStep.HOLD


## Ein Schritt eines Schützen oder Magiers (M2). Vor dem ersten Betreten der Welt läuft er immer
## hinein: Spawnt er nahe an der Figur, würde "Abstand halten" ihn sonst weiter hinausschieben, und
## er käme nie in die Welt.
static func keep_distance(
	position: Vector2,
	target: Vector2,
	speed: float,
	delta_s: float,
	preferred_range: float,
	hysteresis: float,
	has_entered_world: bool
) -> Vector2:
	var step := DistanceStep.FORWARD
	if has_entered_world:
		step = decide_keep_distance_step(position.distance_to(target), preferred_range, hysteresis)
	return position + direction_to(position, target) * float(step) * speed * delta_s


## Liegt der ganze Kreis in der Welt (von 0 bis `world_size`, der Rand zählt mit)? Ab dann gilt ein
## Gegner als "in der Welt" (M4).
static func is_inside_world(position: Vector2, radius: float, world_size: Vector2) -> bool:
	return (
		position.x >= radius
		and position.x <= world_size.x - radius
		and position.y >= radius
		and position.y <= world_size.y - radius
	)


## Hält einen Gegner in der Welt (M4), aber erst, wenn er sie einmal ganz betreten hat: Gegner
## spawnen absichtlich draußen und laufen hinein. Danach kann ihn weder sein Rückzug noch das
## Auseinanderschieben wieder hinausdrücken.
static func contain(
	position: Vector2, radius: float, world_size: Vector2, has_entered_world: bool
) -> Vector2:
	if not has_entered_world:
		return position
	return position.clamp(Vector2(radius, radius), world_size - Vector2(radius, radius))
