extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitte 3.4, 8.1, 9.4 und 9.5): die
# Seelenernte in der Szene. Beim Verschwinden ist der Boss kein Ziel und macht keinen Kontakt;
# danach wehrt er Treffer mit „Immun“ ab. Anker mit Band zum Boss, Zauberleiste und Arena-Färbung
# zeigen den Zauber; ein zerstörter Anker lässt die Kamera wackeln (2 px). Der Körper spielt
# teleport_out, teleport_in und channel; erschöpft steht „Erschöpft“ über ihm.

const BossScene = preload("res://src/features/boss_arena/soul_shepherd_boss.tscn")
const STEP_MS: float = 100.0
const FAR_PLAYER: Vector2 = Vector2(100.0, 950.0)


func _build_boss() -> SoulShepherdBoss:
	var boss := BossScene.instantiate() as SoulShepherdBoss
	boss.gameplay_config = SoulShepherdFixture.harvest_gameplay_config()
	add_child_autofree(boss)
	boss.rng = SoulShepherdFixture.seeded()
	boss.begin(SoulShepherdFixture.START)
	return boss


func _steps(boss: SoulShepherdBoss, count: int) -> void:
	for step in count:
		boss.advance(
			STEP_MS, SoulShepherdFixture.player_at(FAR_PLAYER), SoulShepherdFixture.ARENA_SIZE
		)


func _channel(boss: SoulShepherdBoss) -> void:
	boss.take_damage(90.0)
	_steps(boss, 14)


func _anchor_ids(boss: SoulShepherdBoss) -> Array[int]:
	var ids: Array[int] = []
	for target in boss.get_targets():
		if target.kind == CombatTarget.Kind.ANCHOR:
			ids.append(target.target_id)
	return ids


func _visible_children(parent: Node) -> int:
	var count := 0
	for child in parent.get_children():
		if (child as CanvasItem).visible:
			count += 1
	return count


func test_while_vanishing_the_boss_is_no_target_and_no_contact() -> void:
	var boss := _build_boss()
	boss.take_damage(90.0)

	_steps(boss, 1)

	assert_false(boss.is_targetable())
	assert_eq(boss.get_targets().size(), 0)
	assert_eq(boss.get_contact_hitboxes().size(), 0)
	assert_eq(boss.get_body().get_animation_name(), &"teleport_out")


func test_while_channeling_hits_on_the_boss_are_deflected_as_immune() -> void:
	var boss := _build_boss()
	_channel(boss)

	var text := boss.deflect_hit(BossCharacter.BOSS_TARGET_ID, Vector2(900.0, 430.0))

	assert_eq(text, "Immun")
	assert_eq(boss.deflect_hit(_anchor_ids(boss)[0], Vector2.ZERO), "", "Anker sind nicht immun")
	assert_eq(boss.get_body().get_animation_name(), &"channel")


func test_outside_the_harvest_nothing_is_deflected() -> void:
	assert_eq(_build_boss().deflect_hit(BossCharacter.BOSS_TARGET_ID, Vector2.ZERO), "")


func test_anchors_with_bands_cast_bar_and_tint_are_shown() -> void:
	var boss := _build_boss()
	_channel(boss)
	_steps(boss, 10)

	assert_eq(_visible_children(boss.get_node("%Anchors")), 3)
	var cast_bar := boss.get_node("%CastBar") as EntityHealthBar
	assert_true(cast_bar.visible)
	assert_almost_eq(cast_bar.get_fraction(), 1.0 / 24.0, 0.01)
	assert_gt((boss.get_node("%HarvestTint") as AreaTelegraph).get_progress(), 0.0)


func test_damage_on_an_anchor_hurts_the_anchor() -> void:
	var boss := _build_boss()
	_channel(boss)
	var anchor_id := _anchor_ids(boss)[0]

	boss.take_damage_on(anchor_id, 3.0)

	assert_eq(boss.get_state().get_harvest().get_anchors()[0].hp, 5.0)
	assert_eq(boss.get_state().get_hp(), 210.0)


func test_a_destroyed_anchor_shakes_the_camera_and_disappears() -> void:
	var boss := _build_boss()
	_channel(boss)
	watch_signals(boss)

	boss.take_damage_on(_anchor_ids(boss)[0], 8.0)
	_steps(boss, 1)

	assert_signal_emitted_with_parameters(boss, "shake_requested", [2.0, 150.0])
	assert_eq(_visible_children(boss.get_node("%Anchors")), 2)


func test_the_exhausted_boss_is_dimmed_and_labelled() -> void:
	var boss := _build_boss()
	_channel(boss)

	for anchor_id in _anchor_ids(boss):
		boss.take_damage_on(anchor_id, 8.0)
	_steps(boss, 1)

	var label := boss.get_node("%ExhaustedLabel") as Label
	assert_true(label.visible)
	assert_eq(label.text, "Erschöpft")
	assert_false((boss.get_node("%CastBar") as CanvasItem).visible)
	assert_almost_eq(boss.get_body().modulate.r, 0.55, 0.01)
	assert_eq(boss.get_body().get_animation_name(), &"idle")


func test_after_the_harvest_everything_goes_back_to_normal() -> void:
	var boss := _build_boss()
	_channel(boss)
	for anchor_id in _anchor_ids(boss):
		boss.take_damage_on(anchor_id, 8.0)

	_steps(boss, 62)

	assert_false((boss.get_node("%ExhaustedLabel") as CanvasItem).visible)
	assert_eq(boss.get_state().get_phase(), BossPhase.Phase.TWO)
	assert_almost_eq(boss.get_body().modulate.r, 1.0, 0.01)
