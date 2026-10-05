class_name WarlockPillarTestCase
extends GutTest
## Gemeinsame Hilfen der Tests zu den Feuersäulen des Warlock: eine Config mit runden Zahlen, die
## Optik der Referenz (Ellipse 42 x 15, Ausklingen 200 ms) und eine Arena von 1000 x 800.
##
## Säulen: Schaden 8, höchstens 3 gleichzeitig, Abstand 0,25 s, Warnung 1 s, aktiv 2,5 s,
## Zonen-Radius 50 mit Zusatzrand 10 (Rand beim Platzieren also 60). Der Zufall ist ein Generator
## mit Seed 1, der über alle Schritte eines Tests geteilt wird (`rng`): Seed 1 würfelt zuerst
## 0,3295590877533 und 0,27659484744072 (siehe test_boss_mover_targets.gd).

const ARENA_SIZE: Vector2 = Vector2(1000.0, 800.0)

var rng: RandomNumberGenerator


func before_each() -> void:
	rng = BossMoverFixture.seeded(1)


func _pillars_config() -> WarlockPillarsConfig:
	var config := WarlockPillarsConfig.new()
	config.damage = 8.0
	config.zone_count = 3
	config.spawn_interval_s = 0.25
	config.warning_duration_s = 1.0
	config.active_duration_s = 2.5
	config.zone_radius = 50.0
	config.spawn_margin_px = 10.0
	return config


## Eine Config mit nur einer Säule und so großem Abstand, dass es nie eine zweite gibt.
func _single_pillar_config() -> WarlockPillarsConfig:
	var config := _pillars_config()
	config.zone_count = 1
	config.spawn_interval_s = 100000.0
	return config


func _ability(
	config: WarlockPillarsConfig = null, visual: WarlockVisualConfig = null
) -> WarlockPillarAbility:
	return WarlockPillarAbility.create(
		config if config != null else _pillars_config(),
		visual if visual != null else WarlockFixture.build_visual_config()
	)


func _player_at(point: Vector2, radius: float = 10.0) -> CircleHitbox:
	return CircleHitbox.create(point, radius)


func _far_player() -> CircleHitbox:
	return BossMoverFixture.far_player()


func _advance(
	ability: WarlockPillarAbility,
	delta_ms: float,
	player: CircleHitbox = null,
	divisor: float = 1.0
) -> WarlockAbilityTick:
	return ability.advance(
		delta_ms, player if player != null else _far_player(), ARENA_SIZE, divisor, rng
	)
