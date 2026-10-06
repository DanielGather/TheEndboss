extends GutTest

# Neu (die Referenz hat keine Tests zu EnemyController.ts): M10 des Inventars in PLAN.md,
# `updateMageAttack`, `updateLaserPhases`, `laserObb`, `beginLaserVisual`, `tickBeamEnd` und
# `advanceMageAnimation`. Der Magier aus `EnemyFixture`: Schaden 4, Strahl 2,5 s, Länge 900, Breite
# 12, Vorwarnung 500 ms, Pause 1500 ms, Trefferintervall 400 ms. Der Magier steht bei (0, 0), die
# Figur (Radius 10) rechts von ihm: Der Strahl zeigt nach rechts.

const MAGE: Vector2 = Vector2.ZERO

var _enemy_def: MageEnemyDef


func before_each() -> void:
	_enemy_def = EnemyFixture.build_mage()


func _player(x: float, y: float = 0.0) -> CircleHitbox:
	return CircleHitbox.create(Vector2(x, y), 10.0)


func _laser() -> MageLaser:
	return MageLaser.create(_enemy_def, 0.0)


## Bis zum Beginn des Strahls (Pause 1500, Vorwarnung 500), Figur bei (300, 0).
func _until_active() -> MageLaser:
	var laser := _laser()
	laser.advance(1500.0, MAGE, _player(300.0))
	laser.advance(500.0, MAGE, _player(300.0))
	return laser


func test_the_first_attack_waits_for_the_pause() -> void:
	var laser := _laser()
	laser.advance(1499.0, MAGE, _player(300.0))
	assert_eq(laser.get_phase(), MageLaser.Phase.IDLE)

	laser.advance(1.0, MAGE, _player(300.0))

	assert_eq(laser.get_phase(), MageLaser.Phase.TELEGRAPH)


func test_the_telegraph_fixes_the_direction_to_the_player() -> void:
	var laser := _laser()
	laser.advance(1500.0, MAGE, _player(0.0, 300.0))
	laser.advance(100.0, MAGE, _player(300.0))

	assert_almost_eq(laser.get_angle(), PI / 2.0, 0.0001, "nach unten, wie beim Beginn")


func test_after_the_telegraph_the_beam_is_active() -> void:
	var laser := _laser()
	laser.advance(1500.0, MAGE, _player(300.0))
	laser.advance(499.0, MAGE, _player(300.0))
	assert_eq(laser.get_phase(), MageLaser.Phase.TELEGRAPH)

	assert_eq(laser.advance(1.0, MAGE, _player(300.0)), 0.0, "der Wechsel trifft noch nicht")
	assert_eq(laser.get_phase(), MageLaser.Phase.ACTIVE)


func test_the_beam_hits_at_once_and_then_every_hit_interval() -> void:
	var laser := _until_active()

	assert_eq(laser.advance(16.0, MAGE, _player(300.0)), 4.0)
	assert_eq(laser.advance(399.0, MAGE, _player(300.0)), 0.0)
	assert_eq(laser.advance(1.0, MAGE, _player(300.0)), 4.0)


func test_damage_and_hit_interval_come_from_the_config() -> void:
	_enemy_def.laser_damage = 7.0
	_enemy_def.laser_hit_interval_ms = 100.0
	var laser := _until_active()

	assert_eq(laser.advance(16.0, MAGE, _player(300.0)), 7.0)
	assert_eq(laser.advance(99.0, MAGE, _player(300.0)), 0.0)
	assert_eq(laser.advance(1.0, MAGE, _player(300.0)), 7.0)


func test_the_beam_hits_a_player_touching_its_side_but_not_beyond() -> void:
	# Halbe Breite 6, Radius 10: bei y = 16 berührt der Kreis den Strahl.
	assert_eq(_until_active().advance(16.0, MAGE, _player(300.0, 16.0)), 4.0)
	assert_eq(_until_active().advance(16.0, MAGE, _player(300.0, 16.1)), 0.0)
	assert_eq(_until_active().advance(16.0, MAGE, _player(300.0, -16.0)), 4.0)


func test_the_beam_starts_at_the_mage_and_ends_after_its_length() -> void:
	assert_eq(_until_active().advance(16.0, MAGE, _player(-10.0)), 4.0, "berührt den Anfang")
	assert_eq(_until_active().advance(16.0, MAGE, _player(-10.1)), 0.0, "hinter dem Magier")
	assert_eq(_until_active().advance(16.0, MAGE, _player(910.0)), 4.0, "berührt das Ende")
	assert_eq(_until_active().advance(16.0, MAGE, _player(910.1)), 0.0, "hinter dem Ende")


func test_the_length_and_width_come_from_the_config() -> void:
	_enemy_def.laser_length_px = 400.0
	_enemy_def.laser_width_px = 40.0

	assert_eq(_until_active().advance(16.0, MAGE, _player(410.1)), 0.0)
	assert_eq(_until_active().advance(16.0, MAGE, _player(300.0, 30.0)), 4.0)


func test_a_player_who_walks_into_the_beam_is_hit_then() -> void:
	var laser := _until_active()
	assert_eq(laser.advance(16.0, MAGE, _player(300.0, 200.0)), 0.0)

	assert_eq(laser.advance(16.0, MAGE, _player(300.0)), 4.0)


func test_the_beam_lasts_its_duration_then_pauses_without_damage() -> void:
	var laser := _until_active()
	laser.advance(2499.0, MAGE, _player(300.0))
	assert_eq(laser.get_phase(), MageLaser.Phase.ACTIVE)

	laser.advance(1.0, MAGE, _player(300.0))
	assert_eq(laser.get_phase(), MageLaser.Phase.COOLDOWN)
	assert_eq(laser.advance(1000.0, MAGE, _player(300.0)), 0.0)


func test_after_the_pause_the_next_attack_begins() -> void:
	var laser := _until_active()
	laser.advance(2500.0, MAGE, _player(300.0))
	laser.advance(1499.0, MAGE, _player(300.0))
	assert_eq(laser.get_phase(), MageLaser.Phase.COOLDOWN)

	laser.advance(1.0, MAGE, _player(300.0))
	assert_eq(laser.get_phase(), MageLaser.Phase.IDLE)
	laser.advance(1.0, MAGE, _player(0.0, -300.0))
	assert_eq(laser.get_phase(), MageLaser.Phase.TELEGRAPH)
	assert_almost_eq(laser.get_angle(), -PI / 2.0, 0.0001, "neue Richtung zur Figur")


func test_the_mage_channels_during_telegraph_and_beam_only() -> void:
	var laser := _laser()
	assert_false(laser.is_channeling(), "Warten")
	laser.advance(1500.0, MAGE, _player(300.0))
	assert_true(laser.is_channeling(), "Vorwarnung")
	laser.advance(500.0, MAGE, _player(300.0))
	assert_true(laser.is_channeling(), "Strahl")
	laser.advance(2500.0, MAGE, _player(300.0))
	assert_false(laser.is_channeling(), "Pause")


func test_telegraph_and_beam_duration_come_from_the_config() -> void:
	_enemy_def.laser_telegraph_ms = 200.0
	_enemy_def.laser_duration_sec = 1.0
	var laser := _laser()
	laser.advance(1500.0, MAGE, _player(300.0))
	laser.advance(199.0, MAGE, _player(300.0))
	assert_eq(laser.get_phase(), MageLaser.Phase.TELEGRAPH)
	laser.advance(1.0, MAGE, _player(300.0))
	assert_eq(laser.get_phase(), MageLaser.Phase.ACTIVE)

	laser.advance(999.0, MAGE, _player(300.0))
	assert_eq(laser.get_phase(), MageLaser.Phase.ACTIVE)
	laser.advance(1.0, MAGE, _player(300.0))
	assert_eq(laser.get_phase(), MageLaser.Phase.COOLDOWN)


func test_every_new_beam_hits_at_once_even_after_a_long_hit_interval() -> void:
	# Intervall 3000 ms: Am Ende des ersten Strahls blieben noch 500 ms übrig.
	_enemy_def.laser_hit_interval_ms = 3000.0
	var laser := _until_active()
	assert_eq(laser.advance(16.0, MAGE, _player(300.0)), 4.0)
	laser.advance(2484.0, MAGE, _player(300.0))
	laser.advance(1500.0, MAGE, _player(300.0))
	laser.advance(1.0, MAGE, _player(300.0))
	laser.advance(500.0, MAGE, _player(300.0))
	assert_eq(laser.get_phase(), MageLaser.Phase.ACTIVE)

	assert_eq(laser.advance(16.0, MAGE, _player(300.0)), 4.0)
