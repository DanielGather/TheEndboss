class_name SkillRuneGrant
extends RefCounted
## Fertigkeits-Runen aus dem ersten Boss-Sieg (PRD Kettenblitz/Pulsschlag 5.3): Wer den Boss einer
## Fertigkeits-Rune besiegt hat (`SkillRuneDef.first_victory_boss_id`, `highest_cleared_tier > 0`),
## bekommt sie einmal in Taschen oder Lager wie andere Runen.
##
## Ein eigenes Spielstand-Feld braucht es nicht: Die Rune ist geschuldet, solange der Boss besiegt
## ist und sie weder gefunden wurde (`found_item_ids`, auch jede Rune im Besitz) noch in einem Stab
## steckt. Passt sie nicht hinein, bleibt sie geschuldet und kommt beim nächsten Versuch (Laden,
## Boss-Kampf); so kommt sie nie doppelt und geht nie verloren. Beide Resets leeren Stufen, Funde
## und Stäbe zusammen: Danach gibt es die Rune beim nächsten Sieg wieder. Reine Funktionen (Regel
## 5).

## Der Spielstand danach (unverändert, wenn nichts abgelegt wurde).
var save_data: SaveData
## Die Namen der abgelegten Runen.
var granted_names: Array[String] = []
## Die Namen der geschuldeten Runen, für die kein Platz war.
var waiting_names: Array[String] = []


## Legt jede geschuldete Fertigkeits-Rune ab, so weit Platz ist.
static func grant(start: SaveData, game_content: GameContent) -> SkillRuneGrant:
	var result := SkillRuneGrant.new()
	result.save_data = start
	var holdings := start.holdings
	for rune in find_owed(start, game_content):
		var insertion := holdings.with_material_added(
			RuneItemDef.skill_item_id(rune.id), 1, game_content
		)
		if insertion.leftover_count > 0:
			result.waiting_names.append(rune.display_name)
			continue
		holdings = insertion.holdings
		result.granted_names.append(rune.display_name)
	if not result.granted_names.is_empty():
		result.save_data = start.with_holdings(holdings)
	return result


## Die Fertigkeits-Runen, die dieser Spielstand bekommen muss: Boss besiegt, Rune weder gefunden
## noch im Besitz noch in einem Stab.
static func find_owed(save_data: SaveData, game_content: GameContent) -> Array[SkillRuneDef]:
	var owed: Array[SkillRuneDef] = []
	if game_content.runes == null:
		return owed
	var socketed: Dictionary[StringName, bool] = {}
	var staff_runes := save_data.meta_progression.staff_runes
	for instance_id in staff_runes.sets:
		socketed[staff_runes.sets[instance_id].skill_rune_id] = true
	for rune in game_content.runes.skill_runes:
		if rune.first_victory_boss_id.is_empty() or socketed.has(rune.id):
			continue
		var record: BossRecord = save_data.boss_records.get(rune.first_victory_boss_id)
		if record == null or record.highest_cleared_tier <= 0:
			continue
		var item_id := RuneItemDef.skill_item_id(rune.id)
		var is_found := save_data.meta_progression.found_item_ids.has(item_id)
		if is_found or save_data.holdings.count_of(item_id) > 0:
			continue
		owed.append(rune)
	return owed


## Der Hinweis für den Spieler (abgelegt und wartend); leer, wenn nichts geschah.
func describe(ui: RuneUiConfig) -> String:
	var parts: PackedStringArray = []
	for rune_name in granted_names:
		parts.append(ui.skill_rune_granted_format.format({"name": rune_name}))
	for rune_name in waiting_names:
		parts.append(ui.skill_rune_waiting_format.format({"name": rune_name}))
	return "\n".join(parts)
