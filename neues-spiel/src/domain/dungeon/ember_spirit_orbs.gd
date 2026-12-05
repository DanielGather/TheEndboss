class_name EmberSpiritOrbs
extends RefCounted
## Die Glutkugeln der Irrlichter (Glutgeister-Form, PRD Talentbäume der Zauber 7.3) als eigene
## kleine Geschoss-Liste in Kreis-Mathematik, nicht über `DungeonFireballShots`: Der gebundene
## Zweitzauber hat für Geister keine Geschoss-Szene, und Erbe wirkt an der Kugel wie bisher an den
## Stößen (`EmberSpiritsStartSpell`). Eine Kugel folgt ihrem Ziel; ist es fort, fliegt sie gerade
## weiter. Sie trifft den ersten Gegner, dessen Kreis sie berührt. Dazu die kleinen Irrlichter der
## Lichterbrut, die am Ort eines Treffers bleiben. Schaden und Krit würfelt der Zauber beim Treffen.
## Zustand eines Laufs.

## Woher eine Kugel kommt: von einem Geist (Zwielicht und Lichterbrut möglich), aus Zwielicht
## (fliegt weiter, einmal je Kugel) oder von einem Irrlicht der Lichterbrut (löst nichts aus).
enum Kind { SPIRIT, TWILIGHT, BROOD }

## Kein Spielwert: Eine Kugel fliegt höchstens so viele Male die Strecke zu ihrem Ziel beim Abschuss
## (mindestens ihren Umkreis), dann verlischt sie.
const MAX_FLIGHT_FACTOR: float = 2.0

var _orbs: Array[Orb] = []
var _wisp_positions: PackedVector2Array = PackedVector2Array()
var _wisp_left_ms: PackedFloat32Array = PackedFloat32Array()


## Eine Kugel im Flug.
class Orb:
	extends RefCounted
	var position: Vector2
	var direction: Vector2
	var target_id: String
	var damage: float
	var crit_chance: float
	var kind: EmberSpiritOrbs.Kind
	var left_px: float


## Eine Kugel hat getroffen: wen, wo, mit welchem Schaden (vor dem Krit-Wurf).
class Impact:
	extends RefCounted
	var target: TargetCandidate
	var damage: float
	var crit_chance: float
	var kind: EmberSpiritOrbs.Kind


## Eine Kugel von `from` auf `target` mit `damage` (vor dem Krit-Wurf) und `crit_chance`;
## `min_flight_px`: so weit fliegt sie mindestens, bevor sie verlischt.
func launch(
	from: Vector2,
	target: TargetCandidate,
	damage: float,
	crit_chance: float,
	kind: Kind,
	min_flight_px: float
) -> void:
	var orb := Orb.new()
	orb.position = from
	var toward := target.position - from
	orb.direction = Vector2.RIGHT if toward.is_zero_approx() else toward.normalized()
	orb.target_id = target.id
	orb.damage = damage
	orb.crit_chance = crit_chance
	orb.kind = kind
	orb.left_px = maxf(toward.length(), min_flight_px) * MAX_FLIGHT_FACTOR
	_orbs.append(orb)


## Ein Bild: Jede Kugel fliegt `speed_px` je Sekunde (auf ihr Ziel zu, solange es lebt) und trifft
## den ersten Gegner, dessen Kreis sie mit `radius_px` berührt.
func advance(
	delta_ms: float, enemies: Array[TargetCandidate], speed_px: float, radius_px: float
) -> Array[Impact]:
	var impacts: Array[Impact] = []
	var flying: Array[Orb] = []
	var step_px := speed_px * delta_ms / 1000.0
	for orb in _orbs:
		for enemy in enemies:
			if enemy.id == orb.target_id:
				var toward := enemy.position - orb.position
				if not toward.is_zero_approx():
					orb.direction = toward.normalized()
		var next := orb.position + orb.direction * minf(step_px, orb.left_px)
		var struck := _first_touched(orb.position, next, enemies, radius_px)
		if struck != null:
			var impact := Impact.new()
			impact.target = struck
			impact.damage = orb.damage
			impact.crit_chance = orb.crit_chance
			impact.kind = orb.kind
			impacts.append(impact)
			continue
		orb.left_px -= step_px
		orb.position = next
		if orb.left_px > 0.0:
			flying.append(orb)
	_orbs = flying
	return impacts


## Wie viele Kugeln fliegen.
func get_orb_count() -> int:
	return _orbs.size()


## Wo die Kugeln gerade sind (für die Anzeige).
func get_orb_positions() -> PackedVector2Array:
	var positions := PackedVector2Array()
	for orb in _orbs:
		positions.append(orb.position)
	return positions


## Wohin die Kugeln gerade fliegen (Einheitsvektoren, wie `get_orb_positions`; für die Anzeige).
func get_orb_directions() -> PackedVector2Array:
	var directions := PackedVector2Array()
	for orb in _orbs:
		directions.append(orb.direction)
	return directions


## Lichterbrut: Ein kleines Irrlicht bleibt `lifetime_ms` an `at`; bei `max_count` keines mehr.
func add_wisp(at: Vector2, lifetime_ms: float, max_count: int) -> void:
	if _wisp_positions.size() >= max_count:
		return
	_wisp_positions.append(at)
	_wisp_left_ms.append(lifetime_ms)


## Die Irrlichter der Lichterbrut altern; abgelaufene verschwinden.
func advance_wisps(delta_ms: float) -> void:
	var kept_positions := PackedVector2Array()
	var kept_ms := PackedFloat32Array()
	for index in _wisp_positions.size():
		if _wisp_left_ms[index] - delta_ms > 0.0:
			kept_positions.append(_wisp_positions[index])
			kept_ms.append(_wisp_left_ms[index] - delta_ms)
	_wisp_positions = kept_positions
	_wisp_left_ms = kept_ms


## Wo die Irrlichter der Lichterbrut stehen.
func get_wisp_positions() -> PackedVector2Array:
	return _wisp_positions


## Der erste Gegner, dessen Kreis die Strecke von `from` nach `to` mit `radius_px` berührt.
static func _first_touched(
	from: Vector2, to: Vector2, enemies: Array[TargetCandidate], radius_px: float
) -> TargetCandidate:
	var touched := EmberBeamForms.find_on_line(from, to, enemies, radius_px * 2.0, "", 1)
	return touched[0] if not touched.is_empty() else null
