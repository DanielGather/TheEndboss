extends GutTest

# Neu: die Darstellung, die der Laser-Logik folgt (`beginLaserVisual`, `startLaserActiveVisual`,
# `endLaserActiveVisual`, `tickBeamEnd`, `advanceMageAnimation`, `updateAnimatedState` in
# EnemyController.ts, M6 und M10 in PLAN.md): Strahl-Bild je Phase, Cast-Abschnitte, Blickrichtung.
# Der Magier aus `EnemyFixture`: Vorwarnung 500 ms, Strahl 2,5 s, Pause 1500 ms; Schweben 6 Bilder,
# Cast-Abschnitte 3, 2 und 2 Bilder, alle mit 10 fps; `beam_end_ms` 150.

const MAGE: Vector2 = Vector2.ZERO

var _enemy_def: MageEnemyDef


func before_each() -> void:
	_enemy_def = EnemyFixture.build_mage()


func _player(x: float, y: float = 0.0) -> CircleHitbox:
	return CircleHitbox.create(Vector2(x, y), 10.0)


## Lässt `duration_ms` vergehen, den letzten Millisekunden-Schritt einzeln: Ein Phasenwechsel setzt
## die Uhr der Animation auf 0, und das Delta desselben Frames zählt danach schon mit (wie in
## `advanceMageAnimation`). So steht die Uhr nach einem Wechsel bei 1 ms.
func _let_pass(laser: MageLaser, duration_ms: float, player: CircleHitbox = null) -> void:
	var target := _player(300.0) if player == null else player
	laser.advance(duration_ms - 1.0, MAGE, target)
	laser.advance(1.0, MAGE, target)


## Bis in die Vorwarnung, dann bis in den Strahl, dann bis in den Rückstoß.
func _until_recoil(laser: MageLaser) -> void:
	_let_pass(laser, 1500.0)
	_let_pass(laser, 500.0)
	_let_pass(laser, 2500.0)


func test_there_is_no_beam_before_the_first_attack() -> void:
	var laser := MageLaser.create(_enemy_def, 0.0)
	laser.advance(1000.0, MAGE, _player(300.0))

	assert_eq(laser.get_beam_phase(), MageLaser.BeamPhase.NONE)
	assert_eq(laser.get_cast_stage(), MageLaser.CastStage.NONE)


func test_the_beam_shows_telegraph_then_active_then_fades_for_its_end_time() -> void:
	var laser := MageLaser.create(_enemy_def, 0.0)
	laser.advance(1500.0, MAGE, _player(300.0))
	assert_eq(laser.get_beam_phase(), MageLaser.BeamPhase.TELEGRAPH)
	laser.advance(500.0, MAGE, _player(300.0))
	assert_eq(laser.get_beam_phase(), MageLaser.BeamPhase.ACTIVE)
	laser.advance(2500.0, MAGE, _player(300.0))
	assert_eq(laser.get_beam_phase(), MageLaser.BeamPhase.END)

	laser.advance(149.0, MAGE, _player(300.0))
	assert_eq(laser.get_beam_phase(), MageLaser.BeamPhase.END)
	laser.advance(1.0, MAGE, _player(300.0))
	assert_eq(laser.get_beam_phase(), MageLaser.BeamPhase.NONE)


func test_the_fade_time_comes_from_the_sprite_config() -> void:
	_enemy_def.sprite.beam_end_ms = 400
	var laser := MageLaser.create(_enemy_def, 0.0)
	laser.advance(1500.0, MAGE, _player(300.0))
	laser.advance(500.0, MAGE, _player(300.0))
	laser.advance(2500.0, MAGE, _player(300.0))
	laser.advance(399.0, MAGE, _player(300.0))

	assert_eq(laser.get_beam_phase(), MageLaser.BeamPhase.END)


func test_the_beam_starts_at_the_origin_radius_in_its_direction() -> void:
	_enemy_def.sprite.beam_origin_radius_px = 5.0
	_enemy_def.sprite.beam_scale = 2.0
	var laser := MageLaser.create(_enemy_def, 0.0)
	laser.advance(1500.0, Vector2(100.0, 100.0), _player(100.0, 400.0))

	var origin := laser.get_beam_origin()

	assert_almost_eq(origin.x, 100.0, 0.001)
	assert_almost_eq(origin.y, 110.0, 0.001)


func test_the_beam_stays_where_it_began_while_it_fades() -> void:
	var laser := MageLaser.create(_enemy_def, 0.0)
	laser.advance(1500.0, Vector2(100.0, 100.0), _player(400.0, 100.0))
	laser.advance(500.0, Vector2(100.0, 100.0), _player(400.0, 100.0))
	laser.advance(2500.0, Vector2(100.0, 100.0), _player(400.0, 100.0))
	laser.advance(50.0, Vector2(300.0, 300.0), _player(400.0, 100.0))

	assert_eq(laser.get_beam_phase(), MageLaser.BeamPhase.END)
	assert_eq(laser.get_beam_origin(), Vector2(100.0, 100.0))


func test_the_cast_stages_follow_the_phases() -> void:
	var laser := MageLaser.create(_enemy_def, 0.0)
	_let_pass(laser, 1500.0)
	assert_eq(laser.get_cast_stage(), MageLaser.CastStage.WINDUP)
	_let_pass(laser, 500.0)
	assert_eq(laser.get_cast_stage(), MageLaser.CastStage.ACTIVE)
	_let_pass(laser, 2500.0)
	assert_eq(laser.get_cast_stage(), MageLaser.CastStage.RECOIL)


func test_the_recoil_plays_once_and_then_the_mage_floats_from_its_first_frame() -> void:
	var laser := MageLaser.create(_enemy_def, 0.0)
	_until_recoil(laser)
	laser.advance(149.0, MAGE, _player(300.0))
	assert_eq(laser.get_frame_index(), 1, "Rückstoß, zweites Bild nach 150 ms")

	laser.advance(50.0, MAGE, _player(300.0))

	assert_eq(laser.get_cast_stage(), MageLaser.CastStage.NONE)
	assert_eq(laser.get_frame_index(), 0)


func test_the_windup_plays_at_its_fps_when_the_telegraph_is_long_enough() -> void:
	# 3 Bilder in 500 ms bräuchten 6 fps, der Clip hat 10: Nach 200 ms Bild 3 (Index 2).
	var laser := MageLaser.create(_enemy_def, 0.0)
	_let_pass(laser, 1500.0)
	laser.advance(198.0, MAGE, _player(300.0))
	assert_eq(laser.get_frame_index(), 1)
	laser.advance(1.0, MAGE, _player(300.0))
	assert_eq(laser.get_frame_index(), 2)


func test_a_short_telegraph_speeds_the_windup_up_to_fit() -> void:
	# Vorwarnung 150 ms: 3 Bilder brauchen 20 fps; nach 100 ms Bild 3 (Index 2).
	_enemy_def.laser_telegraph_ms = 150.0
	var laser := MageLaser.create(_enemy_def, 0.0)
	_let_pass(laser, 1500.0)
	laser.advance(98.0, MAGE, _player(300.0))
	assert_eq(laser.get_frame_index(), 1)
	laser.advance(1.0, MAGE, _player(300.0))
	assert_eq(laser.get_frame_index(), 2)


func test_the_active_stage_holds_its_last_frame() -> void:
	# 2 Bilder mit 10 fps: Nach 400 ms stünde eine Schleife wieder auf Bild 1 (Index 0).
	var laser := MageLaser.create(_enemy_def, 0.0)
	_let_pass(laser, 1500.0)
	_let_pass(laser, 500.0)
	laser.advance(399.0, MAGE, _player(300.0))

	assert_eq(laser.get_frame_index(), 1)


func test_while_floating_the_mage_loops_its_walk_clip_from_the_start_time() -> void:
	var laser := MageLaser.create(_enemy_def, 250.0)
	assert_eq(laser.get_frame_index(), 2)

	laser.advance(400.0, MAGE, _player(300.0))

	assert_eq(laser.get_frame_index(), 0, "650 ms: Bild 7 ist wieder Bild 1")


func test_outside_a_cast_the_mage_looks_at_the_player_with_the_deadzone() -> void:
	var laser := MageLaser.create(_enemy_def, 0.0)
	var right := PlayerMovement.Facing.RIGHT

	assert_eq(laser.resolve_facing(right, -5.0, 4.0), PlayerMovement.Facing.LEFT)
	assert_eq(laser.resolve_facing(right, -4.0, 4.0), right, "in der Totzone bleibt der Blick")


func test_the_telegraph_turns_the_mage_to_the_beam_side_and_keeps_it_until_the_recoil_ends(
) -> void:
	var laser := MageLaser.create(_enemy_def, 0.0)
	_let_pass(laser, 1500.0, _player(-300.0))
	var right := PlayerMovement.Facing.RIGHT

	assert_eq(laser.resolve_facing(right, 500.0, 4.0), PlayerMovement.Facing.LEFT)
	_let_pass(laser, 500.0)
	_let_pass(laser, 2500.0)
	assert_eq(laser.resolve_facing(right, 500.0, 4.0), PlayerMovement.Facing.LEFT, "Rückstoß")
	laser.advance(200.0, MAGE, _player(300.0))
	assert_eq(laser.resolve_facing(PlayerMovement.Facing.LEFT, 500.0, 4.0), right)


func test_a_straight_up_beam_counts_as_facing_right() -> void:
	# `cos(Winkel) >= 0`: senkrecht ist rechts.
	var laser := MageLaser.create(_enemy_def, 0.0)
	laser.advance(1500.0, MAGE, _player(0.0, -300.0))

	assert_eq(
		laser.resolve_facing(PlayerMovement.Facing.LEFT, -500.0, 4.0), PlayerMovement.Facing.RIGHT
	)


func test_the_recoil_uses_its_own_clip() -> void:
	# Rückstoß mit 5 fps: nach 150 ms noch Bild 1; der Clip der Aktivphase (10 fps) stünde auf Bild
	# 2.
	_enemy_def.sprite.cast_recoil.fps = 5.0
	var laser := MageLaser.create(_enemy_def, 0.0)
	_until_recoil(laser)
	laser.advance(149.0, MAGE, _player(300.0))

	assert_eq(laser.get_frame_index(), 0)
