class_name SoulShepherdFixture
extends RefCounted
## Gemeinsame Hilfen der Tests zum Seelenhirten (PRD Boss3_Seelenhirte): Kopien der echten Configs
## (nie die geladene Resource, Godot cached sie), ein Boss, der praktisch stillsteht, eine Figur und
## Profile mit und ohne Ausrüstung.
##
## Der Boss steht bei (900, 506), Hitbox-Radius 55. Mündung des Knochenspeers (+30, +8) mal
## Skalierung 5 = (150, 40) vom Anker, beim Blick nach rechts.

const ARENA_SIZE: Vector2 = Vector2(1800.0, 1013.0)
const START: Vector2 = Vector2(900.0, 506.0)
const GAMEPLAY_PATH: String = "res://src/config/soul_shepherd/soul_shepherd_gameplay_config.tres"
const VISUAL_PATH: String = "res://src/config/soul_shepherd/soul_shepherd_visual_config.tres"


## Eine Kopie der echten Spielwerte; jede Sub-Resource ist eine eigene Kopie. Die Anpassung an die
## Figur steht im echten Kampf seit 14.11.2026 auf 0 (PRD Balancing-Leiter, Entscheidung mit
## Daniel); die Tests der Rechnung nehmen weiter den Anteil 0,7 des PRD Seelenhirte, damit sie
## etwas zu prüfen haben.
static func gameplay_config() -> SoulShepherdGameplayConfig:
	var original := load(GAMEPLAY_PATH) as SoulShepherdGameplayConfig
	var copy := original.duplicate() as SoulShepherdGameplayConfig
	copy.movement = original.movement.duplicate() as BossMovementConfig
	copy.scaling = original.scaling.duplicate() as SoulShepherdScalingConfig
	copy.scaling.target_hp_scaling_share = 0.7
	copy.scaling.damage_scaling_share = 0.7
	copy.grave_field = original.grave_field.duplicate() as GraveFieldConfig
	copy.sacrifice_soul = original.sacrifice_soul.duplicate() as SacrificeSoulConfig
	copy.soul_hunger = original.soul_hunger.duplicate() as SoulHungerConfig
	copy.soul_harvest = original.soul_harvest.duplicate() as SoulHarvestConfig
	copy.soul_harvest.anchor_bolt = (
		original.soul_harvest.anchor_bolt.duplicate() as WarlockArcaneOrbConfig
	)
	copy.bone_cage = original.bone_cage.duplicate() as BoneCageConfig
	copy.shield_bearer = original.shield_bearer.duplicate() as ShieldBearerConfig
	copy.soul_flood = original.soul_flood.duplicate() as WarlockSweepWallConfig
	copy.berserk = original.berserk.duplicate() as BerserkConfig
	var spears: Array[WarlockArcaneOrbConfig] = []
	for spear in original.bone_spear:
		spears.append(spear.duplicate() as WarlockArcaneOrbConfig)
	copy.bone_spear = spears
	return copy


## Die echten Spielwerte, aber der Boss steht praktisch still (Tempo 0,0001) und hat keine
## Seelenernte: Die Phasen wechseln dann direkt bei 70 % und 40 %. Knochengefängnis,
## Schildträger, Seelenflut und Berserker sind aus.
static func still_gameplay_config() -> SoulShepherdGameplayConfig:
	var config := gameplay_config()
	config.movement.speed = 0.0001
	config.soul_harvest.enabled = false
	config.bone_cage.enabled = false
	config.shield_bearer.enabled = false
	config.soul_flood.enabled = false
	config.berserk.enabled = false
	return config


## Steht still, nur die Seelenflut (ohne Ernte, die Phasen wechseln direkt).
static func flood_gameplay_config() -> SoulShepherdGameplayConfig:
	var config := quiet_gameplay_config()
	config.grave_field.enabled = false
	config.soul_flood.enabled = true
	return config


## Steht still, nur der Berserker, der nach `after_s` Sekunden Kampfzeit beginnt.
static func berserk_gameplay_config(after_s: float) -> SoulShepherdGameplayConfig:
	var config := quiet_gameplay_config()
	config.grave_field.enabled = false
	config.berserk.enabled = true
	config.berserk.berserk_after_s = after_s
	return config


## Steht still, nur das Knochengefängnis (ohne Ernte, die Phasen wechseln direkt).
static func cage_gameplay_config() -> SoulShepherdGameplayConfig:
	var config := quiet_gameplay_config()
	config.grave_field.enabled = false
	config.bone_cage.enabled = true
	return config


## Steht still, nur der Schildträger (ohne Ernte, die Phasen wechseln direkt).
static func bearer_gameplay_config() -> SoulShepherdGameplayConfig:
	var config := quiet_gameplay_config()
	config.grave_field.enabled = false
	config.shield_bearer.enabled = true
	return config


## Steht still, nur die Seelenernte: keine Speere, keine Seelen, kein Grabfeld.
static func harvest_gameplay_config() -> SoulShepherdGameplayConfig:
	var config := quiet_gameplay_config()
	config.grave_field.enabled = false
	config.soul_harvest.enabled = true
	return config


## Steht still und wirft keine Speere, keine Opferseele: Nur das Grabfeld greift an.
static func quiet_gameplay_config() -> SoulShepherdGameplayConfig:
	var config := still_gameplay_config()
	for spear in config.bone_spear:
		spear.enabled = false
	config.sacrifice_soul.enabled = false
	return config


## Steht still, nur die Opferseele: Sie kommt nach 0,1 s, das Portal dauert 0,1 s, und sie fliegt
## mit 7400 Einheiten pro Sekunde (in einem Schritt von 100 ms 740 weit).
static func fast_soul_gameplay_config() -> SoulShepherdGameplayConfig:
	var config := quiet_gameplay_config()
	config.grave_field.enabled = false
	config.sacrifice_soul.enabled = true
	config.sacrifice_soul.first_spawn_s = 0.1
	config.sacrifice_soul.portal_s = 0.1
	config.sacrifice_soul.speed = 7400.0
	return config


static func visual_config() -> SoulShepherdVisualConfig:
	return (load(VISUAL_PATH) as SoulShepherdVisualConfig).duplicate() as SoulShepherdVisualConfig


## Ohne Ausrüstung: beide Verhältnisse 1.
static func naked_profile() -> PlayerCombatProfile:
	return PlayerCombatProfile.create(2.1, 100.0, 2.1, 100.0)


## Mit Ausrüstung: Schaden × 2, Leben × 2,38.
static func strong_profile() -> PlayerCombatProfile:
	return PlayerCombatProfile.create(4.2, 238.0, 2.1, 100.0)


static func build(
	gameplay: SoulShepherdGameplayConfig = null, profile: PlayerCombatProfile = null
) -> SoulShepherdState:
	return SoulShepherdState.create(
		gameplay if gameplay != null else still_gameplay_config(),
		visual_config(),
		START,
		profile if profile != null else naked_profile()
	)


static func player_at(point: Vector2, radius: float = 18.0) -> CircleHitbox:
	return CircleHitbox.create(point, radius)


static func seeded(seed_value: int = 1) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng
