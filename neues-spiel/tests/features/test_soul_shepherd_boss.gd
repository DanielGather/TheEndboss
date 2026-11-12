extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 6 bis 9): der Seelenhirte als
# Szene hinter `BossCharacter`. Er heilt bei Fehlschüssen nicht, bremst die Heilung der Figur
# (0,5), skaliert den Schaden seiner Mechaniken mit dem Profil der Figur, zeigt Körper (Clips aus
# 8.1), Lebensleiste, Knochenspeere und Grabfelder und meldet seinen Tod einmal. Die Domain:
# tests/domain/combat/test_soul_shepherd_*.gd.

const BossScene = preload("res://src/features/boss_arena/soul_shepherd_boss.tscn")
const START: Vector2 = SoulShepherdFixture.START
const STEP_MS: float = 100.0
const RIGHT_PLAYER: Vector2 = Vector2(1500.0, 546.0)


func _build_boss(
	gameplay: SoulShepherdGameplayConfig = null, profile: PlayerCombatProfile = null
) -> SoulShepherdBoss:
	var boss := BossScene.instantiate() as SoulShepherdBoss
	boss.gameplay_config = (
		gameplay if gameplay != null else SoulShepherdFixture.still_gameplay_config()
	)
	add_child_autofree(boss)
	boss.rng = SoulShepherdFixture.seeded()
	if profile != null:
		boss.set_player_profile(profile)
	boss.begin(START)
	return boss


func _steps(boss: SoulShepherdBoss, count: int, point: Vector2 = RIGHT_PLAYER) -> void:
	for step in count:
		boss.advance(STEP_MS, SoulShepherdFixture.player_at(point), SoulShepherdFixture.ARENA_SIZE)


func _visible_children(parent: Node) -> int:
	var count := 0
	for child in parent.get_children():
		if (child as CanvasItem).visible:
			count += 1
	return count


func test_the_scene_is_a_boss_character_with_full_life() -> void:
	var boss := _build_boss()

	assert_true(boss is BossCharacter)
	assert_eq(boss.get_max_hp(), 300.0)
	assert_eq(boss.get_hp_fraction(), 1.0)
	assert_eq(boss.get_hitbox().center, START)
	assert_eq(boss.get_hitbox().radius, 55.0)


func test_a_miss_never_heals_the_soul_shepherd() -> void:
	var boss := _build_boss()
	boss.take_damage(50.0)

	boss.heal_on_player_miss(3)

	assert_false(boss.heals_on_player_miss())
	assert_eq(boss.get_state().get_hp(), 250.0)


func test_the_healing_of_the_player_is_halved() -> void:
	assert_eq(_build_boss().get_player_healing_multiplier(), 0.5)


func test_the_profile_given_before_begin_scales_the_damage() -> void:
	var boss := _build_boss(null, SoulShepherdFixture.strong_profile())

	assert_almost_eq(boss.get_state().get_grave_field().get_damage(), 15.0 * 1.966, 0.0001)


func test_without_a_profile_the_base_values_hold() -> void:
	var boss := _build_boss()

	assert_eq(boss.get_state().get_grave_field().get_damage(), 15.0)


func test_damage_lowers_the_bar() -> void:
	var boss := _build_boss()

	boss.take_damage(75.0)

	assert_almost_eq((boss.get_node("%HealthBar") as EntityHealthBar).get_fraction(), 0.75, 0.0001)


func test_the_lethal_hit_defeats_the_boss_once() -> void:
	var boss := _build_boss()
	watch_signals(boss)

	boss.take_damage(300.0)
	boss.take_damage(10.0)

	assert_true(boss.is_defeated())
	assert_signal_emit_count(boss, "defeated", 1)
	assert_eq(boss.get_body().get_animation_name(), &"death")


func test_a_defeated_boss_does_nothing() -> void:
	var boss := _build_boss()
	boss.take_damage(300.0)

	var damage := boss.advance(
		STEP_MS, SoulShepherdFixture.player_at(RIGHT_PLAYER), SoulShepherdFixture.ARENA_SIZE
	)

	assert_eq(damage, 0.0)
	assert_eq(boss.get_targets().size(), 0)


func test_a_new_boss_stands_idle() -> void:
	assert_eq(_build_boss().get_body().get_animation_name(), &"idle")


func test_the_body_throws_when_the_spear_is_cast() -> void:
	var boss := _build_boss()

	_steps(boss, 24)

	assert_eq(boss.get_body().get_animation_name(), &"throw")


func test_the_body_faces_the_player_while_throwing() -> void:
	var boss := _build_boss()

	_steps(boss, 24, Vector2(100.0, 546.0))

	assert_false(boss.get_body().is_facing_right())


func test_flying_spears_are_shown() -> void:
	var boss := _build_boss()

	_steps(boss, 27)

	assert_eq(_visible_children(boss.get_node("%Spears")), 3)


func test_a_grave_field_is_shown_under_the_player() -> void:
	var gameplay := SoulShepherdFixture.quiet_gameplay_config()
	var boss := _build_boss(gameplay)

	_steps(boss, 70)

	var fields := boss.get_node("%GraveFields")
	assert_eq(_visible_children(fields), 1)
	var shown: GraveFieldView = null
	for child in fields.get_children():
		if (child as GraveFieldView).visible:
			shown = child as GraveFieldView
	assert_eq(shown.position, RIGHT_PLAYER)


func test_the_grave_field_view_goes_when_the_zone_ends() -> void:
	var gameplay := SoulShepherdFixture.quiet_gameplay_config()
	var boss := _build_boss(gameplay)
	_steps(boss, 70)

	_steps(boss, 52, Vector2(100.0, 900.0))

	assert_eq(_visible_children(boss.get_node("%GraveFields")), 0)


func test_the_debug_overlay_can_be_shown() -> void:
	var boss := _build_boss()

	boss.set_debug_visible(true)
	assert_true((boss.get_node("%DebugOverlay") as CanvasItem).visible)
	boss.set_debug_visible(false)
	assert_false((boss.get_node("%DebugOverlay") as CanvasItem).visible)
