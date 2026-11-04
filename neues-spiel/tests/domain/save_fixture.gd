class_name SaveFixture
extends RefCounted
## Test-Hilfe für die Spielstand-Tests: der echte Inhalt und ein Spielstand, in dem jedes Feld einen
## Wert hat. Er ist gültig für den echten Inhalt (`game_content.tres`) und für die Prüfungen von
## `SaveData.from_dict`:
##   - Skills: Schmelzen Level 3 mit 150 XP, Schmieden Level 2 mit 70 XP
##   - Inventar: 12 Kupfererz, 4 Kupferbarren, 0 Eisenbarren (ein Slot mit Menge 0)
##   - aktives Raster: crafted-0 (iron_hat, 2 x 2) bei Spalte 0, Zeile 0
##   - Lager: starter-0-iron_hat (2 x 2) bei 0,0; crafted-1 (copper_gloves, 2 x 2) bei 2,0;
##     boss-loot-0 (warlock_ring, 1 Zelle) bei 4,0
##   - Account-Stats: 2 gefertigt, 480.5 Schaden, 17 Kills, beste Laufzeit 125000 ms, beste Kills
##     40, Spielzeit 3600000 ms
##   - Upgrades: crafted-0 auf Stufe 2 (iron_hat hat 3 Stufen), boss-loot-0 auf Stufe 1
##   - Boss: warlock mit 5 Versuchen, 2 Siegen und Bestzeit 90000 ms (Unix 1, Version 0.1.0);
##     1 abgeholte Beute (boss-loot-0)

const GAME_CONTENT_PATH: String = "res://src/config/game_content.tres"


## Die echten Inhalte, aber mit Starter-Items im Lager: Im Spiel beginnt man ohne Items, viele Tests
## brauchen aber welche zum Verschieben.
static func load_content() -> GameContent:
	var content := (load(GAME_CONTENT_PATH) as GameContent).duplicate() as GameContent
	content.inventory_grid_config = content.inventory_grid_config.duplicate() as InventoryGridConfig
	content.inventory_grid_config.starter_storage_item_ids = (
		["iron_hat", "copper_gloves", "copper_boots"] as Array[String]
	)
	return content


static func entry(
	instance_id: String,
	item_id: String,
	column: int,
	row: int,
	quarter_turns: int = 0,
	is_mirrored: bool = false
) -> GridItemEntry:
	return GridItemEntry.create(instance_id, item_id, column, row, quarter_turns, is_mirrored)


static func rich_save() -> SaveData:
	var skills := SkillSet.create(SkillProgress.create(3, 150), SkillProgress.create(2, 70))
	var inventory: Dictionary[String, int] = {
		"raw_ore_copper": 12, "ingot_copper": 4, "ingot_iron": 0
	}
	var active_grid: Array[GridItemEntry] = [entry("crafted-0", "iron_hat", 0, 0)]
	var storage_grid: Array[GridItemEntry] = [
		entry("starter-0-iron_hat", "iron_hat", 0, 0),
		entry("crafted-1", "copper_gloves", 2, 0),
		entry("boss-loot-0", "warlock_ring", 4, 0),
	]
	var item_upgrades: Dictionary[String, int] = {"crafted-0": 2, "boss-loot-0": 1}
	var boss_records: Dictionary[String, BossRecord] = {
		"warlock": BossRecord.create(5, 2, 90000, 1, "0.1.0")
	}
	return SaveData.create(
		skills,
		inventory,
		active_grid,
		storage_grid,
		AccountStats.create(2, 480.5, 17, 125000, 40, 3600000),
		item_upgrades,
		boss_records,
		1
	)


## `rich_save()` als Dokument; ein Test ändert genau einen Teil, um einen Ablehnungsfall zu bauen.
static func rich_document() -> Dictionary:
	return rich_save().to_dict()


## Das Dokument, wie es nach dem Speichern als JSON-Text und dem Laden zurückkommt: alle Zahlen sind
## `float` (Godots JSON kennt nur diesen Zahlentyp).
static func through_json(document: Dictionary) -> Variant:
	return JSON.parse_string(JSON.stringify(document, "", true, true))
