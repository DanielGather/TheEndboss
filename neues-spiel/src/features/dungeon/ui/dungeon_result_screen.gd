class_name DungeonResultScreen
extends Control
## Der Ergebnis-Bildschirm nach einem Dungeon-Lauf (DungeonResultScreen.tsx in TheIdle): ein Rahmen
## "Geschafft!" (alle Wellen besiegt) oder "Niederlage" (Tod oder Aufgeben) über dem abgedunkelten
## Lauf mit Dauer, erreichtem Level, Kills, Schaden (neu) und der eingesammelten Beute (je Item
## Symbol, Menge und Name; neu: "Keine Beute eingesammelt.", wo die Referenz die Zeile weglässt),
## dazu "Wiederholen" (neu) und "Zurück". Unter der Beute steht einmal je Spielstand der Hinweis
## zum ersten Eisenerz (PRD_Beute_Fortschrittskette 6), in der Akzentfarbe; der Text selbst sagt,
## worum es geht.
##
## Über der Beute öffnen sich die eingesammelten Truhen nacheinander (`ChestRevealRow`, PRD 8.3);
## ein Klick oder die Leertaste öffnet alle übrigen sofort und drückt dabei keinen Knopf. Bei den
## Zahlen steht, ob ein Schatz-Goblin erlegt wurde oder entkommen ist (PRD 9), und das Gold der
## eingesammelten Gold-Kugeln (PRD Barriere/Schwarzglut/Verderben 6.5).
##
## Ein Baustein: Er zeigt das Ergebnis, das die Welt schon gebucht hat, und fasst den `GameState`
## nicht an (Namen und Symbole kommen aus dem `GameContent`, den die Welt mitgibt). Wiederholen und
## Zurück meldet er als Wunsch (Regel 10). „Schaden anzeigen“ (PRD Damage-Meter A7) öffnet die
## Auswertung des Laufs.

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
## Das Live-Meter des Laufs (setzt die Welt in ihrer Szene); „Schaden anzeigen“ zeigt sein Zählwerk.
## Ohne bleibt der Knopf versteckt.
@export var damage_meter: DamageMeterPanel

var _shown_loot: Dictionary[String, int] = {}

## Die gefundene Ausrüstung, unter der übrigen Beute.
var _gear_list: GearResultList = null

@onready var _panel: TitledPanel = %Panel
@onready var _tier_label: Label = %TierLabel
@onready var _tier_outcome_label: Label = %TierOutcomeLabel
@onready var _tier_unlocked_label: Label = %TierUnlockedLabel
@onready var _next_tier_button: Button = %NextTierButton
@onready var _duration_label: CountUpLabel = %DurationLabel
@onready var _level_label: CountUpLabel = %LevelLabel
@onready var _kills_label: CountUpLabel = %KillsLabel
@onready var _damage_label: CountUpLabel = %DamageLabel
@onready var _goblin_label: Label = %GoblinLabel
@onready var _orb_gold_label: Label = %OrbGoldLabel
@onready var _chest_row: ChestRevealRow = %ChestRow
@onready var _mastery_row: MasteryResultRow = %MasteryRow
@onready var _level_up_row: LevelUpResultRow = %LevelUpRow
@onready var _loot_heading_label: Label = %LootHeadingLabel
@onready var _loot_list: LootListView = %LootList
@onready var _no_loot_label: Label = %NoLootLabel
@onready var _loot_hint_label: Label = %LootHintLabel
@onready var _retry_button: Button = %RetryButton
@onready var _back_button: Button = %BackButton
@onready var _damage_button: DamageReportButton = %DamageReportButton


func _ready() -> void:
	_gear_list = GearResultList.new()
	_gear_list.name = "GearList"
	_gear_list.theme_type_variation = &"TightVBox"
	_loot_list.add_sibling(_gear_list)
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


## Klick oder Leertaste, während sich Truhen öffnen: alle übrigen sofort öffnen. Das Ereignis ist
## damit verbraucht, sonst würde es auch den Knopf im Fokus drücken.
func _input(event: InputEvent) -> void:
	if not visible or not _chest_row.is_revealing():
		return
	var is_click := event is InputEventMouseButton and (event as InputEventMouseButton).pressed
	if not is_click and not event.is_action_pressed(&"ui_accept"):
		return
	_chest_row.skip()
	get_viewport().set_input_as_handled()


## Die Truhen des Laufs (öffnen sich nacheinander), der Schatz-Goblin des Laufs und welche Beute
## selten war (steht oben in der Seltenheitsfarbe, PRD 9).
func show_chests_and_goblin(
	chest_log: ChestRunLog,
	chests: ChestConfig,
	goblins: TreasureGoblinStats,
	game_content: GameContent,
	rare_item_ids: Dictionary[String, bool] = {}
) -> void:
	_show_loot(_shown_loot, game_content, rare_item_ids)
	_chest_row.show_chests(chest_log, chests, game_content, ui_config.loot_entry_format)
	_goblin_label.visible = goblins.seen > 0
	_goblin_label.text = (
		ui_config.result_goblin_killed_text
		if goblins.killed > 0
		else ui_config.result_goblin_escaped_text
	)


## Die Truhen-Reihe (für Tests).
func get_chest_row() -> ChestRevealRow:
	return _chest_row


## Die Zeile zum Schatz-Goblin, die gerade zu sehen ist (leer ohne).
func get_goblin_text() -> String:
	return _goblin_label.text if _goblin_label.visible else ""


## Die Zeile zum Gold der Gold-Kugeln, die gerade zu sehen ist (leer ohne).
func get_orb_gold_text() -> String:
	return _orb_gold_label.text if _orb_gold_label.visible else ""


## Zeigt die Berichte nach der Buchung: Talentbaum, Level-up und den Einmal-Hinweis zur Beute.
func show_reports(reports: CombatRunReports) -> void:
	show_mastery(reports.mastery, reports.other_masteries)
	show_level_up(reports.level_up)
	_loot_hint_label.text = DungeonUnlockHint.join(
		PackedStringArray([reports.loot_hint, reports.unlock_hint])
	)
	_loot_hint_label.visible = not _loot_hint_label.text.is_empty()


## Zeigt, was der Lauf zum Talentbaum des Start-Zaubers (`null` = nichts zu zeigen) und zu denen
## weiterer Zauber (`others`) beigetragen hat.
func show_mastery(report: MasteryRunReport, others: Array[MasteryRunReport] = []) -> void:
	_mastery_row.show_report(report, others)


## Zeigt ein Level-up aus diesem Lauf (`null` = nichts zu zeigen).
func show_level_up(report: LevelUpReport) -> void:
	_level_up_row.show_report(report)


## Zeigt das Ergebnis. Die Beute steht in der Reihenfolge der Items im `GameContent` (stabil, egal
## in welcher Reihenfolge sie fiel); eine unbekannte ID steht mit ihrer ID da (wie `?? itemId` der
## Referenz). Der Fokus liegt auf "Wiederholen".
func show_result(result: DungeonRunResult, game_content: GameContent) -> void:
	var is_victory := result.ending == DungeonRun.Ending.COMPLETED
	_panel.title = ui_config.victory_title if is_victory else ui_config.defeat_title
	_show_numbers(result)
	_orb_gold_label.visible = result.orb_gold > 0
	_orb_gold_label.text = ui_config.result_orb_gold_format.format({"gold": str(result.orb_gold)})
	_gear_list.show_gear(result.gear, game_content, ui_config)
	_show_loot(result.loot, game_content)
	_damage_button.show_for(damage_meter)
	visible = true
	_retry_button.grab_focus()


## Dauer, Level, Kills und Schaden; sie zählen von 0 hoch (PRD UI-Überarbeitung 5.7, mit
## „Animationen reduzieren“ sofort).
func _show_numbers(result: DungeonRunResult) -> void:
	_duration_label.show_value(
		result.elapsed_seconds,
		func(seconds: float) -> String:
			return ui_config.duration_format.format(
				{"time": ElapsedTimeFormat.format_elapsed(seconds)}
			)
	)
	_level_label.show_value(
		result.level,
		func(level: float) -> String:
			return ui_config.level_format.format({"level": str(int(level))})
	)
	_kills_label.show_value(
		result.kills,
		func(kills: float) -> String:
			return ui_config.result_kills_format.format({"kills": str(int(kills))})
	)
	_damage_label.show_value(
		result.damage_dealt,
		func(damage: float) -> String:
			return ui_config.damage_format.format(
				{"damage": GermanNumberFormat.format_whole_number(damage)}
			)
	)
	for number_label: CountUpLabel in [_duration_label, _level_label, _kills_label, _damage_label]:
		number_label.replay_from_zero()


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


## Die Zeilen der gefundenen Ausrüstung, die gerade zu sehen sind.
func get_gear_texts() -> Array[String]:
	return _gear_list.get_texts()


## Die Liste der gefundenen Ausrüstung (für Tests).
func get_gear_list() -> GearResultList:
	return _gear_list


## Die Zeilen der Beute, die gerade zu sehen sind (Menge und Name).
func get_loot_texts() -> Array[String]:
	return _loot_list.get_texts()


## Der Einmal-Hinweis zur Beute, der gerade zu sehen ist (leer ohne).
func get_loot_hint() -> String:
	return _loot_hint_label.text if _loot_hint_label.visible else ""


func _show_loot(
	loot: Dictionary[String, int],
	game_content: GameContent,
	rare_item_ids: Dictionary[String, bool] = {}
) -> void:
	_shown_loot = loot
	_loot_list.show_loot(
		loot,
		game_content,
		ui_config.loot_icon_size_px,
		ui_config.loot_entry_format,
		rare_item_ids,
		game_content.loot_feedback.rare_color
	)
	_no_loot_label.visible = (
		_loot_list.get_child_count() == 0 and _gear_list.get_child_count() == 0
	)
