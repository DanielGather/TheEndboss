class_name FireballWeaponTestCase
extends GutTest
## Gemeinsame Hilfen der Tests von `FireballWeapon`: eine frische Waffe mit festem Seed für jeden
## Test, kurze Konstruktoren für Charakterwerte und Ziele und das Abspielen von Frames.

const FireballWeaponScene = preload("res://src/features/boss_arena/fireball_weapon.tscn")
const ARENA: Vector2 = Vector2(1800.0, 1013.0)
const FRAME_MS: float = 16.0

var weapon: FireballWeapon


func before_each() -> void:
	weapon = add_child_autofree(FireballWeaponScene.instantiate()) as FireballWeapon
	weapon.rng = seeded(1)


## Schaltet die Waffe auf das Sprite (die echte Config zeigt seit 14.11.2026 die Effekte). Vor dem
## Abschuss aufrufen.
func use_sprite_look() -> void:
	var sprite_config := weapon.sprite_config.duplicate() as FireballSpriteConfig
	sprite_config.use_effect_look = false
	weapon.sprite_config = sprite_config


func seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func stats(damage: float = 10.0, crit_chance: float = 0.0) -> FireballCombatStats:
	return FireballCombatStats.create(damage, crit_chance, 2.0, 0.0)


## Ein Ziel in der Mitte unten, weit weg von den Wegen der Tests.
func far_target() -> Array[CombatTarget]:
	return target_at(Vector2(900.0, 900.0), 10.0)


## Ein einzelnes Ziel (der Boss) mit diesem Kreis.
func target_at(center: Vector2, radius: float) -> Array[CombatTarget]:
	var hitbox := CircleHitbox.create(center, radius)
	return [CombatTarget.create(BossCharacter.BOSS_TARGET_ID, hitbox, CombatTarget.Kind.BOSS)]


func sprite_of(projectile: FireballProjectile) -> AnimatedSprite2D:
	return projectile.get_node("%Sprite") as AnimatedSprite2D


## Frames zu 16 ms, bis kein Feuerball mehr fliegt (höchstens `limit` Schritte).
func advance_until_resolved(targets: Array[CombatTarget], limit: int = 200) -> void:
	for step in limit:
		weapon.advance(FRAME_MS, ARENA, targets)
		if weapon.get_projectiles().is_empty():
			return
