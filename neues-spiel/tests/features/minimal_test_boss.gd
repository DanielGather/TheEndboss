class_name MinimalTestBoss
extends BossCharacter
## Ein Test-Boss, der nur die Pflichtfunktionen von `BossCharacter` hat: So lässt sich das
## Standardverhalten der übrigen Funktionen prüfen. Er steht still, macht keinen Schaden und merkt
## sich Schaden und Heilung.

var hitbox: CircleHitbox = CircleHitbox.create(Vector2.ZERO, 55.0)
var damage_taken: float = 0.0
var miss_heals: int = 0
## Ist er ausgeblendet (kein Ziel, kein Kontakt)?
var is_hidden: bool = false
var has_been_defeated: bool = false


func begin(start_position: Vector2) -> void:
	hitbox = CircleHitbox.create(start_position, hitbox.radius)


func advance(_delta_ms: float, _player: CircleHitbox, _arena_size: Vector2) -> float:
	return 0.0


func take_damage(amount: float) -> void:
	damage_taken += amount


func heal_on_player_miss(miss_count: int) -> void:
	miss_heals += miss_count


func get_hitbox() -> CircleHitbox:
	return hitbox


func is_defeated() -> bool:
	return has_been_defeated


func is_targetable() -> bool:
	return not is_hidden


func get_hp_fraction() -> float:
	return 1.0


func get_max_hp() -> float:
	return 100.0


func set_debug_visible(_should_show: bool) -> void:
	pass
