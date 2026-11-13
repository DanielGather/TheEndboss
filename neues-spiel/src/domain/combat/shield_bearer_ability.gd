class_name ShieldBearerAbility
extends RefCounted
## Der Schildträger als Entscheidung (PRD Boss3_Seelenhirte, Abschnitt 3.6): In den Phasen, in
## denen er verfügbar ist, ruft der Boss im Takt einen; stehen schon `max_alive_by_phase`, fällt der
## Ruf aus. Der Bodenkreis erscheint am Rand, weit genug von der Figur; danach läuft der Ritter zu
## seinem Wachpunkt `guard_distance_from_boss` vor dem Boss auf der Linie zur Figur und fängt dort
## Feuerbälle ab (jeder Treffer ist ein Block). Mehrere stehen quer zur Linie nebeneinander.
## Zustand eines Echtzeit-Laufs.
##
## Reihenfolge eines Schritts: Bodenkreise laufen ab (der Ritter erscheint, läuft aber erst im
## nächsten Schritt), Ritter laufen, zuletzt kommt ein neuer Ruf.

var _config: ShieldBearerConfig
var _bearer_hp: float
var _ids: TargetIds
var _bearers: Array[ShieldBearer] = []
## Bis zum nächsten Ruf, in Millisekunden; negativ, solange er noch in keiner Phase verfügbar war
## (dann beginnt die Uhr mit `first_spawn_s`).
var _ms_until_next_call: float = -1.0
var _is_call_requested: bool = false
var _spawned: bool = false
var _blocks: Array[int] = []
var _deaths: Array[ShieldBearer] = []
var _killed_count: int = 0


## Der Schildträger mit dem Leben eines Ritters (schon mit der Ausrüstung skaliert). Die Nummern
## kommen aus `ids` (der Zähler aller Ziele des Bosses).
static func create(
	config: ShieldBearerConfig, bearer_hp: float, ids: TargetIds
) -> ShieldBearerAbility:
	var ability := ShieldBearerAbility.new()
	ability._config = config
	ability._bearer_hp = bearer_hp
	ability._ids = ids
	return ability


## Bodenkreise und Ritter, die es gerade gibt, in der Reihenfolge ihres Rufs (eine Kopie).
func get_bearers() -> Array[ShieldBearer]:
	return _bearers.duplicate()


## Die Ritter als Ziele des Feuerballs (Bodenkreise sind keine).
func get_targets() -> Array[CombatTarget]:
	var targets: Array[CombatTarget] = []
	for bearer in _get_guards():
		var hitbox := CircleHitbox.create(bearer.position, _config.hitbox_radius)
		targets.append(CombatTarget.create(bearer.id, hitbox, CombatTarget.Kind.ADD))
	return targets


## Die Kreise der Ritter, die Kontaktschaden machen.
func get_contact_hitboxes() -> Array[CircleHitbox]:
	var hitboxes: Array[CircleHitbox] = []
	for bearer in _get_guards():
		hitboxes.append(CircleHitbox.create(bearer.position, _config.hitbox_radius))
	return hitboxes


## Schaden am Ritter mit dieser Nummer: ein Block; bei 0 Leben stirbt er. Eine andere Nummer ändert
## nichts.
func damage_bearer(bearer_id: int, amount: float) -> void:
	for bearer in _get_guards():
		if bearer.id != bearer_id:
			continue
		_blocks.append(bearer_id)
		bearer.hp = maxf(0.0, bearer.hp - amount)
		if bearer.hp <= 0.0:
			_bearers.erase(bearer)
			_deaths.append(bearer)
			_killed_count += 1
		return


## Wie viele Schildträger in diesem Kampf getötet wurden (für den Feuerball-Talentbaum); sinkt nie.
func get_killed_count() -> int:
	return _killed_count


## Bis zum nächsten Ruf, in Millisekunden (negativ: in noch keiner Phase verfügbar).
func get_ms_until_next_call() -> float:
	return _ms_until_next_call


## Wünscht einen Ruf, unabhängig von Abklingzeit und Phase (Debug-Taste). Er wartet, bis der Boss
## rufen darf; stehen schon so viele, wie die Phase erlaubt (mindestens einer), fällt er aus.
## Abgeschaltet kommt keiner.
func request_call() -> void:
	_is_call_requested = true


## Hat seit dem letzten Aufruf ein Ruf begonnen? Die Antwort ist nur einmal wahr.
func consume_spawned() -> bool:
	var was_spawned := _spawned
	_spawned = false
	return was_spawned


## Die Nummern der Ritter, die seit dem letzten Aufruf einen Feuerball abgefangen haben.
func consume_blocks() -> Array[int]:
	var blocks := _blocks
	_blocks = []
	return blocks


## Die Ritter, die seit dem letzten Aufruf gestorben sind; danach leer.
func consume_deaths() -> Array[ShieldBearer]:
	var deaths := _deaths
	_deaths = []
	return deaths


## Ein Schritt mit dem Boss, der Figur und der Phase. `may_call` ist falsch, solange der Boss nicht
## rufen darf (Seelenernte, erschöpft): Dann steht die Uhr; vorhandene Ritter wachen weiter.
func advance(
	delta_ms: float,
	boss_position: Vector2,
	player: CircleHitbox,
	arena_size: Vector2,
	phase: BossPhase.Phase,
	may_call: bool,
	rng: RandomNumberGenerator
) -> void:
	_advance_bearers(delta_ms, boss_position, player.center, arena_size)
	if not _config.enabled:
		return
	if _is_call_requested and may_call:
		_is_call_requested = false
		if _bearers.size() < maxi(1, _config.get_max_alive(phase)):
			_spawn(player, arena_size, rng)
		return
	if not _config.is_available_in(phase):
		return
	if _ms_until_next_call < 0.0:
		_ms_until_next_call = _config.first_spawn_s * 1000.0
	if not may_call:
		return
	_ms_until_next_call = maxf(0.0, _ms_until_next_call - delta_ms)
	if _ms_until_next_call > 0.0:
		return
	_ms_until_next_call = _config.get_cooldown_ms(phase)
	if _bearers.size() >= _config.get_max_alive(phase):
		return
	_spawn(player, arena_size, rng)


## Ein Bodenkreis am Rand, weit genug von der Figur.
func _spawn(player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator) -> void:
	var spawn_point := ArenaEdge.pick_point(
		arena_size,
		_config.hitbox_radius,
		player.center,
		_config.min_spawn_distance_from_player,
		_config.spawn_attempts,
		rng
	)
	_bearers.append(
		ShieldBearer.create(_ids.take(), spawn_point, _bearer_hp, _config.spawn_warning_s * 1000.0)
	)
	_spawned = true


## Der Wachpunkt des `index`-ten von `count` Rittern: `guard_distance_from_boss` vor dem Boss auf
## der Linie zur Figur (liegt sie genau auf dem Boss, nach rechts), mehrere quer dazu im Abstand
## `guard_spacing` um die Linie verteilt; höchstens so nah am Rand, dass der Ritter ganz in der
## Arena steht.
func get_guard_point(
	index: int, count: int, boss_position: Vector2, player_position: Vector2, arena_size: Vector2
) -> Vector2:
	var direction := (player_position - boss_position).normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	var across := Vector2(-direction.y, direction.x)
	var offset := (index - (count - 1) / 2.0) * _config.guard_spacing
	var point := boss_position + direction * _config.guard_distance_from_boss + across * offset
	var radius := _config.hitbox_radius
	return point.clamp(Vector2.ONE * radius, arena_size - Vector2.ONE * radius)


## Die Ritter (ohne Bodenkreise).
func _get_guards() -> Array[ShieldBearer]:
	return _bearers.filter(
		func(bearer: ShieldBearer) -> bool: return bearer.state == ShieldBearer.State.GUARDING
	)


## Bodenkreise laufen ab; Ritter laufen mit `speed` zu ihrem Wachpunkt.
func _advance_bearers(
	delta_ms: float, boss_position: Vector2, player_position: Vector2, arena_size: Vector2
) -> void:
	var guards := _get_guards()
	for bearer in _bearers:
		if bearer.state == ShieldBearer.State.SPAWNING:
			bearer.spawn_remaining_ms -= delta_ms
			if bearer.spawn_remaining_ms <= 0.0:
				bearer.state = ShieldBearer.State.GUARDING
			continue
		var guard_point := get_guard_point(
			guards.find(bearer), guards.size(), boss_position, player_position, arena_size
		)
		var before := bearer.position
		bearer.position = before.move_toward(guard_point, _config.speed * delta_ms / 1000.0)
		if delta_ms > 0.0:
			bearer.velocity = (bearer.position - before) / (delta_ms / 1000.0)
