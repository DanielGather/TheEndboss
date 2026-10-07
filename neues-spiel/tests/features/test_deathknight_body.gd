extends GutTest

# Neu, ohne Vorbild in TheIdle: Der Körper des Deathknight ist ein Kreis mit Rand (Platzhalter bis
# zu einem Sprite). Größe und Farben stehen in der `DeathknightConfig` (Regel 8); mit dem
# Debug-Schalter kommt der Hitbox-Ring dazu. Gezeichnet wird in `_draw`; geprüft wird, was der
# Körper hält (Config, Zustand des Rings), nicht das Bild.

const DeathknightBodyScene = preload("res://src/features/boss_arena/deathknight_body.tscn")


func _build_body() -> DeathknightBody:
	return add_child_autofree(DeathknightBodyScene.instantiate()) as DeathknightBody


func test_the_hitbox_ring_is_hidden_at_first() -> void:
	var body := _build_body()

	assert_false(body.is_hitbox_visible())


func test_the_hitbox_ring_can_be_switched_on_and_off() -> void:
	var body := _build_body()

	body.set_hitbox_visible(true)
	assert_true(body.is_hitbox_visible())

	body.set_hitbox_visible(false)
	assert_false(body.is_hitbox_visible())


func test_a_body_without_a_config_draws_nothing_and_does_not_fail() -> void:
	var body := _build_body()

	body.queue_redraw()
	await wait_process_frames(1)

	assert_true(is_instance_valid(body))


func test_a_body_with_a_config_and_the_ring_redraws_without_failing() -> void:
	var body := _build_body()
	var config := DeathknightConfig.new()
	config.health_bar = HealthBarConfig.new()
	config.outline_width = 0.0

	body.setup(config)
	body.set_hitbox_visible(true)
	await wait_process_frames(1)

	assert_true(is_instance_valid(body))
	assert_true(body.is_hitbox_visible())
