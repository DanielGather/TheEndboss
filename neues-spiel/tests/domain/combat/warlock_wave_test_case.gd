class_name WarlockWaveTestCase
extends GutTest
## Gemeinsame Hilfen der Tests zur Welle des Warlock: eine Config mit runden Zahlen und eine Arena,
## deren weiteste Ecke vom Boss in der Ecke (0, 0) genau 1000 entfernt ist (6-8-10: Arena 600 x
## 800).
##
## Welle: Schaden 20, Takt 3 s, Tempo 100, Länge von 60 auf 260 in 2 s (linear: nach 1 s 160), Dicke
## 10 (halbe Dicke 5), kein Padding, Reichweite 100 %, Start-Radius 0. Die Optik ist die der
## Referenz (keine zusätzliche Drehung).

const ARENA_SIZE: Vector2 = Vector2(600.0, 800.0)
const BOSS_IN_CORNER: Vector2 = Vector2(0.0, 0.0)


func _wave_config() -> WarlockWaveConfig:
	var config := WarlockWaveConfig.new()
	config.damage = 20.0
	config.interval_s = 3.0
	config.start_radius = 0.0
	config.reach_percent = 100.0
	config.speed = 100.0
	config.start_length_px = 60.0
	config.end_length_px = 260.0
	config.growth_duration_s = 2.0
	config.growth_curve = WarlockHitbox.GrowthCurve.LINEAR
	config.thickness_px = 10.0
	config.hitbox_padding_px = 0.0
	return config


func _ability(config: WarlockWaveConfig = null) -> WarlockWaveAbility:
	return WarlockWaveAbility.create(
		config if config != null else _wave_config(), WarlockFixture.build_visual_config()
	)


func _player_at(point: Vector2, radius: float = 10.0) -> CircleHitbox:
	return CircleHitbox.create(point, radius)


## Löst die Welle jetzt aus, ohne dass sie sich bewegt (Schritt von 0 ms), in Richtung `aim_point`.
## So lässt sich die Figur danach an eine andere Stelle setzen: Die Welle hat ihre Richtung schon.
func _launch_toward(ability: WarlockWaveAbility, aim_point: Vector2) -> void:
	_advance(ability, 0.0, _player_at(aim_point))


func _advance(
	ability: WarlockWaveAbility,
	delta_ms: float,
	player: CircleHitbox = null,
	boss_position: Vector2 = BOSS_IN_CORNER,
	divisor: float = 1.0
) -> WarlockAbilityTick:
	return ability.advance(
		delta_ms,
		boss_position,
		player if player != null else BossMoverFixture.far_player(),
		ARENA_SIZE,
		divisor
	)
