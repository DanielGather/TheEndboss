extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 5.3, Etappe 5): Fertigkeits-Runen aus dem ersten Boss-Sieg und das
# Nachreichen für alte Spielstände, ohne eigenes Spielstand-Feld. Warlock -> Kettenblitz,
# Deathknight -> Pulsschlag (rune_catalog.tres).

const CHAIN_ITEM: String = "skill_rune_chain_lightning"
const PULSE_ITEM: String = "skill_rune_pulse"

var _content: GameContent


func before_all() -> void:
	_content = SaveFixture.load_content()


func test_the_item_ids_are_the_ones_of_the_catalog() -> void:
	assert_eq(RuneItemDef.skill_item_id(&"chain_lightning"), CHAIN_ITEM)
	assert_eq(RuneItemDef.skill_item_id(&"pulse"), PULSE_ITEM)


# Die Quellen stehen im Runen-Katalog: Warlock -> Kettenblitz, Deathknight -> Pulsschlag; den
# Feuerball hat jeder von Anfang an.
func test_skill_runes_come_from_the_first_victory_over_their_boss() -> void:
	var sources: Dictionary[StringName, String] = {}
	for skill_rune in _content.runes.skill_runes:
		sources[skill_rune.id] = skill_rune.first_victory_boss_id
		if not skill_rune.first_victory_boss_id.is_empty():
			assert_not_null(
				_content.get_boss_encounter(skill_rune.first_victory_boss_id),
				"Boss von %s" % skill_rune.id
			)

	var expected: Dictionary[StringName, String] = {
		&"fireball": "",
		&"chain_lightning": "warlock",
		&"pulse": "deathknight",
		&"frost_lance": "soul_shepherd",
		&"ember_beam": "archivist",
		&"ember_spirits": "",
		&"rune_mine": "",
	}
	assert_eq(sources, expected)


func test_without_a_victory_nothing_is_owed() -> void:
	var lost := _with_record(_new_save(), "warlock", BossRecord.create(3, 0, -1, 0, ""))

	assert_eq(SkillRuneGrant.find_owed(lost, _content).size(), 0)
	assert_same(SkillRuneGrant.grant(lost, _content).save_data, lost)


func test_a_beaten_warlock_gives_the_chain_lightning_once() -> void:
	var save_data := _with_win(_new_save(), "warlock")

	var first := SkillRuneGrant.grant(save_data, _content)
	var second := SkillRuneGrant.grant(first.save_data, _content)

	assert_eq(first.granted_names, ["Kettenblitz"] as Array[String])
	assert_eq(first.save_data.holdings.count_of(CHAIN_ITEM), 1)
	assert_eq(first.save_data.holdings.count_of(PULSE_ITEM), 0)
	assert_eq(second.granted_names, [] as Array[String], "nie doppelt")
	assert_eq(second.save_data.holdings.count_of(CHAIN_ITEM), 1)


func test_a_beaten_deathknight_gives_the_pulse() -> void:
	var save_data := _with_win(_with_win(_new_save(), "deathknight"), "warlock")

	var skill_grant := SkillRuneGrant.grant(save_data, _content)

	assert_eq(skill_grant.save_data.holdings.count_of(PULSE_ITEM), 1)
	assert_eq(skill_grant.save_data.holdings.count_of(CHAIN_ITEM), 1)
	assert_eq(skill_grant.granted_names.size(), 2)


# PRD Zauber, Auslöser, Runenwörter 4.7, Etappe 2: Der erste Sieg über den Archivar gibt den
# Glutstrahl. Seitdem gibt jeder der vier Bosse eine Fertigkeits-Rune.
func test_a_beaten_archivist_gives_the_ember_beam() -> void:
	var save_data := _with_win(_new_save(), "archivist")

	var skill_grant := SkillRuneGrant.grant(save_data, _content)

	assert_eq(skill_grant.granted_names, ["Glutstrahl"] as Array[String])
	assert_eq(skill_grant.save_data.holdings.count_of("skill_rune_ember_beam"), 1)


# PRD Zauber, Auslöser, Runenwörter 4.7, Etappe 1: Der erste Sieg über den Seelenhirten gibt die
# Frostlanze.
func test_a_beaten_soul_shepherd_gives_the_frost_lance() -> void:
	var save_data := _with_win(_new_save(), "soul_shepherd")

	var skill_grant := SkillRuneGrant.grant(save_data, _content)

	assert_eq(skill_grant.granted_names, ["Frostlanze"] as Array[String])
	assert_eq(skill_grant.save_data.holdings.count_of("skill_rune_frost_lance"), 1)


# PRD Zauber, Auslöser, Runenwörter 4.7, Etappe 3: Die Glutgeister kommen sicher beim ersten
# Abschluss des Friedhofs auf Stufe 5; eine niedrigere Stufe reicht nicht.
func test_the_graveyard_on_tier_5_gives_the_ember_spirits() -> void:
	var rune := _content.runes.get_skill_rune(&"ember_spirits")
	assert_eq(rune.first_clear_dungeon_id, "graveyard")
	assert_eq(rune.first_clear_dungeon_tier, 5)
	assert_not_null(_content.dungeon.get_dungeon("graveyard"))

	var tier_4 := _with_dungeon(_new_save(), "graveyard", 4)
	var tier_5 := _with_dungeon(_new_save(), "graveyard", 5)
	var crypt := _with_dungeon(_new_save(), "crypt", 9)

	assert_eq(SkillRuneGrant.find_owed(tier_4, _content).size(), 0)
	assert_eq(SkillRuneGrant.find_owed(crypt, _content).size(), 0)
	var skill_grant := SkillRuneGrant.grant(tier_5, _content)
	assert_eq(skill_grant.granted_names, ["Glutgeister"] as Array[String])
	assert_eq(skill_grant.save_data.holdings.count_of("skill_rune_ember_spirits"), 1)
	assert_eq(SkillRuneGrant.grant(skill_grant.save_data, _content).granted_names.size(), 0)


## „Neustart (Statistiken behalten)“ behält die Siege, setzt aber die Stufen auf 0: Die Rune kommt
## erst mit dem nächsten Sieg wieder.
func test_a_restart_keeping_the_statistics_waits_for_the_next_victory() -> void:
	var restarted := _with_record(
		_new_save(), "warlock", BossRecord.create(5, 2, 60000, 1, "0.1.7")
	)

	assert_eq(SkillRuneGrant.find_owed(restarted, _content).size(), 0)


func test_a_rune_found_before_is_not_given_again() -> void:
	var save_data := _with_win(_new_save(), "warlock")
	var found := PackedStringArray([CHAIN_ITEM])
	save_data = save_data.with_meta_progression(save_data.meta_progression.with_found_items(found))

	assert_eq(SkillRuneGrant.find_owed(save_data, _content).size(), 0)


func test_a_rune_in_a_staff_is_not_given_again() -> void:
	var save_data := _with_win(_new_save(), "warlock")
	var staff_runes := StaffRunes.create_empty().with_set(
		"staff-1", StaffRuneSet.create(&"chain_lightning")
	)
	save_data = save_data.with_meta_progression(
		save_data.meta_progression.with_staff_runes(staff_runes)
	)

	assert_eq(SkillRuneGrant.find_owed(save_data, _content).size(), 0)


func test_without_room_the_rune_waits_and_comes_once_there_is_room() -> void:
	var full := _with_win(
		SaveFixture.with_no_room(SaveData.create_new(_content), _content), "warlock"
	)

	var waiting := SkillRuneGrant.grant(full, _content)

	assert_same(waiting.save_data, full, "nichts geändert")
	assert_eq(waiting.waiting_names, ["Kettenblitz"] as Array[String])
	assert_eq(SkillRuneGrant.find_owed(full, _content).size(), 1, "weiter geschuldet")
	var with_room := _with_win(
		SaveFixture.with_no_room(
			SaveData.create_new(_content), _content, [Vector2i(0, 0)] as Array[Vector2i]
		),
		"warlock"
	)
	var placed := SkillRuneGrant.grant(with_room, _content)
	assert_eq(placed.granted_names, ["Kettenblitz"] as Array[String])
	assert_eq(placed.save_data.holdings.count_of(CHAIN_ITEM), 1)


func test_the_hint_names_given_and_waiting_runes() -> void:
	var ui := _content.runes.ui
	var skill_grant := SkillRuneGrant.new()
	skill_grant.granted_names = ["Kettenblitz"] as Array[String]
	skill_grant.waiting_names = ["Pulsschlag"] as Array[String]

	var hint := skill_grant.describe(ui)

	assert_eq(
		hint,
		(
			"%s\n%s"
			% [
				ui.skill_rune_granted_format.format({"name": "Kettenblitz"}),
				ui.skill_rune_waiting_format.format({"name": "Pulsschlag"}),
			]
		)
	)
	assert_eq(SkillRuneGrant.new().describe(ui), "")


func _new_save() -> SaveData:
	return SaveData.create_new(_content)


func _with_win(save_data: SaveData, boss_id: String) -> SaveData:
	return _with_record(save_data, boss_id, BossRecord.create(1, 1, 60000, 1, "0.1.8", 1))


func _with_dungeon(save_data: SaveData, dungeon_id: String, cleared_tier: int) -> SaveData:
	var progress := save_data.dungeon_progress.duplicate()
	progress[dungeon_id] = DungeonProgressEntry.create(cleared_tier, cleared_tier)
	return save_data.with_dungeon_progress(progress)


func _with_record(save_data: SaveData, boss_id: String, record: BossRecord) -> SaveData:
	var records := save_data.boss_records.duplicate()
	records[boss_id] = record
	return save_data.with_boss_records(records)
