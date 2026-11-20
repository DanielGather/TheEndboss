class_name DungeonResultScreen
extends Control
## Der Ergebnis-Bildschirm nach einem Dungeon-Lauf (DungeonResultScreen.tsx in TheIdle): ein Rahmen
## "Geschafft!" (alle Wellen besiegt) oder "Niederlage" (Tod oder Aufgeben) über dem abgedunkelten
## Lauf mit Dauer, erreichtem Level, Kills, Schaden (neu) und der eingesammelten Beute (je Item
## Symbol, Menge und Name; neu: "Keine Beute eingesammelt.", wo die Referenz die Zeile weglässt),
## dazu "Wiederholen" (neu) und "Zurück".
##
## Ein Baustein: Er zeigt das Ergebnis, das die Welt schon gebucht hat, und fasst den `GameState`
## nicht an (Namen und Symbole kommen aus dem `GameContent`, den die Welt mitgibt). Wiederholen und
## Zurück meldet er als Wunsch (Regel 10).

## Der Spieler will einen neuen Lauf.
signal retry_requested
## Der Spieler will die nächste Stufe spielen.
signal next_tier_requested
## Der Spieler will zurück zur Hauptszene.
signal back_requested
## Der Spieler will zum Talente-Screen (nach einem neuen Rang).
signal talents_requested
## „Zum Passivbaum“ (der Charakter ist aufgestiegen).
signal passive_tree_requested

## Überschriften, Zeilen und Knöpfe.
@export var ui_config: DungeonUiConfig
## Die Szene des Symbols eines Items.
@export var item_icon_scene: PackedScene

@onready var _panel: TitledPanel = %Panel
@onready var _tier_label: Label = %TierLabel
@onready var _tier_outcome_label: Label = %TierOutcomeLabel
@onready var _tier_unlocked_label: Label = %TierUnlockedLabel
@onready var _next_tier_button: Button = %NextTierButton
@onready var _duration_label: Label = %DurationLabel
@onready var _level_label: Label = %LevelLabel
@onready var _kills_label: Label = %KillsLabel
@onready var _damage_label: Label = %DamageLabel
@onready var _mastery_row: MasteryResultRow = %MasteryRow
@onready var _level_up_row: LevelUpResultRow = %LevelUpRow
@onready var _loot_heading_label: Label = %LootHeadingLabel
@onready var _loot_list: VBoxContainer = %LootList
@onready var _no_loot_label: Label = %NoLootLabel
@onready var _retry_button: Button = %RetryButton
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_loot_heading_label.text = ui_config.loot_heading
	_no_loot_label.text = ui_config.no_loot_text
	_retry_button.text = ui_config.retry_button
	_back_button.text = ui_config.back_button
	_next_tier_button.text = ui_config.next_tier_button
	_next_tier_button.pressed.connect(next_tier_requested.emit)
	_retry_button.pressed.connect(retry_requested.emit)
	_back_button.pressed.connect(back_requested.emit)
	_mastery_row.talents_requested.connect(talents_requested.emit)
	_level_up_row.passive_tree_requested.connect(passive_tree_requested.emit)


## Zeigt die Berichte nach der Buchung: Talentbaum und Level-up.
func show_reports(reports: CombatRunReports) -> void:
	show_mastery(reports.mastery)
	show_level_up(reports.level_up)


## Zeigt, was der Lauf zum Talentbaum des Feuerballs beigetragen hat (`null` = nichts zu zeigen).
func show_mastery(report: MasteryRunReport) -> void:
	_mastery_row.show_report(report)


## Zeigt ein Level-up aus diesem Lauf (`null` = nichts zu zeigen).
func show_level_up(report: LevelUpReport) -> void:
	_level_up_row.show_report(report)


## Zeigt das Ergebnis. Die Beute steht in der Reihenfolge der Items im `GameContent` (stabil, egal
## in welcher Reihenfolge sie fiel); eine unbekannte ID steht mit ihrer ID da (wie `?? itemId` der
## Referenz). Der Fokus liegt auf "Wiederholen".
func show_result(result: DungeonRunResult, game_content: GameContent) -> void:
	var is_victory := result.ending == DungeonRun.Ending.COMPLETED
	_panel.title = ui_config.victory_title if is_victory else ui_config.defeat_title
	_duration_label.text = ui_config.duration_format.format(
		{"time": ElapsedTimeFormat.format_elapsed(result.elapsed_seconds)}
	)
	_level_label.text = ui_config.level_format.format({"level": str(result.level)})
	_kills_label.text = ui_config.result_kills_format.format({"kills": str(result.kills)})
	_damage_label.text = ui_config.damage_format.format(
		{"damage": GermanNumberFormat.format_whole_number(result.damage_dealt)}
	)
	_show_loot(result.loot, game_content)
	visible = true
	_retry_button.grab_focus()


## Stufe und Ausgang (PRD_Dungeon_Skalierung 14.4): ob sie geschafft ist, welche Stufe dadurch neu
## frei wurde (`newly_unlocked_tier`, 0 = keine) und ob "Nächste Stufe" möglich ist (`next_tier`
## ist wählbar). Der Fokus liegt dann auf "Nächste Stufe".
func show_tier_outcome(
	dungeon_name: String, tier: int, is_cleared: bool, newly_unlocked_tier: int, can_play_next: bool
) -> void:
	_tier_label.text = ui_config.result_tier_format.format(
		{"dungeon": dungeon_name, "tier": str(tier)}
	)
	_tier_outcome_label.text = (
		ui_config.tier_cleared_text if is_cleared else ui_config.tier_failed_text
	)
	_tier_unlocked_label.visible = newly_unlocked_tier > 0
	_tier_unlocked_label.text = ui_config.tier_unlocked_result_format.format(
		{"tier": str(newly_unlocked_tier)}
	)
	_next_tier_button.visible = can_play_next
	if can_play_next:
		_next_tier_button.grab_focus()


## Die Zeilen der Beute, die gerade zu sehen sind (Menge und Name).
func get_loot_texts() -> Array[String]:
	var texts: Array[String] = []
	for row in _loot_list.get_children():
		texts.append((row.get_node("Label") as Label).text)
	return texts


func _show_loot(loot: Dictionary[String, int], game_content: GameContent) -> void:
	for row in _loot_list.get_children():
		_loot_list.remove_child(row)
		row.free()
	for item_id in _sort_by_content(loot, game_content):
		var quantity := loot[item_id]
		if quantity <= 0:
			continue
		_add_loot_row(item_id, quantity, game_content.get_item(item_id))
	_no_loot_label.visible = _loot_list.get_child_count() == 0


func _sort_by_content(loot: Dictionary[String, int], game_content: GameContent) -> Array[String]:
	var sorted_ids: Array[String] = []
	for item in game_content.items:
		if loot.has(item.id):
			sorted_ids.append(item.id)
	for item_id in loot:
		if not sorted_ids.has(item_id):
			sorted_ids.append(item_id)
	return sorted_ids


## Eine Zeile: erst eingehängt, dann gefüllt (das Symbol braucht seine Kinder, Abschnitt 21).
func _add_loot_row(item_id: String, quantity: int, item: ItemDef) -> void:
	var row := HBoxContainer.new()
	_loot_list.add_child(row)
	if item != null:
		var icon := item_icon_scene.instantiate() as ItemIcon
		icon.icon_size_px = ui_config.loot_icon_size_px
		row.add_child(icon)
		icon.show_item(item)
	var label := Label.new()
	label.name = "Label"
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.text = ui_config.loot_entry_format.format(
		{"quantity": str(quantity), "name": item.display_name if item != null else item_id}
	)
	row.add_child(label)
