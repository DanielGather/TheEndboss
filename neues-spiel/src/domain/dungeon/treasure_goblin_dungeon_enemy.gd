class_name TreasureGoblinDungeonEnemy
extends DungeonEnemy
## Der Schatz-Goblin im Lauf (PRD_Beute_Fortschrittskette 7.2 bis 7.4): Erst steht er und spottet
## (`taunt_s`, Clip `idle`, schon treffbar), dann flieht er (`TreasureGoblinFlee`, alle
## `retarget_interval_s` ein neues Ziel weit weg von der Figur). Er greift nie an und läuft durch
## die anderen Gegner hindurch. Bei jedem Verlust von `spill_every_hp_fraction` seines Lebens meldet
## er einen Beute-Spritzer (`take_spills`, je Schwelle genau einmal, nicht beim Tod; dann kommt der
## Jackpot). Nach `lifetime_s` entkommt er: `escape_duration_s` lang nicht treffbar, dann ist er weg
## (`has_left`, ohne Tod und ohne Beute). Rückstoß wirkt wie bei jedem Gegner.

enum Phase { TAUNT, FLEE, ESCAPING, GONE }

var phase: Phase = Phase.TAUNT

var _def: TreasureGoblinDef
var _world_size: Vector2 = Vector2.ZERO
var _area: PlayArea = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _age_ms: float = 0.0
var _phase_ms: float = 0.0
var _retarget_ms: float = 0.0
var _target: Vector2 = Vector2.ZERO
var _face_dx: float = 0.0
var _max_hp: float = 1.0
var _spilled_count: int = 0
var _pending_spills: int = 0


static func create(
	enemy_id: int, enemy_def: TreasureGoblinDef, spawn_position: Vector2, _walk_start_ms: float
) -> TreasureGoblinDungeonEnemy:
	var enemy := TreasureGoblinDungeonEnemy.new()
	enemy._init_common(enemy_id, spawn_position, enemy_def)
	enemy._def = enemy_def
	enemy._max_hp = enemy_def.hp
	enemy._target = spawn_position
	return enemy


## Die Arena und der eigene Zufall der Fluchtziele (aus dem Seed des Laufs); vor dem ersten Schritt.
## `area`: der Spielbereich, wenn er mitläuft (unendliche Karte); leer = Arena ab (0, 0).
func prepare(world_size: Vector2, rng_seed: int, area: PlayArea = null) -> void:
	_world_size = world_size
	_area = area
	_rng.seed = rng_seed


func get_def() -> EnemyDef:
	return _def


## Er greift nie an.
func attack(_delta_ms: float, _player_hitbox: CircleHitbox) -> EnemyAttackResult:
	return EnemyAttackResult.create(0.0, CombatMechanic.Kind.ENEMY_MELEE)


func get_frame_index() -> int:
	var clip := _def.sprite.idle if phase == Phase.TAUNT else _def.sprite.walk
	return SpriteSheetMath.get_frame_index_at_time(
		clip.frames.size(), clip.fps, clip.loop, _phase_ms
	)


## Wie lange er schon da ist (Millisekunden), für den Puls des Glanzes.
func get_age_ms() -> float:
	return _age_ms


## Wie weit das Entkommen ist (0 bis 1; 0 vorher), für das Verblassen der Ansicht.
func get_escape_progress() -> float:
	match phase:
		Phase.ESCAPING:
			return clampf(_phase_ms / (_def.escape_duration_s * 1000.0), 0.0, 1.0)
		Phase.GONE:
			return 1.0
	return 0.0


func is_targetable() -> bool:
	return phase == Phase.TAUNT or phase == Phase.FLEE


func has_left() -> bool:
	return phase == Phase.GONE


## Die Beute-Spritzer seit dem letzten Abholen (danach 0).
func take_spills() -> int:
	var spills := _pending_spills
	_pending_spills = 0
	return spills


## Wie beim Gegner, aber während des Entkommens nicht treffbar; ein Treffer, der ihn nicht tötet,
## zählt die überschrittenen Schwellen der Spritzer.
func take_damage(amount: float, source_id: StringName = &"") -> DamageTaken:
	if not is_targetable():
		return DamageTaken.missed()
	var taken := super(amount, source_id)
	if taken.landed and not is_dying():
		_count_spills()
	return taken


func _count_spills() -> void:
	var fraction := _def.spill_every_hp_fraction
	var lost := 1.0 - hp / _max_hp
	var max_spills := ceili(1.0 / fraction - 0.000001) - 1
	var due := mini(floori(lost / fraction + 0.000001), max_spills)
	if due > _spilled_count:
		_pending_spills += due - _spilled_count
		_spilled_count = due


func _step(delta_ms: float, player_position: Vector2, _hysteresis: float) -> Vector2:
	_age_ms += delta_ms
	_phase_ms += delta_ms
	match phase:
		Phase.TAUNT:
			_face_dx = player_position.x - position.x
			if _phase_ms >= _def.taunt_s * 1000.0:
				_enter(Phase.FLEE)
				_retarget(player_position)
		Phase.FLEE:
			return _flee(delta_ms, player_position)
		Phase.ESCAPING:
			if _phase_ms >= _def.escape_duration_s * 1000.0:
				_enter(Phase.GONE)
	return position


func _flee(delta_ms: float, player_position: Vector2) -> Vector2:
	if _age_ms >= _def.lifetime_s * 1000.0:
		_enter(Phase.ESCAPING)
		return position
	_retarget_ms -= delta_ms
	if _retarget_ms <= 0.0:
		_retarget(player_position)
	_face_dx = _target.x - position.x
	return position.move_toward(_target, _def.move_speed_px * delta_ms / 1000.0)


func _retarget(player_position: Vector2) -> void:
	_target = TreasureGoblinFlee.pick_target(
		player_position,
		_world_size,
		_def.edge_margin_px,
		_def.target_jitter_px,
		_rng,
		_area.get_origin() if _area != null else Vector2.ZERO
	)
	_retarget_ms = _def.retarget_interval_s * 1000.0


func _enter(next_phase: Phase) -> void:
	phase = next_phase
	_phase_ms = 0.0


## Er schaut, wohin er läuft (beim Spotten zur Figur), nicht wie die anderen immer zur Figur.
func _resolve_facing(_player_dx: float) -> PlayerMovement.Facing:
	return PlayerMovement.resolve_facing_toward_aim(
		_face_dx, facing, _def.sprite.facing_deadzone_px
	)
