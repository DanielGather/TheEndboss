class_name DungeonProgressEntry
extends RefCounted
## Der Fortschritt in einem Dungeon (`byDungeon[id]` im Slice `dungeonProgress`,
## PRD_Dungeon_Skalierung 13.1): die höchste geschaffte Stufe und die zuletzt gewählte. Steht im
## Spielstand (`SaveData.dungeon_progress`, je `dungeon_id`). Nach `create` nie verändert.

## Die höchste geschaffte Stufe; 0 = noch keine geschafft.
var highest_cleared_tier: int
## Die zuletzt gewählte Stufe (mindestens 1); der Start-Bildschirm schlägt sie vor.
var last_selected_tier: int


static func create(cleared_tier: int, selected_tier: int) -> DungeonProgressEntry:
	assert(cleared_tier >= 0, "Die höchste geschaffte Stufe ist nie negativ: %d" % cleared_tier)
	assert(selected_tier >= 1, "Die gewählte Stufe ist mindestens 1: %d" % selected_tier)
	var entry := DungeonProgressEntry.new()
	entry.highest_cleared_tier = cleared_tier
	entry.last_selected_tier = selected_tier
	return entry


## Ein Dungeon ohne Fortschritt: nichts geschafft, die niedrigste Stufe gewählt.
static func create_empty(first_tier: int) -> DungeonProgressEntry:
	return create(0, first_tier)
