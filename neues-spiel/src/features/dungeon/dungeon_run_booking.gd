class_name DungeonRunBooking
extends RefCounted
## Das Buchen des Ergebnisses eines Dungeon-Laufs in den Spielstand (aus `DungeonWorld` ausgelöst,
## damit die Welt Platz behält): Beute, Pech-Ausgleich, erstes Eisenerz, Fortschritt der Stufe,
## Fertigkeits-Runen aus dem Abschluss einer Stufe, Schaden und Kills. Gebucht wird erst am Ende,
## nie während des Laufs. Ein Fehlschlag wird mit Code geloggt, nie mit Spielstandinhalten.


## Bucht das Ergebnis. `is_cleared`: Zählt die Stufe als geschafft? `pity`: der Pech-Ausgleich des
## Laufs (auch nach dem Tod zählen alle Versuche). `goblins`: die Schatz-Goblins des Laufs (der
## Lauf selbst zählt mit, für „der erste Goblin im n-ten Lauf“). `run_gold`: das Gold der
## eingesammelten Truhen und Gold-Kugeln. Gibt zurück, was der Lauf zu den Talentbäumen der
## Zauber und zum Charakter-Level beigetragen hat und ob das erste Eisenerz dabei war, für
## den Ergebnis-Bildschirm.
static func book(
	result: DungeonRunResult,
	dungeon: DungeonDef,
	tier: int,
	is_cleared: bool,
	pity: PityState,
	goblins: TreasureGoblinStats,
	run_gold: int = 0
) -> CombatRunReports:
	var spell_source := DungeonAbility.get_source_id(GameState.get_start_ability_id())
	var spell_kills_before := GameState.get_mastery_progress(spell_source).total_kills
	var mastery_pool := GameState.game_content.mastery
	var tree_kills_before := MasteryRunReport.kills_by_tree(
		mastery_pool, GameState.save_data.ability_mastery
	)
	var total_kills_before := GameState.get_meta_progression().total_kill_count
	var unlocked_before := DungeonUnlockHint.list_unlocked()
	var waypoints := GameState.game_content.dungeon.waypoints
	var waypoints_before := DungeonWaypoints.list_unlocked_ids(waypoints)
	_log_failure(GameState.collect_dungeon_loot(result.loot), "Beute")
	_log_failure(GameState.collect_dungeon_gear(result.gear), "Ausrüstung")
	_log_failure(GameState.earn_gold(run_gold), "Gold aus Truhen und Gold-Kugeln")
	_log_failure(GameState.record_loot_pity(pity.get_persistent_misses()), "Pech-Ausgleich")
	_log_failure(
		GameState.record_dungeon_run(goblins, result.milestones), "Lauf und Schatz-Goblins"
	)
	var loot_hint := DungeonUnlockHint.join(
		PackedStringArray(
			[GameState.note_first_iron(result.loot), GameState.note_first_consumable(result.loot)]
		)
	)
	_log_failure(GameState.record_dungeon_result(dungeon, tier, is_cleared), "Fortschritt")
	# PRD Zauber, Auslöser, Runenwörter 4.7: Fertigkeits-Runen aus einem Dungeon-Abschluss.
	var skill_rune_hint := GameState.grant_owed_skill_runes().describe(
		GameState.game_content.runes.ui
	)
	var elapsed_ms := roundi(result.elapsed_seconds * 1000.0)
	_log_failure(
		GameState.record_combat_totals(
			CombatRunTotals.create(
				result.damage_dealt, result.kills, elapsed_ms, elapsed_ms, result.kills_by_ability
			)
		),
		"Schaden und Kills"
	)
	return (
		CombatRunReports
		. create(
			GameState.build_mastery_report(spell_source, spell_kills_before),
			GameState.build_level_up_report(total_kills_before),
			loot_hint,
			(
				DungeonUnlockHint
				. join(
					PackedStringArray(
						[
							DungeonUnlockHint.describe_new(unlocked_before),
							DungeonWaypoints.describe_new_unlocks(waypoints, waypoints_before),
							skill_rune_hint,
						]
					)
				)
			),
			MasteryRunReport.list_others(
				mastery_pool,
				tree_kills_before,
				MasteryRunReport.kills_by_tree(mastery_pool, GameState.save_data.ability_mastery),
				spell_source
			)
		)
	)


static func _log_failure(booking_outcome: Outcome, booked_part: String) -> void:
	if booking_outcome.is_ok:
		return
	push_error(
		(
			"%s: %s des Dungeon-Laufs nicht gebucht. %s"
			% [booking_outcome.code, booked_part, booking_outcome.message]
		)
	)
