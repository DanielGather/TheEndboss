extends GutTest

# PRD_Beute_Fortschrittskette 13: Ein Dungeon kann außer über eine geschaffte Stufe auch über einen
# besiegten Boss freigeschaltet werden (`DungeonUnlockRequirement.Kind.BOSS_DEFEATED`, Fahrplan von
# Daniel: der Warlock schaltet Dungeon 2 frei). Gesperrt zeigt die Auswahl „Gesperrt –
# freischalten: Warlock besiegen“ (oder den eigenen `locked_text`). Der Dummy-Dungeon (Kopie der
# Krypta, nur Debug-Build und mit Schalter) prüft das ohne zweiten echten Dungeon.

var _content: GameContent
var _dungeon: DungeonDef


func before_each() -> void:
	_content = SaveFixture.load_content()
	_dungeon = _content.dungeon.get_first_dungeon().duplicate() as DungeonDef
	_dungeon.id = "tower"
	_dungeon.unlock_requirement = _boss_requirement("warlock")


func _boss_requirement(boss_id: String) -> DungeonUnlockRequirement:
	var requirement := DungeonUnlockRequirement.new()
	requirement.kind = DungeonUnlockRequirement.Kind.BOSS_DEFEATED
	requirement.boss_id = boss_id
	return requirement


func _records(wins: int) -> Dictionary[String, BossRecord]:
	if wins == 0:
		return {"warlock": BossRecord.create(1, 0, BossRecord.NO_BEST_TIME_MS, 0, "")}
	return {"warlock": BossRecord.create(wins, wins, 1000, 1, "", wins)}


func test_without_a_victory_over_the_boss_the_dungeon_is_locked() -> void:
	var progress: Dictionary[String, DungeonProgressEntry] = {}

	assert_false(DungeonProgress.is_dungeon_unlocked(progress, _dungeon))
	assert_false(DungeonProgress.is_dungeon_unlocked(progress, _dungeon, _records(0)))


func test_one_victory_unlocks_it() -> void:
	var progress: Dictionary[String, DungeonProgressEntry] = {}

	assert_true(DungeonProgress.is_dungeon_unlocked(progress, _dungeon, _records(1)))


func test_victories_without_a_cleared_tier_keep_it_locked() -> void:
	# Nach dem Neustart im Profil: Siege bleiben als Statistik, die Stufe ist wieder 0.
	var progress: Dictionary[String, DungeonProgressEntry] = {}
	var restarted := BossRecord.without_cleared_tiers(_records(3))

	assert_eq(restarted["warlock"].wins, 3)
	assert_eq(restarted["warlock"].best_time_ms, 1000)
	assert_false(DungeonProgress.is_dungeon_unlocked(progress, _dungeon, restarted))


func test_a_boss_requirement_needs_a_boss_and_no_dungeon() -> void:
	var requirement := _boss_requirement("")

	assert_eq(requirement.validate(), ["boss_id fehlt."] as Array[String])
	assert_eq(_boss_requirement("warlock").validate(), [] as Array[String])


func test_the_content_reports_an_unknown_boss() -> void:
	_dungeon.unlock_requirement = _boss_requirement("drache")
	_content.dungeon = _content.dungeon.duplicate() as DungeonContent
	_content.dungeon.dungeons = (
		[_content.dungeon.get_first_dungeon(), _dungeon] as Array[DungeonDef]
	)

	assert_has(
		_content.validate(),
		'dungeon: Dungeon "tower": unlock_requirement: Boss "drache" ist unbekannt.'
	)


func test_the_locked_choice_names_the_boss() -> void:
	var choice := DungeonChoice.create(
		_dungeon, {}, [_dungeon] as Array[DungeonDef], [], {}, {"warlock": "Warlock"}
	)

	assert_false(choice.is_unlocked)
	assert_eq(choice.required_boss_name, "Warlock")


func test_the_dummy_dungeon_appears_only_in_a_debug_build_with_its_switch() -> void:
	var dungeon_content := _content.dungeon.duplicate() as DungeonContent
	dungeon_content.dev_config = dungeon_content.dev_config.duplicate() as DungeonDevConfig
	var no_records: Dictionary[String, BossRecord] = {}

	var ids_of := func(is_debug_build: bool) -> Array[String]:
		var ids: Array[String] = []
		for choice in DungeonSelection.build_choices(
			dungeon_content, {}, no_records, {}, is_debug_build
		):
			ids.append(choice.dungeon.id)
		return ids

	# Der Friedhof (Dungeon 2, PRD_Dungeon2_Friedhof) steht immer in der Liste, gesperrt bis zum
	# Warlock-Sieg.
	assert_eq(ids_of.call(true), ["crypt", "graveyard"] as Array[String], "Schalter aus")
	dungeon_content.dev_config.show_dummy_dungeon = true
	assert_eq(ids_of.call(false), ["crypt", "graveyard"] as Array[String], "Release-Build")
	var debug_ids: Array[String] = ids_of.call(true)
	assert_eq(
		debug_ids,
		["crypt", "graveyard", dungeon_content.dev_config.dummy_dungeon_id] as Array[String]
	)
	var dummy := dungeon_content.get_dungeon(dungeon_content.dev_config.dummy_dungeon_id)
	assert_eq(dummy.unlock_requirement.kind, DungeonUnlockRequirement.Kind.BOSS_DEFEATED)
	assert_eq(dummy.unlock_requirement.boss_id, "warlock")
