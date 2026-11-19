class_name DeathGripAbility
extends RefCounted
## Der Todesgriff des Deathknight als Entscheidung (PRD Boss2_Deathknight 3.3): Ist er fällig, zielt
## eine Linie `aim_s` lang auf die Figur (sie folgt ihr). Dann fliegt die Kette geradeaus, bis
## `chain_range` weit. Trifft sie, nimmt die Figur `chain_damage` und ist `hold_s` lang gefesselt:
## Sie bleibt in einem Kreis um die Stelle (`get_constraint`, wie im Knochengefängnis); wer draußen
## steht (Blink), hat die Kette zerrissen. Am Ende der Fessel schlägt dort der Todesstoß ein und
## trifft, wenn er die Figur berührt. Fehlt die Kette, beginnt gleich die Pause.
##
## Beide Treffer gehen durch den Filter der Simulation (`DEATH_GRIP`, `DEATH_STRIKE`); fesseln kann
## nur eine Kette, deren Schaden danach noch ankommt. Zustand eines Echtzeit-Laufs; reine
## Mathematik, kein Node (Regel 5).

## Was der Todesgriff gerade tut.
enum State {
	## Wartet auf den nächsten Griff.
	IDLE,
	## Die Linie zielt auf die Figur.
	AIMING,
	## Die Kette fliegt.
	FLYING,
	## Die Figur ist gefesselt (oder hat sich losgerissen); der Todesstoß kommt.
	BOUND,
}

var _config: DeathGripConfig
var _state: State = State.IDLE
## Bis zum nächsten Zielen, in Millisekunden; negativ, solange der Griff in keiner Phase verfügbar
## war (dann beginnt die Uhr mit `first_cast_s`).
var _ms_until_next: float = -1.0
var _state_ms: float = 0.0
var _direction: Vector2 = Vector2.RIGHT
var _origin: Vector2
var _head: Vector2
var _bound_center: Vector2
var _bound_radius: float = 0.0
var _has_escaped: bool = false


static func create(config: DeathGripConfig) -> DeathGripAbility:
	var grip := DeathGripAbility.new()
	grip._config = config
	return grip


func get_state() -> State:
	return _state


## Läuft gerade ein Griff (Zielen, Kette, Fessel)? Dann steht der Boss.
func is_busy() -> bool:
	return _state != State.IDLE


## Die Richtung, in die die Linie zielt oder die Kette fliegt.
func get_direction() -> Vector2:
	return _direction


## Wie weit das Zielen ist (0 bis 1); außerhalb 0.
func get_aim_progress() -> float:
	if _state != State.AIMING:
		return 0.0
	return clampf(1.0 - _state_ms / (_config.aim_s * 1000.0), 0.0, 1.0)


## Wo die fliegende Kette losging (der Boss beim Wurf).
func get_origin() -> Vector2:
	return _origin


## Die Spitze der fliegenden Kette.
func get_head() -> Vector2:
	return _head


## Die Stelle der Fessel und des Todesstoßes.
func get_bound_center() -> Vector2:
	return _bound_center


## Wie weit die Fessel ist (0 bis 1); außerhalb 0.
func get_hold_progress() -> float:
	if _state != State.BOUND:
		return 0.0
	return clampf(1.0 - _state_ms / (_config.hold_s * 1000.0), 0.0, 1.0)


## Ist die Figur gerade gefesselt (und hat sich nicht losgerissen)?
func is_player_bound() -> bool:
	return _state == State.BOUND and not _has_escaped


## Der Kreis, in dem die gefesselte Figur bleiben muss (`null`, wenn sie nicht gefesselt ist).
func get_constraint() -> PlayerConstraint:
	if not is_player_bound():
		return null
	return PlayerConstraint.create(_bound_center, _bound_radius)


## Ein Schritt mit der Position des Bosses, der Figur und der Phase. `may_start` ist falsch, solange
## eine andere Fähigkeit läuft: Ein fälliger Griff wartet. Gibt den Schaden an der Figur nach dem
## Filter zurück.
func advance(
	delta_ms: float,
	boss_position: Vector2,
	player: CircleHitbox,
	phase: BossPhase.Phase,
	may_start: bool,
	hit_filter: PlayerHitFilter
) -> float:
	match _state:
		State.AIMING:
			_aim(delta_ms, boss_position, player)
			return 0.0
		State.FLYING:
			return _fly(delta_ms, player, hit_filter)
		State.BOUND:
			return _hold(delta_ms, player, hit_filter)
	if not _config.is_available_in(phase):
		return 0.0
	if _ms_until_next < 0.0:
		_ms_until_next = _config.first_cast_s * 1000.0
	_ms_until_next = maxf(0.0, _ms_until_next - delta_ms)
	if _ms_until_next <= 0.0 and may_start:
		_state = State.AIMING
		_state_ms = _config.aim_s * 1000.0
		_aim(0.0, boss_position, player)
	return 0.0


## Die Linie folgt der Figur; ist das Zielen vorbei, fliegt die Kette vom Boss los.
func _aim(delta_ms: float, boss_position: Vector2, player: CircleHitbox) -> void:
	var toward := (player.center - boss_position).normalized()
	if not toward.is_zero_approx():
		_direction = toward
	_state_ms -= delta_ms
	if _state_ms > 0.0:
		return
	_state = State.FLYING
	_origin = boss_position
	_head = boss_position


## Die Kette fliegt einen Schritt; berührt ihr Weg die Figur, trifft sie. Kommt ihr Schaden an,
## fesselt sie; sonst (ausgewichen oder zu weit) beginnt die Pause.
func _fly(delta_ms: float, player: CircleHitbox, hit_filter: PlayerHitFilter) -> float:
	var flown := _origin.distance_to(_head)
	var travel := minf(_config.chain_speed * delta_ms / 1000.0, _config.chain_range - flown)
	var next_head := _head + _direction * travel
	var closest := Geometry2D.get_closest_point_to_segment(player.center, _head, next_head)
	_head = next_head
	if closest.distance_to(player.center) <= _config.chain_radius + player.radius:
		var damage := PlayerHitFilter.apply(
			hit_filter, CombatMechanic.Kind.DEATH_GRIP, _config.chain_damage
		)
		if damage > 0.0:
			_bind(player)
		else:
			_finish()
		return damage
	if flown + travel >= _config.chain_range:
		_finish()
	return 0.0


func _bind(player: CircleHitbox) -> void:
	_state = State.BOUND
	_state_ms = _config.hold_s * 1000.0
	_bound_center = player.center
	_bound_radius = player.radius + _config.hold_slack
	_has_escaped = false


## Die Fessel läuft; wer draußen steht, hat sich losgerissen. Am Ende schlägt der Todesstoß ein.
func _hold(delta_ms: float, player: CircleHitbox, hit_filter: PlayerHitFilter) -> float:
	if not _has_escaped and not get_constraint().contains(player.center):
		_has_escaped = true
	_state_ms -= delta_ms
	if _state_ms > 0.0:
		return 0.0
	_finish()
	if _bound_center.distance_to(player.center) > _config.strike_radius + player.radius:
		return 0.0
	return PlayerHitFilter.apply(
		hit_filter, CombatMechanic.Kind.DEATH_STRIKE, _config.strike_damage
	)


## Der Griff ist vorbei; die Pause beginnt.
func _finish() -> void:
	_state = State.IDLE
	_ms_until_next = _config.cooldown_s * 1000.0
