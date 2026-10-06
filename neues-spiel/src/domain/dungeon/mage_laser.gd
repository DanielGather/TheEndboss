class_name MageLaser
extends RefCounted
## Der Laser eines Magiers (`updateMageAttack`, `updateLaserPhases`, `laserObb`,
## `beginLaserVisual`, `startLaserActiveVisual`, `endLaserActiveVisual`, `tickBeamEnd` und
## `advanceMageAnimation` in EnemyController.ts in TheIdle, Mechanik M10 und M6 in PLAN.md).
##
## Die Logik ist die Quelle der Wahrheit; Cast-Animation und Strahl-Bild folgen ihr nur. Phasen:
## Warten (beim Spawn die Pause als Schonfrist) → Vorwarnung (die Richtung zur Figur wird beim
## Beginn fest, "Richtung wird beim Start des Angriffs fixiert", PRD 6.1) → Strahl (trifft die Figur
## sofort und dann alle `laser_hit_interval_ms`, solange ihr Kreis das gedrehte Rechteck von der
## Mitte des Magiers bis `laser_length_px` mit `laser_width_px` Breite berührt) → Pause. Während
## Vorwarnung und Strahl steht der Magier (`is_channeling`) und wird beim Auseinanderschieben nicht
## bewegt. Zustand eines Laufs, nie im Spielstand.
##
## Die Uhr der Animation: Ein Wechsel des Cast-Abschnitts setzt sie auf 0, das Delta desselben
## Schritts zählt danach schon mit (Reihenfolge der Referenz: erst die Phasen, dann die Animation).

## Die Phase des Angriffs (`LaserPhase`).
enum Phase {
	IDLE,
	TELEGRAPH,
	ACTIVE,
	COOLDOWN,
}

## Der Abschnitt der Cast-Animation (`MageCastStage`); `NONE` = Schweben.
enum CastStage {
	NONE,
	WINDUP,
	ACTIVE,
	RECOIL,
}

## Welches Bild des Strahls zu sehen ist; `NONE` = kein Strahl.
enum BeamPhase {
	NONE,
	TELEGRAPH,
	ACTIVE,
	END,
}

var _enemy_def: MageEnemyDef
var _phase: Phase = Phase.IDLE
var _phase_remaining_ms: float = 0.0
var _angle_rad: float = 0.0
var _hit_cooldown_remaining_ms: float = 0.0
var _cast_stage: CastStage = CastStage.NONE
var _clip_elapsed_ms: float = 0.0
var _beam_phase: BeamPhase = BeamPhase.NONE
var _beam_end_remaining_ms: float = 0.0
var _cast_facing: PlayerMovement.Facing = PlayerMovement.Facing.RIGHT
var _beam_origin: Vector2 = Vector2.ZERO


## `walk_start_ms` ist die Startzeit im Schwebe-Clip (zufällig gewählt vom Aufrufer, M13).
static func create(enemy_def: MageEnemyDef, walk_start_ms: float) -> MageLaser:
	var laser := MageLaser.new()
	laser._enemy_def = enemy_def
	laser._phase_remaining_ms = enemy_def.laser_cooldown_ms
	laser._clip_elapsed_ms = walk_start_ms
	return laser


## Ein Schritt (das gedeckelte Delta in Millisekunden). `position` ist die Mitte des Magiers,
## `player_hitbox` der Kreis der Figur. Gibt den Schaden an der Figur zurück.
func advance(delta_ms: float, position: Vector2, player_hitbox: CircleHitbox) -> float:
	_tick_beam_end(delta_ms)
	var damage := _advance_phase(delta_ms, position, player_hitbox)
	_advance_animation(delta_ms)
	return damage


func get_phase() -> Phase:
	return _phase


## Die Richtung des Strahls im Bogenmaß (beim Beginn der Vorwarnung festgelegt).
func get_angle() -> float:
	return _angle_rad


## Steht der Magier fest, weil er zielt oder feuert (Vorwarnung und Strahl)?
func is_channeling() -> bool:
	return _phase == Phase.TELEGRAPH or _phase == Phase.ACTIVE


func get_cast_stage() -> CastStage:
	return _cast_stage


func get_beam_phase() -> BeamPhase:
	return _beam_phase


## Die Schadenszone des Strahls: ein gedrehtes Rechteck ab der Mitte des Magiers. Die lokale
## x-Achse (`half_thickness_px`) liegt in Strahlrichtung, wie in `laserObb`.
func get_laser_shape(position: Vector2) -> ObbShape:
	var half_length := _enemy_def.laser_length_px / 2.0
	var direction := Vector2.from_angle(_angle_rad)
	return ObbShape.create(
		position + direction * half_length, _angle_rad, half_length, _enemy_def.laser_width_px / 2.0
	)


## Wo das Strahl-Bild beginnt (`beamMuzzlePoint`, beim Beginn der Vorwarnung festgelegt wie
## `beam.place`): die Mitte des Magiers plus die Richtung mal `beam_origin_radius_px` mal
## `beam_scale`. Der Strahl bleibt dort, auch wenn der Magier beim Verblassen schon weiterschwebt.
func get_beam_origin() -> Vector2:
	return _beam_origin


## Die Blickrichtung: während eines Casts fest auf der Seite des Strahls (der Rückstoß soll nicht
## umspringen), sonst zur Figur mit Totzone (`player_dx` = x der Figur minus x des Magiers).
func resolve_facing(
	current: PlayerMovement.Facing, player_dx: float, deadzone_px: float
) -> PlayerMovement.Facing:
	if _cast_stage != CastStage.NONE:
		return _cast_facing
	return PlayerMovement.resolve_facing_toward_aim(player_dx, current, deadzone_px)


## Das Bild (0-basiert, Position im jeweiligen Clip): Schweben läuft immer (auch im Stand), die
## Cast-Abschnitte halten ihr letztes Bild. Die Vorwarnung wird auf die Vorwarnzeit beschleunigt,
## wenn sie mit ihren fps länger dauern würde.
func get_frame_index() -> int:
	var sprite := _enemy_def.sprite
	match _cast_stage:
		CastStage.WINDUP:
			var frame_count := sprite.cast_windup.frames.size()
			var telegraph_s := _enemy_def.laser_telegraph_ms / 1000.0
			var windup_fps := maxf(sprite.cast_windup.fps, frame_count / telegraph_s)
			return SpriteSheetMath.get_frame_index_at_time(
				frame_count, windup_fps, false, _clip_elapsed_ms
			)
		CastStage.ACTIVE:
			return _frame_index_of(sprite.cast_active, false)
		CastStage.RECOIL:
			return _frame_index_of(sprite.cast_recoil, false)
	return _frame_index_of(sprite.walk, sprite.walk.loop)


func _advance_phase(delta_ms: float, position: Vector2, player_hitbox: CircleHitbox) -> float:
	_phase_remaining_ms -= delta_ms
	match _phase:
		Phase.IDLE:
			if _phase_remaining_ms <= 0.0:
				_begin_telegraph(position, player_hitbox.center)
		Phase.TELEGRAPH:
			if _phase_remaining_ms <= 0.0:
				_phase = Phase.ACTIVE
				_phase_remaining_ms = _enemy_def.laser_duration_sec * 1000.0
				_hit_cooldown_remaining_ms = 0.0
				_beam_phase = BeamPhase.ACTIVE
				_set_cast_stage(CastStage.ACTIVE)
		Phase.ACTIVE:
			return _advance_active(delta_ms, position, player_hitbox)
		Phase.COOLDOWN:
			if _phase_remaining_ms <= 0.0:
				_phase = Phase.IDLE
	return 0.0


func _begin_telegraph(position: Vector2, player_position: Vector2) -> void:
	_phase = Phase.TELEGRAPH
	_phase_remaining_ms = _enemy_def.laser_telegraph_ms
	_angle_rad = (player_position - position).angle()
	var sprite := _enemy_def.sprite
	_beam_origin = (
		position + Vector2.from_angle(_angle_rad) * sprite.beam_origin_radius_px * sprite.beam_scale
	)
	# `cos(Winkel) >= 0` der Referenz, über das Vorzeichen von x: Der Winkel ist hier in 32 Bit
	# gerechnet, `cos(-PI / 2)` käme knapp unter 0 heraus und senkrecht wäre links statt rechts.
	var is_beam_to_the_right := player_position.x - position.x >= 0.0
	_cast_facing = (
		PlayerMovement.Facing.RIGHT if is_beam_to_the_right else PlayerMovement.Facing.LEFT
	)
	# Ein noch verblassender Strahl des letzten Angriffs weicht dem neuen (seine Restzeit zählt nur
	# in `END`, und dort setzt sie das nächste Ende neu).
	_beam_phase = BeamPhase.TELEGRAPH
	_set_cast_stage(CastStage.WINDUP)


func _advance_active(delta_ms: float, position: Vector2, player_hitbox: CircleHitbox) -> float:
	_hit_cooldown_remaining_ms = maxf(0.0, _hit_cooldown_remaining_ms - delta_ms)
	var damage := 0.0
	var is_hit := WarlockHitbox.circle_intersects_obb(player_hitbox, get_laser_shape(position))
	if _hit_cooldown_remaining_ms <= 0.0 and is_hit:
		damage = _enemy_def.laser_damage
		_hit_cooldown_remaining_ms = _enemy_def.laser_hit_interval_ms

	if _phase_remaining_ms <= 0.0:
		_phase = Phase.COOLDOWN
		_phase_remaining_ms = _enemy_def.laser_cooldown_ms
		_beam_phase = BeamPhase.END
		_beam_end_remaining_ms = _enemy_def.sprite.beam_end_ms
		_set_cast_stage(CastStage.RECOIL)
	return damage


func _tick_beam_end(delta_ms: float) -> void:
	if _beam_phase != BeamPhase.END:
		return
	_beam_end_remaining_ms -= delta_ms
	if _beam_end_remaining_ms <= 0.0:
		_beam_phase = BeamPhase.NONE


func _advance_animation(delta_ms: float) -> void:
	_clip_elapsed_ms += delta_ms
	if _cast_stage != CastStage.RECOIL:
		return
	var recoil := _enemy_def.sprite.cast_recoil
	if (
		_clip_elapsed_ms
		>= SpriteSheetMath.get_animation_duration_ms(recoil.frames.size(), recoil.fps)
	):
		_set_cast_stage(CastStage.NONE)


func _set_cast_stage(stage: CastStage) -> void:
	_cast_stage = stage
	_clip_elapsed_ms = 0.0


func _frame_index_of(clip: SpriteClipDef, loop: bool) -> int:
	return SpriteSheetMath.get_frame_index_at_time(
		clip.frames.size(), clip.fps, loop, _clip_elapsed_ms
	)
