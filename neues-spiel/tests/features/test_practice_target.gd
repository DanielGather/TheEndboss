extends GutTest

# Neu, ohne TS-Vorlage: das Übungsziel in der Arena (Debug-Hilfe der Phase 7b): ein Kreis mit
# Leben. Die Szene führt aus (Position, Zeichnen, Treffer an den Zustand melden); Treffer
# entscheidet die Domain (`FireballFlight`), den Zustand führt `PracticeTargetState`. Die echten
# Werte: Mitte (900, 300), Radius 60, Leben 100.

const PracticeTargetScene = preload("res://src/features/boss_arena/practice_target.tscn")

var _target: PracticeTarget


func before_each() -> void:
	_target = add_child_autofree(PracticeTargetScene.instantiate()) as PracticeTarget


func test_the_target_sits_where_the_config_says() -> void:
	assert_eq(_target.position, Vector2(900.0, 300.0))


func test_the_hitbox_is_a_circle_with_the_config_radius_at_the_position() -> void:
	var hitbox := _target.get_hitbox()

	assert_eq(hitbox.center, Vector2(900.0, 300.0))
	assert_eq(hitbox.radius, 60.0)


func test_the_hitbox_follows_a_moved_target() -> void:
	_target.position = Vector2(400.0, 500.0)

	assert_eq(_target.get_hitbox().center, Vector2(400.0, 500.0))


func test_a_new_target_has_full_life_from_the_config() -> void:
	assert_eq(_target.state.max_hp, 100.0)
	assert_eq(_target.state.hp, 100.0)


func test_a_hit_goes_into_the_state() -> void:
	_target.take_hit(DamageRoll.create(12.0, true))

	assert_eq(_target.state.hp, 88.0)
	assert_eq(_target.state.hit_count, 1)
	assert_eq(_target.state.crit_count, 1)
	assert_eq(_target.state.last_damage, 12.0)


func test_a_miss_goes_into_the_state() -> void:
	_target.register_miss()

	assert_eq(_target.state.miss_count, 1)


func test_the_values_come_from_a_custom_config() -> void:
	var custom := PracticeTargetConfig.new()
	custom.position = Vector2(100.0, 200.0)
	custom.radius = 25.0
	custom.max_hp = 40.0
	var target := PracticeTargetScene.instantiate() as PracticeTarget
	target.config = custom
	add_child_autofree(target)

	assert_eq(target.position, Vector2(100.0, 200.0))
	assert_eq(target.get_hitbox().radius, 25.0)
	assert_eq(target.state.max_hp, 40.0)
