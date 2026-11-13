extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 8.2, 9.6 und 9.8):
# Knochengefängnis und Schildträger in der Szene. Ohne Ernte beginnt Phase 2 mit dem Treffer auf 70
# %; die Ansage kommt 8 s später, der Käfig schließt sich 1 s danach und hält die Figur. Der
# Zünder-Ring schrumpft in 4,5 s vom Sprengradius 90 auf 0; der Einschlag lässt die Kamera wackeln
# (5 px). Der Schildträger erscheint 5 s nach Beginn von Phase 2 (Bodenkreis 1 s), schaut zur Figur,
# spielt beim Abfangen `block` und beim Tod `death`.

const BossScene = preload("res://src/features/boss_arena/soul_shepherd_boss.tscn")
const STEP_MS: float = 100.0
const PLAYER: Vector2 = Vector2(400.0, 800.0)


func _build_boss(gameplay: SoulShepherdGameplayConfig) -> SoulShepherdBoss:
	var boss := BossScene.instantiate() as SoulShepherdBoss
	boss.gameplay_config = gameplay
	add_child_autofree(boss)
	boss.rng = SoulShepherdFixture.seeded()
	boss.begin(SoulShepherdFixture.START)
	boss.take_damage(90.0)
	return boss


func _steps(boss: SoulShepherdBoss, count: int, point: Vector2 = PLAYER) -> float:
	var damage := 0.0
	for step in count:
		damage += boss.advance(
			STEP_MS, SoulShepherdFixture.player_at(point), SoulShepherdFixture.ARENA_SIZE
		)
	return damage


func _cage_view(boss: SoulShepherdBoss) -> CageView:
	return boss.get_node("%Cage") as CageView


func _bearer_layer(boss: SoulShepherdBoss) -> ShieldBearerLayer:
	return boss.get_node("%ShieldBearers") as ShieldBearerLayer


func _first_target(boss: SoulShepherdBoss, kind: CombatTarget.Kind) -> CombatTarget:
	for target in boss.get_targets():
		if target.kind == kind:
			return target
	return null


# --- Knochengefängnis ---


func test_the_announcement_then_the_cage_which_holds_the_player() -> void:
	var boss := _build_boss(SoulShepherdFixture.cage_gameplay_config())

	_steps(boss, 80)
	assert_true(_cage_view(boss).is_announcing())
	assert_false(_cage_view(boss).is_cage_visible())
	assert_null(boss.get_player_constraint())
	assert_eq(boss.get_body().get_animation_name(), &"cast")
	_steps(boss, 10)

	assert_false(_cage_view(boss).is_announcing())
	assert_true(_cage_view(boss).is_cage_visible())
	assert_eq(boss.get_player_constraint().center, PLAYER)
	assert_not_null(_first_target(boss, CombatTarget.Kind.CAGE))


func test_the_fuse_ring_shrinks_to_zero_exactly_at_the_blast() -> void:
	var boss := _build_boss(SoulShepherdFixture.cage_gameplay_config())
	_steps(boss, 90)
	assert_eq(_cage_view(boss).get_fuse_ring_radius(), 90.0)
	watch_signals(boss)

	_steps(boss, 44, PLAYER + Vector2(300.0, 0.0))
	assert_almost_eq(_cage_view(boss).get_fuse_ring_radius(), 2.0, 0.0001)
	var damage := _steps(boss, 1, PLAYER + Vector2(300.0, 0.0))

	assert_eq(damage, 0.0, "draußen trifft der Einschlag nicht")
	assert_eq(_cage_view(boss).get_fuse_ring_radius(), 0.0)
	assert_signal_emitted_with_parameters(boss, "shake_requested", [5.0, 220.0])


func test_a_hit_on_the_wall_is_not_deflected_and_shooting_it_free_hides_the_cage() -> void:
	var boss := _build_boss(SoulShepherdFixture.cage_gameplay_config())
	_steps(boss, 90)
	var cage := _first_target(boss, CombatTarget.Kind.CAGE)

	assert_eq(boss.deflect_hit(cage.target_id, PLAYER + Vector2(70.0, 0.0)), "")
	boss.take_damage_on(cage.target_id, 6.0)
	_steps(boss, 1)

	assert_null(boss.get_player_constraint())
	assert_false(_cage_view(boss).is_cage_visible())
	assert_gt(_cage_view(boss).get_fuse_ring_radius(), 0.0, "der Zünder läuft weiter")


# --- Schildträger ---


func test_the_bearer_appears_faces_the_player_and_makes_contact() -> void:
	var boss := _build_boss(SoulShepherdFixture.bearer_gameplay_config())

	_steps(boss, 50)
	assert_eq(boss.get_body().get_animation_name(), &"cast")
	_steps(boss, 11)

	var bearer := _first_target(boss, CombatTarget.Kind.ADD)
	var view := _bearer_layer(boss).get_view(bearer.target_id)
	assert_true(view.visible)
	assert_eq(view.get_animation_name(), &"walk")
	assert_eq(view.is_facing_right(), PLAYER.x >= bearer.hitbox.center.x)
	assert_eq(boss.get_contact_hitboxes().size(), 2)


func test_a_caught_fireball_plays_block_and_the_death_plays_death() -> void:
	var boss := _build_boss(SoulShepherdFixture.bearer_gameplay_config())
	_steps(boss, 61)
	var bearer := _first_target(boss, CombatTarget.Kind.ADD)
	var view := _bearer_layer(boss).get_view(bearer.target_id)

	boss.take_damage_on(bearer.target_id, 4.0)
	_steps(boss, 1)
	assert_eq(view.get_animation_name(), &"block")
	boss.take_damage_on(bearer.target_id, 6.0)
	_steps(boss, 1)

	assert_eq(view.get_animation_name(), &"death")
	assert_null(_bearer_layer(boss).get_view(bearer.target_id))
	assert_eq(boss.get_contact_hitboxes().size(), 1)
