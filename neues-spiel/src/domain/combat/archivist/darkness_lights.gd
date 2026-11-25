class_name DarknessLights
extends RefCounted
## Dunkelheit und Laternen in Phase 3 (PRD Boss4_Archivar, Abschnitt 5.6): Ein Treffer zündet eine
## Laterne, ein weiterer füllt ihre Brenndauer auf. Erloschen lässt sie sich erst nach einer
## Pause wieder zünden. Reine Entscheidung; ein Licht ist (x, y, Radius).

var _config: ArchivistDarknessConfig
var _centers: Array[Vector2] = []
## Zeit seit dem Zünden je Laterne in Millisekunden; -1 = zündbar.
var _elapsed_ms: Array[float] = []


static func create(config: ArchivistDarknessConfig, centers: Array[Vector2]) -> DarknessLights:
	var lights := DarknessLights.new()
	lights._config = config
	lights._centers = centers
	for center in centers:
		lights._elapsed_ms.append(-1.0)
	return lights


func advance(delta_ms: float) -> void:
	var cycle_ms := (_config.burn_s + _config.cooldown_s) * 1000.0
	for lantern in _elapsed_ms.size():
		if _elapsed_ms[lantern] < 0.0:
			continue
		_elapsed_ms[lantern] += delta_ms
		if _elapsed_ms[lantern] >= cycle_ms:
			_elapsed_ms[lantern] = -1.0


## Ein Feuerball trifft eine Laterne. `true`, wenn er sie gezündet oder neu entfacht hat.
func light(lantern: int) -> bool:
	if _is_resting(lantern):
		return false
	_elapsed_ms[lantern] = 0.0
	return true


## Alle brennen von vorn (Debug).
func light_all() -> void:
	_elapsed_ms.fill(0.0)


func is_burning(lantern: int) -> bool:
	return _elapsed_ms[lantern] >= 0.0 and _elapsed_ms[lantern] < _config.burn_s * 1000.0


## Anteil der Brenndauer, der noch bleibt (0 bis 1).
func get_burn_share(lantern: int) -> float:
	if not is_burning(lantern):
		return 0.0
	return 1.0 - _elapsed_ms[lantern] / (_config.burn_s * 1000.0)


func get_count() -> int:
	return _centers.size()


func get_center(lantern: int) -> Vector2:
	return _centers[lantern]


## Die zündbaren und die brennenden Laternen als Ziele (Nummer der ersten: `first_target_id`).
func get_targets(first_target_id: int) -> Array[CombatTarget]:
	var targets: Array[CombatTarget] = []
	for lantern in _centers.size():
		if _is_resting(lantern):
			continue
		var hitbox := CircleHitbox.create(_centers[lantern], _config.lantern_hit_radius)
		targets.append(
			CombatTarget.create(first_target_id + lantern, hitbox, CombatTarget.Kind.LANTERN)
		)
	return targets


## Alle Lichtkreise. `sign_position` ist das gezeigte Zeichen, `Vector2.INF` = keines.
func get_circles(
	player_center: Vector2, boss_center: Vector2, sign_position: Vector2
) -> PackedVector3Array:
	var circles := PackedVector3Array(
		[
			_circle(player_center, _config.player_light_radius),
			_circle(boss_center, _config.boss_light_radius),
		]
	)
	if sign_position.is_finite():
		circles.append(_circle(sign_position, _config.sign_light_radius))
	for lantern in _centers.size():
		if is_burning(lantern):
			circles.append(_circle(_centers[lantern], _config.lantern_light_radius))
	return circles


## Liegt dieser Punkt in einem der Lichtkreise?
static func is_lit(point: Vector2, circles: PackedVector3Array) -> bool:
	for circle in circles:
		if point.distance_to(Vector2(circle.x, circle.y)) <= circle.z:
			return true
	return false


## In der Pause nach dem Erlöschen?
func _is_resting(lantern: int) -> bool:
	return _elapsed_ms[lantern] >= 0.0 and not is_burning(lantern)


func _circle(center: Vector2, radius: float) -> Vector3:
	return Vector3(center.x, center.y, radius)
