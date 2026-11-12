class_name SacrificeSoulAbility
extends RefCounted
## Die Opferseele als Entscheidung (PRD Boss3_Seelenhirte, Abschnitt 3.3): Im Takt der Phase öffnet
## sich am Arenarand ein Portal, mindestens `min_spawn_distance` vom Boss; nach `portal_s` fliegt
## die Seele geradewegs zum Boss. Ab `merge_distance` ist sie angekommen (der Boss heilt sich und
## bekommt Seelenhunger, das entscheidet der `SoulShepherdState`). Stirbt sie vorher, kommt sie nie
## an. Solange eine Seele lebt, kommt keine neue. Zustand eines Echtzeit-Laufs.
##
## Reihenfolge eines Schritts: Portale laufen ab, Seelen fliegen und kommen an, zuletzt geht ein
## neues Portal auf.

var _config: SacrificeSoulConfig
var _soul_hp: float
var _souls: Array[SacrificeSoul] = []
var _ms_until_next_soul: float
var _ids: TargetIds
var _arrivals: Array[Vector2] = []
var _deaths: Array[Vector2] = []


## Die Opferseele mit dem Leben einer Seele (Grundwert, schon mit der Ausrüstung skaliert). Das
## erste Portal geht nach `first_spawn_s` auf. Die Nummern der Seelen kommen aus `ids` (der Zähler
## aller Ziele des Bosses; ohne Angabe ein eigener).
static func create(
	config: SacrificeSoulConfig, soul_hp: float, ids: TargetIds = null
) -> SacrificeSoulAbility:
	var ability := SacrificeSoulAbility.new()
	ability._config = config
	ability._soul_hp = soul_hp
	ability._ids = ids if ids != null else TargetIds.new()
	ability._ms_until_next_soul = config.first_spawn_s * 1000.0
	return ability


## Alle Portale und Seelen lösen sich wirkungslos auf (die Seelenernte beginnt): keine Ankunft,
## keine Heilung; die Szene zeigt ihr Verschwinden wie einen Tod.
func dissolve_all() -> void:
	for soul in _souls:
		_deaths.append(soul.position)
	_souls = []


## Portale und Seelen, die es gerade gibt (eine Kopie).
func get_souls() -> Array[SacrificeSoul]:
	return _souls.duplicate()


## Ist ein Portal offen oder lebt eine Seele?
func has_soul() -> bool:
	return not _souls.is_empty()


## Die fliegenden Seelen als Ziele des Feuerballs (Portale sind keine Ziele).
func get_targets() -> Array[CombatTarget]:
	var targets: Array[CombatTarget] = []
	for soul in _souls:
		if soul.state != SacrificeSoul.State.FLYING:
			continue
		var hitbox := CircleHitbox.create(soul.position, _config.hitbox_radius)
		targets.append(CombatTarget.create(soul.id, hitbox, CombatTarget.Kind.ADD))
	return targets


## Schaden an der fliegenden Seele mit dieser Nummer; bei 0 Leben stirbt sie. Eine andere Nummer
## ändert nichts.
func damage_soul(soul_id: int, amount: float) -> void:
	for soul in _souls:
		if soul.id != soul_id or soul.state != SacrificeSoul.State.FLYING:
			continue
		soul.hp = maxf(0.0, soul.hp - amount)
		if soul.hp <= 0.0:
			_souls.erase(soul)
			_deaths.append(soul.position)
		return


## Die Orte der angekommenen Seelen seit dem letzten Aufruf; danach leer.
func consume_arrivals() -> Array[Vector2]:
	var arrivals := _arrivals
	_arrivals = []
	return arrivals


## Die Orte der getöteten Seelen seit dem letzten Aufruf; danach leer.
func consume_deaths() -> Array[Vector2]:
	var deaths := _deaths
	_deaths = []
	return deaths


## Ein Schritt. Gibt zurück, wie viele Seelen in diesem Schritt angekommen sind.
func advance(
	delta_ms: float,
	boss_position: Vector2,
	arena_size: Vector2,
	phase: BossPhase.Phase,
	rng: RandomNumberGenerator
) -> int:
	var arrived := _advance_souls(delta_ms, boss_position)
	if not _config.enabled:
		return arrived
	_ms_until_next_soul = maxf(0.0, _ms_until_next_soul - delta_ms)
	if _ms_until_next_soul <= 0.0 and _souls.is_empty():
		var spawn_point := _pick_spawn_point(boss_position, arena_size, rng)
		_souls.append(
			SacrificeSoul.create(_ids.take(), spawn_point, _soul_hp, _config.portal_s * 1000.0)
		)
		_ms_until_next_soul = _config.get_cooldown_ms(phase)
	return arrived


## Portale laufen ab (die Seele erscheint, fliegt aber erst im nächsten Schritt), Seelen fliegen.
func _advance_souls(delta_ms: float, boss_position: Vector2) -> int:
	var arrived := 0
	var remaining: Array[SacrificeSoul] = []
	for soul in _souls:
		if soul.state == SacrificeSoul.State.PORTAL:
			soul.portal_remaining_ms -= delta_ms
			if soul.portal_remaining_ms <= 0.0:
				soul.state = SacrificeSoul.State.FLYING
			remaining.append(soul)
			continue
		var step := _config.speed * delta_ms / 1000.0
		soul.position = soul.position.move_toward(boss_position, step)
		if soul.position.distance_to(boss_position) <= _config.merge_distance:
			arrived += 1
			_arrivals.append(soul.position)
			continue
		remaining.append(soul)
	_souls = remaining
	return arrived


## Ein Punkt am Rand (um den Hitbox-Radius nach innen versetzt), mindestens `min_spawn_distance`
## vom Boss: zufällig gezogen, höchstens `spawn_attempts` Mal; sonst die entfernteste Ecke.
func _pick_spawn_point(
	boss_position: Vector2, arena_size: Vector2, rng: RandomNumberGenerator
) -> Vector2:
	var inset := _config.hitbox_radius
	var edge := Rect2(Vector2.ONE * inset, arena_size - Vector2.ONE * inset * 2.0)
	for attempt in _config.spawn_attempts:
		var candidate := _point_on_edge(edge, rng.randf())
		if candidate.distance_to(boss_position) >= _config.min_spawn_distance:
			return candidate
	var corners: Array[Vector2] = [
		edge.position,
		Vector2(edge.end.x, edge.position.y),
		Vector2(edge.position.x, edge.end.y),
		edge.end,
	]
	var farthest := corners[0]
	for corner in corners:
		if corner.distance_to(boss_position) > farthest.distance_to(boss_position):
			farthest = corner
	return farthest


## Der Punkt auf dem Umfang des Rechtecks beim Anteil `fraction` (0 bis 1), im Uhrzeigersinn ab
## der linken oberen Ecke.
static func _point_on_edge(edge: Rect2, fraction: float) -> Vector2:
	var width := edge.size.x
	var height := edge.size.y
	var distance := fraction * 2.0 * (width + height)
	if distance <= width:
		return edge.position + Vector2(distance, 0.0)
	distance -= width
	if distance <= height:
		return Vector2(edge.end.x, edge.position.y + distance)
	distance -= height
	if distance <= width:
		return Vector2(edge.end.x - distance, edge.end.y)
	distance -= width
	return Vector2(edge.position.x, edge.end.y - distance)
