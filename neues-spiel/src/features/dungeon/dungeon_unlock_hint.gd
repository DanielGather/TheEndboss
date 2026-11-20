class_name DungeonUnlockHint
extends RefCounted
## „Neuer Dungeon freigeschaltet: …“ im Ergebnisfenster des Kampfes, der ihn freischaltet
## (PRD_Beute_Fortschrittskette 13): Vor dem Buchen merkt sich `list_unlocked` die freien Dungeons,
## nach dem Buchen nennt `describe_new` die neu freigeschalteten. So braucht der Spielstand keinen
## eigenen Merker. Liest nur den `GameState`; Text aus der `DungeonInfoUiConfig`.


## Die IDs der Dungeons, die jetzt frei sind (ohne Spiel keine).
static func list_unlocked() -> PackedStringArray:
	var unlocked_ids := PackedStringArray()
	if not GameState.has_game():
		return unlocked_ids
	for dungeon in _listed_dungeons():
		if _is_unlocked(dungeon):
			unlocked_ids.append(dungeon.id)
	return unlocked_ids


## Je neu freigeschaltetem Dungeon eine Zeile; leer, wenn keiner dazukam.
static func describe_new(unlocked_before: PackedStringArray) -> String:
	if not GameState.has_game():
		return ""
	var texts := GameState.game_content.dungeon.info_ui
	var lines := PackedStringArray()
	for dungeon in _listed_dungeons():
		if _is_unlocked(dungeon) and not unlocked_before.has(dungeon.id):
			lines.append(
				texts.dungeon_unlocked_hint_format.format({"dungeon": dungeon.display_name})
			)
	return "\n".join(lines)


## Mehrere Hinweise untereinander; leere fallen weg.
static func join(hints: PackedStringArray) -> String:
	var shown := PackedStringArray()
	for hint in hints:
		if not hint.is_empty():
			shown.append(hint)
	return "\n".join(shown)


## Die Dungeons der Auswahl, im Debug-Build mit eingeschaltetem Dummy-Dungeon auch er.
static func _listed_dungeons() -> Array[DungeonDef]:
	var content := GameState.game_content.dungeon
	var listed := content.get_dungeons_sorted()
	if OS.is_debug_build() and content.dev_config.show_dummy_dungeon:
		listed.append(content.get_debug_dummy())
	return listed


static func _is_unlocked(dungeon: DungeonDef) -> bool:
	return DungeonProgress.is_dungeon_unlocked(
		GameState.save_data.dungeon_progress, dungeon, GameState.save_data.boss_records
	)
