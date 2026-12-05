class_name RuneTabletGrant
extends RefCounted
## Die sichere Runentafel aus dem ersten Sieg über einen Boss (PRD Zauber, Auslöser, Runenwörter
## 6.2: der Archivar, `RuneTabletConfig.first_victory_boss_ids`), gebaut wie `SkillRuneGrant`: Wer
## den Boss besiegt hat (`highest_cleared_tier > 0`), bekommt die Tafel einmal in Taschen oder
## Lager. Dass sie gegeben wurde, steht als Eintrag `rune_tablet_from_<Boss>` in `found_item_ids`
## (kein eigenes Feld; eine Tafel aus einer Truhe zählt nicht). Passt sie nicht hinein, bleibt sie
## geschuldet und kommt beim nächsten Versuch (Laden, Boss-Kampf). Beide Resets leeren Boss-Stufen
## und Funde zusammen: Danach gibt es sie beim nächsten Sieg wieder. Reine Funktionen (Regel 5).

## Beginn des Eintrags in `found_item_ids` je Boss, dessen Tafel gegeben ist.
const SOURCE_PREFIX: String = "rune_tablet_from_"

## Der Spielstand danach (unverändert, wenn nichts abgelegt wurde).
var save_data: SaveData
## Wie viele Tafeln abgelegt wurden.
var granted_count: int = 0
## Wie viele Tafeln auf Platz warten.
var waiting_count: int = 0


## Legt jede geschuldete Tafel ab, so weit Platz ist.
static func grant(start: SaveData, game_content: GameContent) -> RuneTabletGrant:
	var result := RuneTabletGrant.new()
	result.save_data = start
	var tablet := _get_config(game_content)
	if tablet == null:
		return result
	var holdings := start.holdings
	var found := start.meta_progression.found_item_ids.duplicate()
	for boss_id in find_owed(start, game_content):
		var insertion := holdings.with_material_added(tablet.item_id, 1, game_content)
		if insertion.leftover_count > 0:
			result.waiting_count += 1
			continue
		holdings = insertion.holdings
		found.append(SOURCE_PREFIX + boss_id)
		result.granted_count += 1
	if result.granted_count > 0:
		result.save_data = start.with_holdings(holdings).with_meta_progression(
			start.meta_progression.with_found_items(found)
		)
	return result


## Die Bosse, deren Tafel dieser Spielstand noch bekommen muss: besiegt, Tafel nicht gegeben.
static func find_owed(save_data: SaveData, game_content: GameContent) -> PackedStringArray:
	var owed := PackedStringArray()
	var tablet := _get_config(game_content)
	if tablet == null:
		return owed
	for boss_id in tablet.first_victory_boss_ids:
		var record: BossRecord = save_data.boss_records.get(boss_id)
		if record == null or record.highest_cleared_tier <= 0:
			continue
		if not save_data.meta_progression.found_item_ids.has(SOURCE_PREFIX + boss_id):
			owed.append(boss_id)
	return owed


## Der Hinweis für den Spieler (abgelegt und wartend); leer, wenn nichts geschah.
func describe(game_content: GameContent) -> String:
	var tablet := _get_config(game_content)
	if tablet == null:
		return ""
	var item := game_content.get_item(tablet.item_id)
	var tablet_name := item.display_name if item != null else tablet.item_id
	var parts: PackedStringArray = []
	for _granted in granted_count:
		parts.append(tablet.granted_format.format({"name": tablet_name}))
	for _waiting in waiting_count:
		parts.append(tablet.waiting_format.format({"name": tablet_name}))
	return "\n".join(parts)


static func _get_config(game_content: GameContent) -> RuneTabletConfig:
	if game_content.runes == null or game_content.runes.words == null:
		return null
	return game_content.runes.words.tablet
