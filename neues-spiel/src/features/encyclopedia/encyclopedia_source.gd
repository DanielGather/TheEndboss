class_name EncyclopediaSource
extends RefCounted
## Liest den Spielstand (`GameState`) und baut daraus, worüber die Enzyklopädie erzählt: die
## Dungeons
## (`DungeonInfoSource`) und die Bosse (Regeln des Kampfes und Seiten der Stufe, dieselben Bausteine
## wie im Detailfenster der Boss-Auswahl).

## Beginn der `id` von Dungeons und Bossen.
const DUNGEON_PREFIX: String = "dungeon:"
const BOSS_PREFIX: String = "boss:"


## `texts`: die Seiten, die es nur in der Enzyklopädie gibt.
static func list_dungeons(texts: EncyclopediaInfoConfig) -> Array[EncyclopediaSubject]:
	var content := GameState.game_content.dungeon
	var progress := GameState.save_data.dungeon_progress
	var subjects: Array[EncyclopediaSubject] = []
	var choices := DungeonSelection.build_choices(
		content,
		progress,
		GameState.save_data.boss_records,
		GameState.game_content.get_boss_names(),
		OS.is_debug_build()
	)
	for choice in choices:
		var dungeon := choice.dungeon
		var highest := DungeonProgress.get_highest_unlocked_tier(
			progress, dungeon, content.dungeon_config
		)
		subjects.append(
			EncyclopediaSubject.create(
				DUNGEON_PREFIX + dungeon.id,
				dungeon.display_name,
				dungeon.accent_color,
				choice.is_unlocked,
				Vector2i(dungeon.min_tier, highest),
				DungeonProgress.get_entry(progress, dungeon).last_selected_tier,
				_build_dungeon.bind(dungeon, texts)
			)
		)
	return subjects


## Alle Bosse der Auswahl; sie beginnen auf der höchsten freien Stufe. Zurzeit ist keiner gesperrt.
static func list_bosses(
	roster: BossRoster, fireball_config: FireballConfig, hidden_text: String
) -> Array[EncyclopediaSubject]:
	var subjects: Array[EncyclopediaSubject] = []
	for encounter in GameState.game_content.boss_encounters:
		var entry := roster.get_entry(encounter.boss_id)
		if entry == null or not entry.enabled:
			continue
		var highest := GameState.get_highest_unlocked_boss_tier(encounter.boss_id)
		subjects.append(
			EncyclopediaSubject.create(
				BOSS_PREFIX + encounter.boss_id,
				encounter.display_name,
				entry.accent_color,
				true,
				Vector2i(1, highest),
				highest,
				_build_boss.bind(encounter, entry, fireball_config, hidden_text)
			)
		)
	return subjects


static func _build_dungeon(
	tier: int, dungeon: DungeonDef, texts: EncyclopediaInfoConfig
) -> DungeonInfoData:
	var info := DungeonInfoSource.build(dungeon, tier)
	var key_texts: Dictionary[StringName, String] = {}
	for action in texts.controls:
		key_texts[action] = InputActionText.get_key_text(action)
	info.sections.append_array(
		EncyclopediaInfoBuilder.build(GameState.game_content, texts, key_texts)
	)
	return info


static func _build_boss(
	tier: int,
	encounter: BossEncounterConfig,
	entry: BossEntry,
	fireball_config: FireballConfig,
	hidden_text: String
) -> DungeonInfoData:
	var content := GameState.game_content
	var info := DungeonInfoData.new()
	info.title = encounter.display_name
	var rules := entry.build_rules_info()
	if rules != null:
		info.sections.append_array(rules.sections)
	if encounter.tiers != null:
		var profile := PlayerCombatProfile.from_stats(
			GameState.get_final_stats(), content.character_config, fireball_config.base_cooldown_s
		)
		var tier_info := BossTierInfoBuilder.build(
			encounter,
			_first_conditions(encounter, tier - 1),
			content,
			content.dungeon.info_ui,
			profile,
			GameState.get_meta_progression().loot_pity
		)
		info.sections.append_array(tier_info.sections)
	var highest_tiers: Dictionary[String, int] = {}
	for other in content.boss_encounters:
		highest_tiers[other.boss_id] = GameState.get_highest_unlocked_boss_tier(other.boss_id)
	info.sections.append_array(
		LadderInfoBuilder.build_bosses(content, content.dungeon.info_ui, highest_tiers, hidden_text)
	)
	return info


## Der Boss mit den ersten `count` seiner Bedingungen (so viele braucht die gezeigte Stufe).
static func _first_conditions(encounter: BossEncounterConfig, count: int) -> BossConditionSet:
	return BossConditionSet.create(
		encounter.tiers.condition_ids.slice(0, count),
		encounter.tiers,
		GameState.game_content.boss_affixes
	)
