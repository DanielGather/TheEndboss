extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 3.3, 9.3 und 9.9): die
# Opferseele in der Szene. Erst ein Portal, dann die Seele mit eigener Leiste und Ruf-Linie; sie ist
# ein Ziel neben dem Boss, Schaden auf ihre Nummer trifft sie. Stirbt sie, spielt ihr Tod. Kommt
# sie an, heilt der Boss sichtbar (grüne Zahl), die Kamera wackelt 3 px, der Zähler des
# Seelenhungers zeigt den Stapel und der Körper wird kräftiger getönt. Seelenbrand zeigt der Boss
# an der Figur (Symbol mit Restzeit).

const BossScene = preload("res://src/features/boss_arena/soul_shepherd_boss.tscn")
const STEP_MS: float = 100.0
const PLAYER_POINT: Vector2 = Vector2(100.0, 950.0)


func _build_boss() -> SoulShepherdBoss:
	var boss := BossScene.instantiate() as SoulShepherdBoss
	boss.gameplay_config = SoulShepherdFixture.fast_soul_gameplay_config()
	add_child_autofree(boss)
	boss.rng = SoulShepherdFixture.seeded()
	boss.begin(SoulShepherdFixture.START)
	return boss


func _steps(boss: SoulShepherdBoss, count: int) -> void:
	for step in count:
		boss.advance(
			STEP_MS, SoulShepherdFixture.player_at(PLAYER_POINT), SoulShepherdFixture.ARENA_SIZE
		)


func _visible_children(parent: Node) -> int:
	var count := 0
	for child in parent.get_children():
		if (child as CanvasItem).visible:
			count += 1
	return count


func _soul_id(boss: SoulShepherdBoss) -> int:
	return boss.get_targets()[1].target_id


func _feed_one_soul(boss: SoulShepherdBoss) -> void:
	for step in 20:
		_steps(boss, 1)
		if boss.get_state().get_hunger_stacks() > 0:
			return


func test_the_portal_comes_first_then_the_soul() -> void:
	var boss := _build_boss()

	_steps(boss, 1)
	assert_eq(_visible_children(boss.get_node("%SoulPortals")), 1)
	assert_eq(_visible_children(boss.get_node("%Souls")), 0)
	_steps(boss, 1)

	assert_eq(_visible_children(boss.get_node("%Souls")), 1)


func test_a_flying_soul_is_a_target_next_to_the_boss() -> void:
	var boss := _build_boss()
	_steps(boss, 2)

	var targets := boss.get_targets()

	assert_eq(targets.size(), 2)
	assert_eq(targets[0].target_id, BossCharacter.BOSS_TARGET_ID)
	assert_eq(targets[1].kind, CombatTarget.Kind.ADD)


func test_damage_on_the_soul_hurts_the_soul_and_not_the_boss() -> void:
	var boss := _build_boss()
	_steps(boss, 2)

	boss.take_damage_on(_soul_id(boss), 3.0)

	assert_eq(boss.get_state().get_hp(), 300.0)
	assert_eq(boss.get_state().get_souls().get_souls()[0].hp, 5.0)


func test_a_killed_soul_disappears_and_plays_its_death() -> void:
	var boss := _build_boss()
	_steps(boss, 2)

	boss.take_damage_on(_soul_id(boss), 8.0)
	_steps(boss, 1)

	assert_eq(_visible_children(boss.get_node("%Souls")), 0)
	assert_gt(boss.get_node("%SoulEffects").get_child_count(), 0)


func test_an_arrival_heals_visibly_and_shakes_the_camera() -> void:
	var boss := _build_boss()
	boss.take_damage(100.0)
	watch_signals(boss)

	_feed_one_soul(boss)

	assert_signal_emitted_with_parameters(boss, "shake_requested", [3.0, 200.0])
	assert_gt(boss.get_node("%Numbers").get_child_count(), 0)


func test_the_hunger_counter_shows_the_stacks() -> void:
	var boss := _build_boss()
	var badge := boss.get_node("%HungerBadge") as SoulHungerBadge
	assert_false(badge.visible)

	_feed_one_soul(boss)

	assert_true(badge.visible)
	assert_eq(badge.get_text(), "1")


func test_hunger_tints_the_body_stronger() -> void:
	var boss := _build_boss()

	_feed_one_soul(boss)

	assert_ne(boss.get_body().modulate, Color.WHITE)


func test_soulburn_is_shown_at_the_player_with_its_time() -> void:
	var boss := _build_boss()
	var badge := boss.get_node("%SoulburnBadge") as SoulburnBadge
	assert_false(badge.visible)

	boss.get_state().get_soulburn().register_hit()
	_steps(boss, 1)

	assert_true(badge.visible)
	assert_eq(badge.position, PLAYER_POINT)
	assert_eq(badge.get_text(), "8", "nur die Zahl der Sekunden")


func test_the_soulburn_number_counts_down() -> void:
	var boss := _build_boss()
	var badge := boss.get_node("%SoulburnBadge") as SoulburnBadge
	boss.get_state().get_soulburn().register_hit()

	_steps(boss, 11)

	assert_eq(badge.get_text(), "7", "8 s − 1,1 s = 6,9 s, aufgerundet 7")


func test_the_badge_numbers_sit_exactly_in_the_middle_of_their_circle() -> void:
	# Breite und Höhe des Textkastens (Oberlänge bis Unterlänge) liegen genau auf der Kreismitte.
	var status := SoulShepherdFixture.visual_config().status_look
	var center := Vector2(80.0, -100.0)

	for text: String in ["1", "5", "8", "10"]:
		var rect := StatusBadge.text_rect(
			status.badge_font, status.badge_font_size_px, text, center
		)
		assert_almost_eq(rect.get_center().x, center.x, 0.001, text)
		assert_almost_eq(rect.get_center().y, center.y, 0.001, text)
		assert_gt(rect.size.x, 0.0, text)
