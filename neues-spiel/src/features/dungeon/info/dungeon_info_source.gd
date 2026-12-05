class_name DungeonInfoSource
extends RefCounted
## Der Inhalt der Dungeon-Info-Box für den Spieler jetzt: liest den Spielstand (`GameState`) und
## übergibt Endwerte, Endwerte im Dungeon, die Namen der Fähigkeiten, die bekannten Runenwörter und
## die Zauber mit verdecktem Talentbaum an den Baustein `DungeonInfoBuilder`. Eine Stelle für
## Dungeon-Fenster und Pausenmenü.

const ABILITY_LIST_UI: AbilityListUiConfig = preload(
	"res://src/config/dungeon/ability_list_ui_config.tres"
)


## Der Inhalt für diesen Dungeon und diese Stufe mit den Werten des Charakters.
static func build(dungeon: DungeonDef, tier: int) -> DungeonInfoData:
	var game_content := GameState.game_content
	var full_stats := GameState.get_final_stats()
	return DungeonInfoBuilder.build(
		game_content,
		dungeon,
		tier,
		full_stats,
		DungeonStatCalc.compute_dungeon_stats(full_stats, game_content, dungeon, tier),
		ABILITY_LIST_UI,
		GameState.get_known_rune_word_ids(),
		TalentSpellEntry.list_hidden_tree_ids(GameState.save_data, game_content)
	)
