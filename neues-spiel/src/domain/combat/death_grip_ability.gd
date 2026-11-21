class_name DeathGripAbility
extends RefCounted
## Der Todesgriff des Deathknight als Entscheidung (PRD Boss2_Deathknight 3.3, neu nach Daniels
## Probelauf 19.11.2026): Ist er fällig, zielt eine Linie `aim_s` lang auf die Figur (sie folgt
## ihr). Dann hängt die Kette an ihr, garantiert. Die Figur bleibt in einem kleinen Kreis
## (`get_constraint`, wie im Knochengefängnis), und dessen Mitte wandert mit `pull_speed` zum Boss:
## Die Arena nimmt die Figur darin mit. Erreicht die Mitte den Boss (die Figur berührt ihn), ist es
## tödlich. Wer draußen steht (Blink), hat die Kette zerrissen; Feuerbälle auf das Kettenglied
## (`get_targets`, in der Mitte zwischen Boss und Figur) zerstören sie. Danach beginnt die Pause.
##
## Wunsch von Daniel vom 21.11.2026: Solange eine Kette hängt, nimmt die Figur `damage_per_s`
## Schaden (in Takten von `damage_tick_s`). In der Wut (`is_enraged`) wird der Griff zur Fessel
## (`State.ROOTED`): 2 bis 3 Ketten aus dem Boden halten die Figur an Ort und Stelle, ohne Zug und
## nie tödlich, jede mit eigenem Glied. Ein Blink zerreißt nur die schwächste (`holds_on_blink`,
## der Boss zerstört sie dann über `damage_chain`); erst die letzte reißt, wenn die Figur
## hinausblinkt. Den Sturm auf die gefesselte Figur startet der Deathknight; ist er vorbei, lässt
## er die Ketten los (`release`).
##
## In der Simulation entscheidet der Filter beim Anlegen der Kette, ob die Figur hinausblinkt
## (`DEATH_GRIP`, mit Blink abwendbar): Sie kann nicht selbst blinken. Der Fessel entkommt sie so
## nicht, sie zerschießt die Glieder. Zustand eines Echtzeit-Laufs; reine Mathematik, kein Node
## (Regel 5).

## Was der Todesgriff gerade tut.
enum State {
	## Wartet auf den nächsten Griff.
	IDLE,
	## Die Linie zielt auf die Figur.
	AIMING,
	## Die Kette hängt an der Figur und zieht sie zum Boss.
	BOUND,
	## Ketten aus dem Boden halten die Figur an Ort und Stelle (Fessel der Wut).
	ROOTED,
}

## Der Schaden, wenn die Figur beim Boss ankommt: tödlich, und kein Filter weicht ihm aus.
const LETHAL_DAMAGE: float = INF

var _config: DeathGripConfig
var _hp_multiplier: float = 1.0
var _state: State = State.IDLE
## Bis zum nächsten Zielen, in Millisekunden; negativ, solange der Griff in keiner Phase verfügbar
## war (dann beginnt die Uhr mit `first_cast_s`).
var _ms_until_next: float = -1.0
var _aim_ms: float = 0.0
var _direction: Vector2 = Vector2.RIGHT
var _center: Vector2
var _bound_radius: float = 0.0
var _boss_center: Vector2
var _arena_size: Vector2 = Vector2.ZERO
## So viele Ketten hängt die Fessel, die gerade zielt (0 = der Zug mit einer Kette).
var _root_count: int = 0
var _chains: Array[GripChain] = []
## Das Tempo dieses Zugs: höchstens `pull_speed`, langsamer, wenn die Figur nah steht
## (`min_pull_s`).
var _pull_speed: float = 0.0
## Bis der Zug tödlich sein darf, in Millisekunden.
var _pull_left_ms: float = 0.0
## Seit dem letzten Takt des Schadens, in Millisekunden.
var _tick_ms: float = 0.0
## Die Nummer der zuletzt angelegten Kette als Ziel (ab 1; der Boss hat 0).
var _last_chain_id: int = 0


## Der Griff mit dem Leben der Kettenglieder mal dem Faktor der Stufe.
static func create(config: DeathGripConfig, chain_hp_multiplier: float = 1.0) -> DeathGripAbility:
	var grip := DeathGripAbility.new()
	grip._config = config
	grip._hp_multiplier = chain_hp_multiplier
	return grip


func get_state() -> State:
	return _state


## Läuft gerade ein Griff (Zielen, Kette oder Fessel)? Dann steht der Boss, solange er nicht stürmt.
func is_busy() -> bool:
	return _state != State.IDLE


## Die Richtung, in die die Linie zielt.
func get_direction() -> Vector2:
	return _direction


## Wie weit das Zielen ist (0 bis 1); außerhalb 0.
func get_aim_progress() -> float:
	if _state != State.AIMING:
		return 0.0
	return clampf(1.0 - _aim_ms / (_config.aim_s * 1000.0), 0.0, 1.0)


## Wo die Ketten in der Fessel hängen werden, wenn die Figur jetzt bei `player_center` steht (beim
## Zielen der Fessel); sonst leer.
func get_aim_anchors(player_center: Vector2) -> Array[Vector2]:
	if _state != State.AIMING or _root_count <= 0:
		return []
	return _get_root_anchors(player_center, _root_count)


## Wo die Kette die Figur gerade hält (die Mitte des Kreises).
func get_bound_center() -> Vector2:
	return _center


## Die Ketten, die gerade an der Figur hängen (nur lesen).
func get_chains() -> Array[GripChain]:
	return _chains


## Hält die Kette die Figur gerade fest (Zug oder Fessel)?
func is_player_bound() -> bool:
	return _state == State.BOUND or _state == State.ROOTED


## Halten die übrigen Ketten die Figur, wenn sie jetzt blinkt? Nur in der Fessel mit mindestens zwei
## Ketten: Dann zerreißt der Blink nur die schwächste (`get_weakest_chain_id`).
func holds_on_blink() -> bool:
	return _state == State.ROOTED and _chains.size() >= 2


## Die Nummer der Kette mit dem wenigsten Leben (bei Gleichstand die erste); ohne Kette -1.
func get_weakest_chain_id() -> int:
	var weakest: GripChain = null
	for chain in _chains:
		if weakest == null or chain.hp < weakest.hp:
			weakest = chain
	return weakest.target_id if weakest != null else -1


## Der Kreis, in dem die gefesselte Figur bleiben muss (`null`, wenn sie nicht gefesselt ist).
func get_constraint() -> PlayerConstraint:
	if not is_player_bound():
		return null
	return PlayerConstraint.create(_center, _bound_radius)


## Die Kettenglieder als Ziele des Feuerballs (leer ohne Kette).
func get_targets() -> Array[CombatTarget]:
	var targets: Array[CombatTarget] = []
	if not is_player_bound():
		return targets
	for chain in _chains:
		var hitbox := CircleHitbox.create(
			chain.get_link_center(_center), _config.chain_hitbox_radius
		)
		targets.append(CombatTarget.create(chain.target_id, hitbox, CombatTarget.Kind.CHAIN))
	return targets


## Schaden am Kettenglied mit dieser Nummer; bei 0 Leben ist diese Kette zerstört, mit der letzten
## ist die Figur frei. Eine andere Nummer ändert nichts.
func damage_chain(chain_id: int, amount: float) -> void:
	if not is_player_bound():
		return
	for chain in _chains:
		if chain.target_id != chain_id:
			continue
		chain.hp = maxf(0.0, chain.hp - amount)
		if chain.hp <= 0.0:
			_chains.erase(chain)
		break
	if _chains.is_empty():
		_finish()


## Die Fessel lässt los (der Sturm auf die Figur ist vorbei); die Pause beginnt.
func release() -> void:
	if _state == State.ROOTED:
		_finish()


## Ein Schritt mit der Hitbox des Bosses, der Figur und der Phase. `may_start` ist falsch, solange
## eine andere Fähigkeit läuft: Ein fälliger Griff wartet. `is_enraged` macht aus einem neuen
## Griff die Fessel (`rng` würfelt die Zahl ihrer Ketten, `arena_size` hält sie in der Arena).
## Gibt den Schaden an der Figur zurück (tödlich, wenn sie beim Zug ankommt).
func advance(
	delta_ms: float,
	boss: CircleHitbox,
	player: CircleHitbox,
	phase: BossPhase.Phase,
	may_start: bool,
	hit_filter: PlayerHitFilter,
	is_enraged: bool = false,
	rng: RandomNumberGenerator = null,
	arena_size: Vector2 = Vector2.ZERO
) -> float:
	_boss_center = boss.center
	_arena_size = arena_size
	match _state:
		State.AIMING:
			_aim(delta_ms, boss, player, hit_filter)
			return 0.0
		State.BOUND:
			return _pull(delta_ms, boss, player)
		State.ROOTED:
			return _hold(delta_ms, player)
	if not _config.is_available_in(phase):
		return 0.0
	if _ms_until_next < 0.0:
		_ms_until_next = _config.first_cast_s * 1000.0
	_ms_until_next = maxf(0.0, _ms_until_next - delta_ms)
	if _ms_until_next <= 0.0 and may_start:
		_state = State.AIMING
		_aim_ms = _config.aim_s * 1000.0
		_root_count = _roll_root_count(rng) if is_enraged else 0
		_aim(0.0, boss, player, hit_filter)
	return 0.0


## Die Linie folgt der Figur; ist das Zielen vorbei, hängt die Kette (in der Simulation blinkt die
## Figur dabei vielleicht hinaus) oder die Fessel.
func _aim(
	delta_ms: float, boss: CircleHitbox, player: CircleHitbox, hit_filter: PlayerHitFilter
) -> void:
	var toward := (player.center - _boss_center).normalized()
	if not toward.is_zero_approx():
		_direction = toward
	_aim_ms -= delta_ms
	if _aim_ms > 0.0:
		return
	_center = player.center
	_bound_radius = player.radius + _config.hold_slack
	_tick_ms = 0.0
	_chains.clear()
	if _root_count > 0:
		_state = State.ROOTED
		for anchor in _get_root_anchors(_center, _root_count):
			_add_chain(anchor, _config.root_chain_hp)
		return
	if PlayerHitFilter.apply(hit_filter, CombatMechanic.Kind.DEATH_GRIP, 1.0) <= 0.0:
		_finish()
		return
	_state = State.BOUND
	_add_chain(boss.center, _config.chain_hp)
	var way := maxf(0.0, _center.distance_to(boss.center) - (boss.radius + player.radius))
	_pull_speed = minf(_config.pull_speed, way / _config.min_pull_s)
	_pull_left_ms = _config.min_pull_s * 1000.0


## Die Kette zieht einen Schritt; wer draußen steht, hat sie zerrissen. Berührt die Figur den Boss
## und ist `min_pull_s` vorbei, ist es tödlich.
func _pull(delta_ms: float, boss: CircleHitbox, player: CircleHitbox) -> float:
	if not get_constraint().contains(player.center):
		_finish()
		return 0.0
	_chains[0].anchor = boss.center
	var to_boss := boss.center - _center
	var remaining := to_boss.length() - (boss.radius + player.radius)
	_pull_left_ms -= delta_ms
	var travel := minf(_pull_speed * delta_ms / 1000.0, maxf(0.0, remaining))
	if remaining - travel <= 0.0 and _pull_left_ms <= 0.0:
		_finish()
		return LETHAL_DAMAGE
	_center += to_boss.normalized() * travel
	return _tick_damage(delta_ms)


## Die Fessel hält; wer draußen steht, hat die letzte Kette zerrissen.
func _hold(delta_ms: float, player: CircleHitbox) -> float:
	if not get_constraint().contains(player.center):
		_finish()
		return 0.0
	return _tick_damage(delta_ms)


## Der Schaden der hängenden Kette in diesem Schritt: je vollem Takt `damage_per_s` × Takt.
func _tick_damage(delta_ms: float) -> float:
	var tick_ms := _config.damage_tick_s * 1000.0
	_tick_ms += delta_ms
	var damage := 0.0
	while _tick_ms >= tick_ms:
		_tick_ms -= tick_ms
		damage += _config.damage_per_s * _config.damage_tick_s
	return damage


func _roll_root_count(rng: RandomNumberGenerator) -> int:
	if rng == null:
		return _config.root_min_chains
	return rng.randi_range(_config.root_min_chains, _config.root_max_chains)


## Wo die Ketten der Fessel um `player_center` hängen: die erste vom Boss weg, die übrigen
## gleichmäßig im Kreis, `root_chain_length` weit und so, dass ihr Glied in der Arena bleibt.
func _get_root_anchors(player_center: Vector2, count: int) -> Array[Vector2]:
	var away := (player_center - _boss_center).normalized()
	if away.is_zero_approx():
		away = Vector2.RIGHT
	var anchors: Array[Vector2] = []
	for index in count:
		var anchor := player_center + away.rotated(TAU * index / count) * _config.root_chain_length
		anchors.append(_inside_arena(anchor))
	return anchors


func _inside_arena(point: Vector2) -> Vector2:
	if _arena_size == Vector2.ZERO:
		return point
	var margin := Vector2(_config.chain_hitbox_radius, _config.chain_hitbox_radius)
	return point.clamp(margin, _arena_size - margin)


func _add_chain(anchor: Vector2, base_hp: float) -> void:
	_last_chain_id += 1
	_chains.append(GripChain.create(_last_chain_id, anchor, base_hp * _hp_multiplier))


## Der Griff ist vorbei; die Pause beginnt.
func _finish() -> void:
	_state = State.IDLE
	_chains.clear()
	_root_count = 0
	_ms_until_next = _config.cooldown_s * 1000.0
