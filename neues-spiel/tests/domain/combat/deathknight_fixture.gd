class_name DeathknightFixture
extends RefCounted
## Gemeinsame Hilfen der Tests zum Deathknight (PRD Boss2_Deathknight): eine Config, mit der er so
## still steht wie vor seinen Fähigkeiten (für die Tests von Leben, Schild und Flächenzauber), eine
## Figur weit weg und die Größe der Arena.

const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)


## Die Standardwerte der Config (`DeathknightConfig.new()`), aber der Boss steht still.
static func still_config() -> DeathknightConfig:
	var config := DeathknightConfig.new()
	make_still(config)
	return config


## Der Boss steht still (Tempo 0,0001) und greift nicht an (Sturmangriff, Todesgriff und Frostnova
## aus). Ersetzt die Teile, statt sie zu ändern: Eine Kopie der echten Config teilt sie sonst mit
## der geladenen Resource.
static func make_still(config: DeathknightConfig) -> void:
	config.movement = BossMovementConfig.new()
	config.movement.speed = 0.0001
	config.charge = DeathknightChargeConfig.new()
	config.charge.enabled = false
	config.death_grip = DeathGripConfig.new()
	config.death_grip.enabled = false
	config.frost_nova = FrostNovaConfig.new()
	config.frost_nova.enabled = false


## Die Zahlen der ersten Version (100 Leben, Schild 50, Zauber 30 s), mit denen die Tests der Szene
## rechnen; seit der Kalibrierung (PRD Boss2, Etappe 6) sind sie im echten Kampf höher. Die echten
## Werte prüfen `test_deathknight_config` und `test_deathknight_fight_config`. Ersetzt Schild und
## Zauber durch Kopien, damit die geladene Resource unverändert bleibt.
static func keep_first_values(config: DeathknightConfig) -> void:
	config.max_hp = 100.0
	config.shield = config.shield.duplicate() as BossShieldConfig
	config.shield.max_shield = 50.0
	config.shield.start_shield = 50.0
	config.area_cast = config.area_cast.duplicate() as AreaCastConfig
	config.area_cast.cast_duration_ms = 30000.0


## Eine Figur in der Ecke links oben, weit weg vom Boss in der Mitte.
static func far_player() -> CircleHitbox:
	return CircleHitbox.create(Vector2(120.0, 120.0), 18.0)


## Ein fester Zufall (Seed 1), damit Tests mit der Frostnova wiederholbar sind.
static func rng() -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = 1
	return random


## Ein Schritt des Bosses mit der Figur weit weg.
static func advance(boss: DeathknightState, delta_ms: float) -> float:
	return boss.advance(delta_ms, far_player(), ARENA_SIZE, rng())
