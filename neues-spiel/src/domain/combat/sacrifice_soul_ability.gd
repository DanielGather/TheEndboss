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
##
## Seelen-Paar (Phase 3): `pair_delay_s` nach dem ersten Portal öffnet sich ein zweites gegenüber
## (am ersten an der Arenamitte gespiegelt), auch wenn die erste Seele lebt. Läge der Spiegelpunkt
## näher als `min_spawn_distance` am Boss, nimmt es einen zufälligen Randpunkt wie sonst.

var _config: SacrificeSoulConfig
var _soul_hp: float
var _souls: Array[SacrificeSoul] = []
var _ms_until_next_soul: float
var _ids: TargetIds
var _arrivals: Array[Vector2] = []
var _deaths: Array[Vector2] = []
var _killed_count: int = 0
## Bis zum zweiten Portal des Paars, in Millisekunden (negativ: keines wartet).
var _ms_until_pair: float = -1.0
## Wo das erste Portal des wartenden Paars aufging.
var _pair_origin: Vector2 = Vector2.ZERO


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
## keine Heilung; die Szene zeigt ihr Verschwinden wie einen Tod. Das wartende Portal eines Paars
## verfällt.
func dissolve_all() -> void:
	for soul in _souls:
		_deaths.append(soul.position)
	_souls = []
	_ms_until_pair = -1.0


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
			_killed_count += 1
		return


## Wie viele Seelen in diesem Kampf getötet wurden (für den Feuerball-Talentbaum); sinkt nie.
func get_killed_count() -> int:
	return _killed_count


## Bis zum nächsten Portal, in Millisekunden.
func get_ms_until_next_soul() -> float:
	return _ms_until_next_soul


## Das nächste Portal geht im nächsten möglichen Schritt auf, unabhängig vom Takt (Debug-Taste).
## Solange eine Seele lebt oder der Boss nichts ruft, wartet es; abgeschaltet kommt keines.
func request_spawn() -> void:
	_ms_until_next_soul = 0.0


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


## Ein Schritt. `may_spawn` ist falsch, solange der Boss nichts Neues ruft (Berserker): Dann geht
## kein Portal auf und die Uhr steht; Seelen fliegen weiter. Gibt zurück, wie viele Seelen in
## diesem Schritt angekommen sind.
func advance(
	delta_ms: float,
	boss_position: Vector2,
	arena_size: Vector2,
	phase: BossPhase.Phase,
	rng: RandomNumberGenerator,
	may_spawn: bool = true
) -> int:
	var arrived := _advance_souls(delta_ms, boss_position)
	if not _config.enabled or not may_spawn:
		return arrived
	_advance_pair(delta_ms, boss_position, arena_size, rng)
	_ms_until_next_soul = maxf(0.0, _ms_until_next_soul - delta_ms)
	if _ms_until_next_soul <= 0.0 and _souls.is_empty() and _ms_until_pair < 0.0:
		var spawn_point := _pick_far_edge_point(boss_position, arena_size, rng)
		_open_portal(spawn_point)
		_ms_until_next_soul = _config.get_cooldown_ms(phase)
		if phase == BossPhase.Phase.THREE and _config.pair_in_phase_three:
			_ms_until_pair = _config.pair_delay_s * 1000.0
			_pair_origin = spawn_point
	return arrived


## Das wartende zweite Portal des Paars: Ist seine Zeit um, öffnet es sich gegenüber.
func _advance_pair(
	delta_ms: float, boss_position: Vector2, arena_size: Vector2, rng: RandomNumberGenerator
) -> void:
	if _ms_until_pair < 0.0:
		return
	_ms_until_pair -= delta_ms
	if _ms_until_pair > 0.0:
		return
	_ms_until_pair = -1.0
	var opposite := arena_size - _pair_origin
	if opposite.distance_to(boss_position) < _config.min_spawn_distance:
		opposite = _pick_far_edge_point(boss_position, arena_size, rng)
	_open_portal(opposite)


func _pick_far_edge_point(
	boss_position: Vector2, arena_size: Vector2, rng: RandomNumberGenerator
) -> Vector2:
	return ArenaEdge.pick_point(
		arena_size,
		_config.hitbox_radius,
		boss_position,
		_config.min_spawn_distance,
		_config.spawn_attempts,
		rng
	)


func _open_portal(spawn_point: Vector2) -> void:
	_souls.append(
		SacrificeSoul.create(_ids.take(), spawn_point, _soul_hp, _config.portal_s * 1000.0)
	)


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
