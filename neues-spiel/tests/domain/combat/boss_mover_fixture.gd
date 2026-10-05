class_name BossMoverFixture
extends RefCounted
## Gemeinsame Hilfen der Tests zu `BossMover`: eine kleine Arena mit runden Zahlen und eine Config,
## die nicht von den Balancing-Werten des Warlock abhängt. Arena 1000 x 800, Boss-Radius 50,
## Rand 40: Der Mittelpunkt des Boss liegt in x von 90 bis 910 und in y von 90 bis 710. Tempo 100,
## Anfahrzeit 0,5 s: In 100 ms ändert sich die Geschwindigkeit um höchstens 20.

const ARENA_SIZE: Vector2 = Vector2(1000.0, 800.0)
const BOSS_RADIUS: float = 50.0
const MIN_X: float = 90.0
const MAX_X: float = 910.0
const MIN_Y: float = 90.0
const MAX_Y: float = 710.0


static func build_config() -> BossMovementConfig:
	var config := BossMovementConfig.new()
	config.speed = 100.0
	config.accel_seconds = 0.5
	config.min_target_distance = 300.0
	config.max_target_attempts = 20
	config.target_reached_distance = 4.0
	config.edge_margin = 40.0
	return config


## Eine Figur weit außerhalb der Arena: Sie stört die Bewegung nicht.
static func far_player() -> CircleHitbox:
	return CircleHitbox.create(Vector2(-5000.0, -5000.0), 10.0)


static func seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


static func wandering(position: Vector2, velocity: Vector2, target: Vector2) -> BossMoverState:
	return BossMoverState.create(position, velocity, BossMoverState.Mode.WANDERING, target)


static func telegraphing(position: Vector2, velocity: Vector2) -> BossMoverState:
	return BossMoverState.create(position, velocity, BossMoverState.Mode.TELEGRAPHING, position)


## Ein Schritt mit der Config dieser Fixture; Figur, Faktor und Würfel sind einstellbar.
static func tick(
	state: BossMoverState,
	delta_ms: float,
	should_telegraph: bool = false,
	speed_multiplier: float = 1.0,
	player: CircleHitbox = null,
	rng: RandomNumberGenerator = null,
	config: BossMovementConfig = null
) -> BossMoverState:
	return BossMover.tick(
		state,
		delta_ms,
		ARENA_SIZE,
		BOSS_RADIUS,
		player if player != null else far_player(),
		config if config != null else build_config(),
		speed_multiplier,
		should_telegraph,
		rng if rng != null else seeded(1)
	)
