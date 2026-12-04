extends DungeonWorldTestCase

# Neu (PRD Feuerball-Talentbaum 5, Rang 2): Die gewählten Talente erreichen die Feuerbälle des
# Laufs; ein Treffer mit Versengen macht den Gegner verwundbar für alle folgenden Treffer, ein
# Treffer mit Rückstoß stößt ihn weg. Ein Gegner, den der Treffer tötet, wird weder versengt noch
# gestoßen.

var _world: DungeonWorld


func before_each() -> void:
	super.before_each()
	without_waves()


func _enemy(hp: float = 1000.0) -> DungeonEnemy:
	var enemy := spawn_enemy(_world, "skeleton_melee", Vector2(1650.0, 844.0))
	enemy.hp = hp
	return enemy


func _scorching_hit(enemy: DungeonEnemy, amount: float) -> AbilityHit:
	var hit := AbilityHit.create(str(enemy.id), amount)
	hit.talents = FireballTalents.new()
	hit.talents.set_scorch(3000.0, 10.0, Color.ORANGE)
	return hit


func _first_flight() -> FireballFlight:
	for _frame in 40:
		play_frames(_world, 1)
		if not _world.get_fireball().get_projectiles().is_empty():
			break
	return _world.get_fireball().get_projectiles()[0].flight


func test_the_chosen_rank_two_talent_goes_with_every_fireball() -> void:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"fireball": AbilityMasteryProgress.create(&"fireball", 1000, [1, 2] as Array[int])
	}
	start_game_with(SaveData.create_new(game_content).with_ability_mastery(mastery))
	_world = build_world()
	spawn_enemy(_world, "skeleton_melee", Vector2(2400.0, 844.0))

	var flight := _first_flight()

	assert_eq(flight.talents.knockback_px, 50.0, "Rückstoß")
	assert_false(flight.talents.has_scorch(), "Versengen nicht gewählt")


func test_a_scorched_enemy_takes_more_damage_from_the_next_hit() -> void:
	_world = build_world()
	var enemy := _enemy()

	_world._apply_hits([_scorching_hit(enemy, 10.0)] as Array[AbilityHit])
	assert_true(enemy.is_scorched())
	assert_almost_eq(enemy.hp, 990.0, 0.0001, "der versengende Treffer selbst zählt normal")
	_world._apply_hits([AbilityHit.create(str(enemy.id), 10.0)] as Array[AbilityHit])

	assert_almost_eq(enemy.hp, 979.0, 0.0001, "+10 % aus jeder Quelle")


func test_a_push_moves_the_hit_enemy() -> void:
	_world = build_world()
	var enemy := _enemy()
	var hit := AbilityHit.create(str(enemy.id), 10.0)
	hit.push = Vector2(50.0, 0.0)

	_world._apply_hits([hit] as Array[AbilityHit])

	assert_eq(enemy.position, Vector2(1700.0, 844.0))


func test_an_impact_hurts_both_enemies_in_the_run() -> void:
	_world = build_world()
	var pushed := _enemy()
	var partner := spawn_enemy(_world, "skeleton_melee", Vector2(1690.0, 844.0))
	partner.hp = 1000.0
	var hit := AbilityHit.create(str(pushed.id), 100.0)
	hit.push = Vector2(50.0, 0.0)
	hit.talents = FireballTalents.new()
	hit.talents.impact = ImpactEffect.new()

	_world._apply_hits([hit] as Array[AbilityHit])

	assert_almost_eq(pushed.hp, 860.0, 0.0001, "100 Treffer + 40 Aufprall")
	assert_almost_eq(partner.hp, 960.0, 0.0001)


func _build_world_with(chosen: Array[int], skill_id: StringName = &"") -> DungeonWorld:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"fireball": AbilityMasteryProgress.create(&"fireball", 2000, chosen)
	}
	var save := SaveData.create_new(game_content).with_ability_mastery(mastery)
	if not String(skill_id).is_empty():
		var staff := GridItemEntry.create("staff-1", "novice_staff", 0, 0, 0)
		var rune_sets: Dictionary[String, StaffRuneSet] = {"staff-1": StaffRuneSet.create(skill_id)}
		save = save.with_active_grid([staff] as Array[GridItemEntry])
		save = save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	start_game_with(save)
	return build_world()


func test_the_steady_hand_sign_shows_while_standing_until_death() -> void:
	_world = _build_world_with([0, 0, 1] as Array[int])
	var fireball := _world.get_fireball()
	assert_false(fireball.is_steady_hand_shown())

	play_frames(_world, 60)
	assert_true(fireball.is_steady_hand_shown(), "lange genug gestanden")
	_world.get_player().position += Vector2(20.0, 0.0)
	play_frames(_world, 1)
	assert_false(fireball.is_steady_hand_shown(), "bewegt")
	play_frames(_world, 60)
	assert_true(fireball.is_steady_hand_shown())

	kill_the_player(_world)
	play_frames(_world, 3)
	assert_false(fireball.is_steady_hand_shown(), "tot")


# PRD Kettenblitz/Pulsschlag, Etappe 5: Mit einem anderen Start-Zauber wirken die Feuerball-Talente
# nicht, also zeigt die Figur auch das Zeichen der Ruhigen Hand nicht.
func test_with_another_start_spell_no_steady_hand_sign_shows() -> void:
	_world = _build_world_with([0, 0, 1] as Array[int], &"chain_lightning")

	play_frames(_world, 60)

	assert_false(_world.get_fireball().is_steady_hand_shown())


func test_without_the_talent_no_steady_hand_sign_shows() -> void:
	_world = _build_world_with([0, 0, 0] as Array[int])

	play_frames(_world, 60)

	assert_false(_world.get_fireball().is_steady_hand_shown())


func test_a_killing_hit_neither_scorches_nor_pushes() -> void:
	_world = build_world()
	var enemy := _enemy(5.0)
	var hit := _scorching_hit(enemy, 10.0)
	hit.push = Vector2(50.0, 0.0)

	_world._apply_hits([hit] as Array[AbilityHit])

	assert_true(enemy.is_dying())
	assert_false(enemy.is_scorched())
	assert_eq(enemy.position, Vector2(1650.0, 844.0))


func test_a_burning_enemy_takes_its_ticks_and_a_kill_by_the_burn_counts_for_the_fireball() -> void:
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	_world = build_world()
	var enemy := _enemy(20.0)
	var hit := AbilityHit.create(str(enemy.id), 10.0)
	hit.source_ability_id = AbilityHit.SOURCE_FIREBALL
	hit.element = Element.Kind.FIRE
	hit.talents = FireballTalents.new()
	# Grundwert der echten Config (5 %) plus Zuschlag 95 % = 100 % pro s, also 5 je Takt.
	hit.talents.set_burn(100.0 - game_content.dungeon.status_effects.burn_base_damage_per_s_percent)

	_world._apply_hits([hit] as Array[AbilityHit])
	assert_true(enemy.conditions.burn.is_burning())
	for _frame in 120:
		play_frames(_world, 1)
		if _world.get_horde().get_alive_count() == 0:
			break

	assert_eq(_world.get_horde().get_alive_count(), 0, "5 je Takt, nach zwei Takten tot")
	assert_eq(
		_world.get_run().get_kills_by_ability(), {&"fireball": 1} as Dictionary[StringName, int]
	)
