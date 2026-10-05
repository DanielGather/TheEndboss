class_name WarlockBossFixture
extends RefCounted
## Gemeinsame Hilfen der Tests zum Koordinator `WarlockBossState`: ein Boss mit den Configs der
## Referenz (`WarlockFixture`) in einer Arena von 1800 x 1013 (`ArenaConfig`), eine weit entfernte
## Figur, die nichts stört, und ein Schritt mit kurzen Namen.
##
## Der Boss steht bei (900, 506), in der Mitte der Arena. Seine Hitbox hat den Radius 55 (11 mal 5).

const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)
const START: Vector2 = Vector2(900.0, 506.0)


## Ein Boss mit den Referenzwerten (die Configs sind echte Kopien und dürfen verändert werden, bevor
## `build` sie benutzt; Aufrufer ändern die Configs vor dem Aufruf).
static func build(
	gameplay: WarlockGameplayConfig = null,
	visual: WarlockVisualConfig = null,
	seed_value: int = 1,
	position: Vector2 = START
) -> WarlockBossState:
	return WarlockBossState.create(
		gameplay if gameplay != null else WarlockFixture.build_gameplay_config(),
		visual if visual != null else WarlockFixture.build_visual_config(),
		position,
		BossMoverFixture.seeded(seed_value)
	)


## Die Config der Referenz, aber der Boss steht praktisch still (Tempo 0,0001: Er bewegt sich in
## einer Sekunde um weniger als einen Tausendstel Pixel) und schießt in festem Takt von 1 s. So
## hängen Tests zu den Fähigkeiten nicht von seinem Weg ab.
static func still_gameplay_config() -> WarlockGameplayConfig:
	var config := WarlockFixture.build_gameplay_config()
	config.movement.speed = 0.0001
	config.bolt.min_interval_s = 1.0
	config.bolt.max_interval_s = 1.0
	return config


## Die Config der Referenz, aber der Boss steht praktisch still und schießt nicht in absehbarer Zeit
## (Takt 100 s): Nur Welle und Säulen kommen, wenn die Phase sie freischaltet.
static func quiet_gameplay_config() -> WarlockGameplayConfig:
	var config := WarlockFixture.build_gameplay_config()
	config.movement.speed = 0.0001
	config.bolt.min_interval_s = 100.0
	config.bolt.max_interval_s = 100.0
	return config


## Die Config der Referenz, aber ohne Geschoss in absehbarer Zeit (Takt 100 s): Der Boss wandert,
## ohne zu telegraphieren oder zu schießen.
static func wandering_gameplay_config() -> WarlockGameplayConfig:
	var config := WarlockFixture.build_gameplay_config()
	config.bolt.min_interval_s = 100.0
	config.bolt.max_interval_s = 100.0
	return config


## Die Config der Referenz, aber mit festem Takt von 1 s für das Geschoss: Der Boss wandert und
## bremst in jeder Sekunde einmal (Telegraph in den letzten 0,5 s).
static func shooting_gameplay_config() -> WarlockGameplayConfig:
	var config := WarlockFixture.build_gameplay_config()
	config.bolt.min_interval_s = 1.0
	config.bolt.max_interval_s = 1.0
	return config


static func player_at(point: Vector2, radius: float = 18.0) -> CircleHitbox:
	return CircleHitbox.create(point, radius)


## Ein Schritt mit dieser Figur (Standard: weit außerhalb der Arena, sie stört nicht) und diesem
## Generator (Standard: Seed 1, neu). Gibt den Schaden an der Figur zurück.
static func step(
	boss: WarlockBossState,
	delta_ms: float,
	player: CircleHitbox = null,
	rng: RandomNumberGenerator = null
) -> float:
	return boss.advance(
		delta_ms,
		player if player != null else BossMoverFixture.far_player(),
		ARENA_SIZE,
		rng if rng != null else BossMoverFixture.seeded(1)
	)
