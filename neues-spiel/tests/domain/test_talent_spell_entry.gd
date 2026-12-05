extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 2): Die Zauber-Leiste des Talente-Screens hat je
# Fertigkeits-Rune einen Eintrag (Reihenfolge des Runen-Katalogs). Bekannt ist ein Zauber, dessen
# Rune der Spieler schon einmal hatte (gefunden oder in einem Stab), der Start-Zauber des Stabs
# immer, und einer mit Kills. Erwartete Werte aus der echten Config: Feuerball Rang 1 ab 200,
# Rang 2 ab 1.000 Kills. Seit Etappe 12 hat jeder Zauber einen Baum: „Zauber ohne Baum“ prüft die
# Runenmine mit einem Test-Pool ohne ihren Baum.

var _content: GameContent


func before_all() -> void:
	_content = load("res://src/config/game_content.tres") as GameContent


func _new_save() -> SaveData:
	return StaffStarter.ensure(SaveData.create_new(_content), _content)


func _with_found(save: SaveData, item_ids: PackedStringArray) -> SaveData:
	return save.with_meta_progression(save.meta_progression.with_found_items(item_ids))


func _with_kills(save: SaveData, ability_id: StringName, kills: int) -> SaveData:
	var mastery := save.ability_mastery.duplicate()
	mastery[ability_id] = AbilityMasteryProgress.create(ability_id, kills)
	return save.with_ability_mastery(mastery)


func _find(entries: Array[TalentSpellEntry], ability_id: StringName) -> TalentSpellEntry:
	for entry in entries:
		if entry.ability_id == ability_id:
			return entry
	return null


func test_there_is_one_entry_per_skill_rune_in_catalog_order() -> void:
	var entries := TalentSpellEntry.list_all(_new_save(), _content)

	assert_eq(entries.size(), _content.runes.skill_runes.size())
	for index in entries.size():
		var rune := _content.runes.skill_runes[index]
		assert_eq(entries[index].ability_id, DungeonAbility.get_source_id(rune.ability_id))
		assert_eq(entries[index].display_name, rune.display_name)
		assert_eq(entries[index].accent_color, rune.accent_color)


func test_a_new_character_knows_only_the_fireball() -> void:
	var entries := TalentSpellEntry.list_all(_new_save(), _content)

	for entry in entries:
		assert_eq(entry.is_known, entry.ability_id == AbilityHit.SOURCE_FIREBALL, entry.ability_id)


func test_a_found_skill_rune_makes_its_spell_known() -> void:
	var found := PackedStringArray([RuneItemDef.skill_item_id(&"chain_lightning")])
	var entries := TalentSpellEntry.list_all(_with_found(_new_save(), found), _content)

	assert_true(_find(entries, AbilityHit.SOURCE_CHAIN_LIGHTNING).is_known)
	assert_false(_find(entries, AbilityHit.SOURCE_PULSE).is_known)


func test_the_runenmine_from_the_shop_stays_hidden_until_it_is_bought() -> void:
	var entries := TalentSpellEntry.list_all(_new_save(), _content)

	assert_false(_find(entries, AbilityHit.SOURCE_RUNE_MINE).is_known)


func test_a_spell_with_kills_is_known_even_without_a_recorded_rune() -> void:
	var save := _with_kills(_new_save(), AbilityHit.SOURCE_PULSE, 12)

	var pulse := _find(TalentSpellEntry.list_all(save, _content), AbilityHit.SOURCE_PULSE)

	assert_true(pulse.is_known)
	assert_eq(pulse.progress.total_kills, 12)


func test_a_spell_without_a_tree_has_no_next_rank() -> void:
	var save := _with_kills(_new_save(), AbilityHit.SOURCE_RUNE_MINE, 1234)
	var content := _content.duplicate() as GameContent
	var pool := _content.mastery.duplicate() as MasteryPoolConfig
	var trees: Array[AbilityMasteryTreeDef] = []
	for tree in _content.mastery.trees:
		if tree.ability_id != AbilityHit.SOURCE_RUNE_MINE:
			trees.append(tree)
	pool.trees = trees
	content.mastery = pool

	var mine := _find(TalentSpellEntry.list_all(save, content), AbilityHit.SOURCE_RUNE_MINE)

	assert_false(mine.has_tree())
	assert_eq(mine.get_next_rank(), 0)
	assert_eq(mine.get_next_rank_kills(), 0)


func test_the_fireball_names_its_next_rank_and_threshold() -> void:
	var tree := _content.mastery.get_tree(AbilityHit.SOURCE_FIREBALL)
	var save := _with_kills(_new_save(), AbilityHit.SOURCE_FIREBALL, 250)

	var fireball := _find(TalentSpellEntry.list_all(save, _content), AbilityHit.SOURCE_FIREBALL)

	assert_true(fireball.has_tree())
	assert_eq(fireball.get_next_rank(), 2)
	assert_eq(fireball.get_next_rank_kills(), tree.ranks[1].required_kills)
	assert_eq(fireball.get_next_rank_kills(), 1000)


func test_after_the_last_rank_there_is_no_next_rank() -> void:
	var tree := _content.mastery.get_tree(AbilityHit.SOURCE_FIREBALL)
	var save := _with_kills(_new_save(), AbilityHit.SOURCE_FIREBALL, tree.ranks[-1].required_kills)

	var fireball := _find(TalentSpellEntry.list_all(save, _content), AbilityHit.SOURCE_FIREBALL)

	assert_eq(fireball.get_next_rank(), 0)
	assert_eq(fireball.get_next_rank_kills(), 0)
