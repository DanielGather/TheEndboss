class_name SimulatedMovement
extends RefCounted
## Wie die simulierte Figur läuft (PRD Balancing-Simulation 2.2, Daniel 19.11.2026: „Die Figur soll
## sich bewegen“): einfache Regeln statt Maus und Tastatur. Im Dungeon läuft sie von den Gegnern
## weg (Kiting) und dabei zurück zur Mitte, damit sie nicht in eine Ecke gerät. Im Boss-Kampf tritt
## sie von einem Ziel zurück, das so nah ist, dass der Feuerball an der Stabspitze schon dahinter
## startet, und geht seitlich um ein Ziel herum, das ihre Schusslinie verdeckt und Treffer abwehrt
## (der immune Seelenhirte vor seinen Ankern). Reine Funktionen (Regel 5); die Richtung geht wie
## eine gehaltene Taste an `PlayerMovement.advance_position`.

## Heben sich Flucht und Zug zur Mitte fast auf (ein Gegner zwischen Figur und Mitte, die Figur an
## der Wand), läuft die Figur an der Wand entlang statt stehen zu bleiben: unter dieser Länge der
## Summe beider Richtungen.
const MIN_STEERING: float = 0.5


## Die Richtung im Dungeon: weg von jedem Gegner näher als `threat_radius_px` (je näher, desto
## stärker), dazu zur Mitte der Welt, an der Wand mit `center_pull` (0 = nie, 1 = so stark wie die
## Flucht). Ohne Gegner in der Nähe steht sie (`Vector2.ZERO`).
static func kite_direction(
	position: Vector2,
	threats: Array[Vector2],
	world_size: Vector2,
	threat_radius_px: float,
	center_pull: float
) -> Vector2:
	var flee := Vector2.ZERO
	for threat in threats:
		var away := position - threat
		var distance := away.length()
		if distance <= 0.0 or distance >= threat_radius_px:
			continue
		flee += away / distance * (1.0 - distance / threat_radius_px)
	if flee.is_zero_approx():
		return Vector2.ZERO
	var center := world_size / 2.0
	var flee_direction := flee.normalized()
	var steering := flee_direction - (position - center) / center * center_pull
	if steering.length() >= MIN_STEERING:
		return steering.normalized()
	var along_wall := flee_direction.orthogonal()
	if along_wall.dot(center - position) < 0.0:
		along_wall = -along_wall
	return along_wall


## Weg vom Ziel `aimed`, solange es der Figur (`position`) so nah ist, dass ein Feuerball von der
## Stabspitze (`muzzle`) es nicht treffen kann: näher als die Stabspitze plus Radius des Ziels und
## Trefferradius des Feuerballs. Sonst `Vector2.ZERO`.
static func back_off_direction(
	position: Vector2, muzzle: Vector2, aimed: CombatTarget, hit_radius: float
) -> Vector2:
	var center := aimed.hitbox.center
	var close_range := position.distance_to(muzzle) + aimed.hitbox.radius + hit_radius
	if position.distance_to(center) >= close_range:
		return Vector2.ZERO
	return (position - center).normalized()


## Das Ziel, das die Linie von `from` zum Ziel `aimed` verdeckt und Treffer abwehrt
## (`deflects_hit` mit der `target_id`), oder `null`. Ein Feuerball streift ein Ziel schon mit
## seinem Trefferradius (`hit_radius`).
static func find_blocker(
	from: Vector2,
	aimed: CombatTarget,
	targets: Array[CombatTarget],
	deflects_hit: Callable,
	hit_radius: float
) -> CombatTarget:
	for target in targets:
		if target.target_id == aimed.target_id or not deflects_hit.call(target.target_id):
			continue
		var center := target.hitbox.center
		var closest := Geometry2D.get_closest_point_to_segment(center, from, aimed.hitbox.center)
		if closest.distance_to(center) < target.hitbox.radius + hit_radius:
			return target
	return null


## Seitlich um den Verdecker (`blocker_center`) herum, im Kreis zu der Seite, auf der das Ziel
## liegt: senkrecht zur Linie vom Verdecker zur Figur.
static func strafe_direction(
	position: Vector2, blocker_center: Vector2, target_center: Vector2
) -> Vector2:
	var from_blocker := position - blocker_center
	var around := from_blocker.orthogonal().normalized()
	if around.dot(target_center - position) < 0.0:
		around = -around
	return around
