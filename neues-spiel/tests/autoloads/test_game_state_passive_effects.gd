extends GameStateTestCase

# Neu (PRD Stäbe/Runen/Passivbaum 7.4, Etappe 6): Der Spielzustand liefert die Effekte der
# vergebenen Knoten für jede Fähigkeit. Die Fertigkeit des Stabs bekommt sie vor den Talenten
# (im Boss-Kampf ohne Talente), jede andere Fähigkeit vor ihren Karten; der Aufsammelradius der
# Knoten gilt im ganzen Lauf.


func _with_nodes(target_ids: Array[String]) -> SaveData:
	var tree := PassiveTree.build(game_content.passive_tree)
	var allocated := PackedStringArray()
	for target_id in target_ids:
		allocated.append_array(tree.path_to(allocated, target_id))
	var save_data := SaveFixture.with_staff(SaveData.create_new(game_content), game_content)
	return save_data.with_meta_progression(
		save_data.meta_progression.with_kill_count(1000000).with_passive_nodes(allocated)
	)


func _count(effects: Array[AbilityUpgradeEffect], script: Script) -> int:
	var count := 0
	for effect in effects:
		if effect.get_script() == script:
			count += 1
	return count


func test_other_abilities_get_the_effects_that_fit_their_tags() -> void:
	start_with(_with_nodes(["flaechenglut:notable"]))

	var wave_effects := game_state.get_passive_effects_for(DungeonAbility.Id.FIREWAVE)
	var meteor_effects := game_state.get_passive_effects_for(DungeonAbility.Id.METEOR_SHOWER)

	assert_gt(_count(wave_effects, AreaBonusEffect), 0)
	assert_gt(_count(wave_effects, DamageBonusEffect), 0)
	assert_eq(wave_effects.size(), meteor_effects.size())


func test_the_ability_of_the_staff_gets_its_passive_effects_only_once() -> void:
	# Sie bekommt sie über `get_mastery_effects` (vor den Talenten); der Weg der anderen Fähigkeiten
	# liefert für sie nichts, sonst zählten sie doppelt.
	start_with(_with_nodes(["geschosse:notable"]))

	var side_effects := game_state.get_passive_effects_for(DungeonAbility.Id.FIREBALL)
	var staff_effects := game_state.get_mastery_effects(AbilityHit.SOURCE_FIREBALL)

	assert_eq(side_effects.size(), 0)
	assert_gt(_count(staff_effects, DamageBonusEffect), 0)


func test_in_the_boss_fight_only_the_effects_for_projectiles_apply() -> void:
	start_with(_with_nodes(["flaechenglut:notable", "geschosse:notable"]))

	var boss_effects := game_state.get_boss_ability_effects()

	assert_eq(_count(boss_effects, AreaBonusEffect), 0, "Flächen gibt es dort nicht")
	for effect in boss_effects:
		var damage := effect as DamageBonusEffect
		if damage != null:
			assert_true(damage.applies_to_tags(AbilityTag.Tag.PROJECTILE))
	assert_gt(_count(boss_effects, DamageBonusEffect), 0)


func test_the_collector_nodes_give_no_pickup_radius_anymore() -> void:
	# PRD Karten, Builds und Entwicklungen 6.4: der Sammler gibt Lauftempo statt Aufsammelradius.
	start_with(_with_nodes(["sammler:notable"]))

	assert_eq(game_state.get_passive_pickup_radius_percent(), 0.0)


func test_without_a_game_there_are_no_passive_effects() -> void:
	assert_eq(game_state.get_passive_effects_for(DungeonAbility.Id.FIREWAVE).size(), 0)
	assert_eq(game_state.get_passive_pickup_radius_percent(), 0.0)
