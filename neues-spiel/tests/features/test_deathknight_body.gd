extends GutTest

# Neu, ohne Vorbild in TheIdle (Sprite von Daniel 19.11.2026): Der Körper des Deathknight ist der
# Ritter Black Knight_C, ein `AnimatedSprite2D` mit den Clips der `DeathknightLook`. Er zeigt den
# Zustand, den `DeathknightAnimation` wählt, zuckt bei Treffern, solange er steht oder läuft, und
# stirbt einmal. Mit dem Debug-Schalter kommt der Hitbox-Ring dazu. Geprüft wird, was der Körper
# hält (Clip, Blickrichtung, Ring), nicht das Bild.

const DeathknightBodyScene = preload("res://src/features/boss_arena/deathknight_body.tscn")
const CONFIG_PATH: String = "res://src/config/deathknight_config.tres"


func _build_body() -> DeathknightBody:
	var body := add_child_autofree(DeathknightBodyScene.instantiate()) as DeathknightBody
	body.setup(load(CONFIG_PATH) as DeathknightConfig)
	return body


func test_the_knight_stands_after_the_setup() -> void:
	var body := _build_body()

	assert_eq(body.get_animation_name(), DeathknightLook.CLIP_IDLE)
	assert_true(body.is_facing_right())


func test_the_body_shows_the_chosen_state_and_turns() -> void:
	var body := _build_body()

	body.show_state(DeathknightAnimation.State.CHARGE_WINDUP, false)

	assert_eq(body.get_animation_name(), DeathknightLook.CLIP_CHARGE_WINDUP)
	assert_false(body.is_facing_right())


func test_a_hit_plays_hurt_only_while_standing_or_walking() -> void:
	var body := _build_body()
	body.play_hurt()
	assert_eq(body.get_animation_name(), DeathknightLook.CLIP_HURT)
	body.show_state(DeathknightAnimation.State.WALK, true)
	assert_eq(body.get_animation_name(), DeathknightLook.CLIP_HURT, "der Treffer läuft zu Ende")

	body.show_state(DeathknightAnimation.State.NOVA, true)
	body.play_hurt()

	assert_eq(body.get_animation_name(), DeathknightLook.CLIP_NOVA, "die Fähigkeit läuft weiter")


func test_the_dead_knight_stays_dead() -> void:
	var body := _build_body()

	body.play_death()
	body.show_state(DeathknightAnimation.State.WALK, true)
	body.play_hurt()

	assert_eq(body.get_animation_name(), DeathknightLook.CLIP_DEATH)


func test_the_hitbox_ring_can_be_switched_on_and_off() -> void:
	var body := _build_body()
	assert_false(body.is_hitbox_visible())

	body.set_hitbox_visible(true)
	await wait_process_frames(1)
	assert_true(body.is_hitbox_visible())

	body.set_hitbox_visible(false)
	assert_false(body.is_hitbox_visible())
