class_name WarlockBoltTestCase
extends GutTest
## Gemeinsame Hilfen der Tests zum Geschoss des Warlock: eine Config mit runden Zahlen (Tempo 100,
## Schaden 5, Trefferradius 10, Rand 30, fester Takt), eine kleine Arena (1000 x 800) und ein
## Schritt der Fähigkeit mit kurzen Namen.

const ARENA_SIZE: Vector2 = Vector2(1000.0, 800.0)
const BOSS: Vector2 = Vector2(100.0, 100.0)


func _config(interval_s: float = 1.0) -> WarlockBoltConfig:
	var config := WarlockBoltConfig.new()
	config.damage = 5.0
	config.speed = 100.0
	config.min_interval_s = interval_s
	config.max_interval_s = interval_s
	config.hit_radius = 10.0
	config.arena_exit_margin = 30.0
	return config


func _player_at(point: Vector2, radius: float = 10.0) -> CircleHitbox:
	return CircleHitbox.create(point, radius)


func _far_player() -> CircleHitbox:
	return BossMoverFixture.far_player()


func _advance(
	ability: WarlockBoltAbility,
	delta_ms: float,
	player: CircleHitbox = null,
	boss_position: Vector2 = BOSS,
	divisor: float = 1.0,
	rng: RandomNumberGenerator = null
) -> WarlockAbilityTick:
	return ability.advance(
		delta_ms,
		boss_position,
		player if player != null else _far_player(),
		ARENA_SIZE,
		divisor,
		rng if rng != null else BossMoverFixture.seeded(1)
	)
