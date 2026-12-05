class_name DungeonRunEnd
extends RefCounted
## Das Ende eines Dungeon-Laufs (aus der Welt herausgelöst, damit sie Platz behält): Truhen
## abschließen, das Ergebnis genau einmal nehmen, buchen (`DungeonRunBooking`) und den
## Ergebnis-Bildschirm füllen (Berichte, Beute, Truhen und Goblin, Stufen-Ergebnis). Die Welt
## blendet danach das HUD aus und meldet das Ergebnis.

var _loot: DungeonRunLoot
var _goblin: DungeonTreasureGoblin
var _result_screen: DungeonResultScreen
var _content: DungeonContent
var _config: DungeonConfig


static func create(
	loot: DungeonRunLoot,
	goblin: DungeonTreasureGoblin,
	result_screen: DungeonResultScreen,
	content: DungeonContent,
	config: DungeonConfig
) -> DungeonRunEnd:
	var run_end := DungeonRunEnd.new()
	run_end._loot = loot
	run_end._goblin = goblin
	run_end._result_screen = result_screen
	run_end._content = content
	run_end._config = config
	return run_end


## Bucht den beendeten Lauf und zeigt das Ergebnis; merkt Dungeon, Stufe und Modifikatoren für
## „Nochmal“. Gibt das Ergebnis zurück, oder `null`, wenn es schon genommen war.
func finish(
	run: DungeonRun,
	dungeon: DungeonDef,
	tier: int,
	endless: EndlessContinuation,
	modifier_ids: PackedStringArray
) -> DungeonRunResult:
	_loot.finish_chests(run, run.get_ending() == DungeonRun.Ending.COMPLETED)
	var result := run.take_result()
	if result == null:
		return null
	var highest_before := DungeonProgress.get_highest_unlocked_tier(
		_get_progress(), dungeon, _config
	)
	var is_cleared := dungeon.is_run_cleared(
		result.ending == DungeonRun.Ending.COMPLETED or endless.is_continued(),
		result.elapsed_seconds
	)
	var goblins := _goblin.finish()
	var reports := DungeonRunBooking.book(
		result,
		dungeon,
		tier,
		is_cleared,
		_loot.get_pity(),
		goblins,
		_loot.get_chest_log().get_gold_amount() + result.orb_gold
	)
	_result_screen.show_reports(reports)
	DungeonWorld.restart_dungeon_id = dungeon.id
	DungeonWorld.restart_tier = tier
	DungeonWorld.restart_modifier_ids = modifier_ids
	_result_screen.show_result(result, GameState.game_content)
	_result_screen.show_chests_and_goblin(
		_loot.get_chest_log(),
		_content.chests,
		goblins,
		GameState.game_content,
		_loot.get_rare_item_ids()
	)
	var highest_after := DungeonProgress.get_highest_unlocked_tier(
		_get_progress(), dungeon, _config
	)
	_result_screen.show_tier_outcome(
		dungeon.display_name,
		tier,
		is_cleared,
		highest_after if highest_after > highest_before else 0,
		is_cleared and DungeonProgress.is_tier_unlocked(_get_progress(), dungeon, _config, tier + 1)
	)
	return result


func _get_progress() -> Dictionary[String, DungeonProgressEntry]:
	if GameState.save_data == null:
		return {}
	return GameState.save_data.dungeon_progress
