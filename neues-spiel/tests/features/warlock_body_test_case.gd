class_name WarlockBodyTestCase
extends GutTest
## Gemeinsame Hilfen der Tests zum Körper des Warlock: ein frischer Körper (mit der echten
## Optik-Config) und der `AnimatedSprite2D` darin.

const WarlockBodyScene = preload("res://src/features/boss_arena/warlock_body.tscn")
const WALK := WarlockAnimation.State.WALK
const CAST := WarlockAnimation.State.CAST
const HURT := WarlockAnimation.State.HURT


func _body() -> WarlockBody:
	return add_child_autofree(WarlockBodyScene.instantiate()) as WarlockBody


func _sprite_of(body: WarlockBody) -> AnimatedSprite2D:
	return body.get_node("%Sprite") as AnimatedSprite2D
