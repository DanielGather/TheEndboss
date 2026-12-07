class_name BossResultScreen
extends Control
## Der Ergebnis-Bildschirm nach einem Boss-Kampf (die Phase `result` in BossArenaScreen.tsx und das
## Panel "Sieg!" oder "Niederlage" in TheIdle): ein Rahmen über dem abgedunkelten Kampf mit der
## Überschrift, einem Satz, nach einem Sieg der Beute-Auswahl (`BossLootChoice`) und den Knöpfen
## "Wiederholen" (neu: ein neuer Kampf) und "Zurück". Die Referenz hat nur "Zurück".
##
## Er ist wie die Panels der einzige Teil, der den `GameState` anfasst (Beschluss 35): Die Wahl
## eines Items holt es mit `GameState.claim_boss_loot` ab, das Ergebnis geht an den Zustand der
## Auswahl (`BossLootOffer`: Erfolg `CLAIMED`, ein Fehlschlag lässt die Auswahl offen, z. B. bei
## vollem Lager mit der Meldung der Domain). Das Angebot zieht die Arena (sie hat den Zufall) und
## gibt es mit; den Kampf bucht ebenfalls sie, der Bildschirm zeigt nur an und holt die Beute ab.
##
## Unter der Auswahl steht das Material des Siegs (schon gebucht, `show_material`) und einmal je
## Spielstand der Hinweis zum ersten Eisenerz (PRD_Beute_Fortschrittskette 4.5 und 6). Ein
## gefundenes Unikat bekommt über der Auswahl seinen eigenen Moment (`UniqueFindMoment`, PRD
## Boss-Ressourcen und Unikate 5.5).
##
## Wiederholen und Zurück führt er nicht selbst aus, er meldet den Wunsch (Regel 10: Call down,
## signal up). Wer den Bildschirm verlässt, verliert eine noch nicht abgeholte Auswahl.
##
## „Schaden anzeigen“ (PRD Damage-Meter A7) öffnet die Auswertung des Kampfes; ihr Knopf zur
## Enzyklopädie (verlässt die Arena) fehlt, solange eine Auswahl offen ist.

## Der Spieler will einen neuen Kampf.
signal retry_requested
## Der Spieler will zurück zur Hauptszene.
signal back_requested
## Der Spieler will zum Talente-Screen (nach einem neuen Rang).
signal talents_requested
## „Zum Passivbaum“ (der Charakter ist aufgestiegen).
signal passive_tree_requested

## Überschriften, Texte und Knöpfe.
@export var ui_config: BossEncounterUiConfig
## Das Live-Meter des Kampfes (setzt die Arena in ihrer Szene); „Schaden anzeigen“ zeigt sein
## Zählwerk. Ohne bleibt der Knopf versteckt.
@export var damage_meter: DamageMeterPanel

## Gegen wen der Kampf lief (die Beute gehört ihm); leer nach einer Niederlage.
var _boss_id: String = ""
## Die Auswahl nach einem Sieg; `null` ohne Sieg oder wenn nichts fallen kann.
var _offer: BossLootOffer = null

## Neu freigeschaltete Dungeons aus `show_reports` (stehen unter dem Hinweis zur Beute).
var _unlock_hint: String = ""

@onready var _panel: TitledPanel = %Panel
@onready var _message_label: Label = %MessageLabel
@onready var _loot_choice: BossLootChoice = %LootChoice
@onready var _unique_find: UniqueFindMoment = %UniqueFind
@onready var _material_heading_label: Label = %MaterialHeadingLabel
@onready var _material_list: LootListView = %MaterialList
@onready var _loot_hint_label: Label = %LootHintLabel
@onready var _mastery_row: MasteryResultRow = %MasteryRow
@onready var _level_up_row: LevelUpResultRow = %LevelUpRow
@onready var _retry_button: Button = %RetryButton
@onready var _back_button: Button = %BackButton
@onready var _damage_button: DamageReportButton = %DamageReportButton
@onready var _damage_report: DamageReportWindow = %DamageReportWindow


func _ready() -> void:
	_retry_button.text = ui_config.retry_button
	_back_button.text = ui_config.back_button
	_material_heading_label.text = ui_config.material_heading
	_retry_button.pressed.connect(_on_retry_pressed)
	_back_button.pressed.connect(_on_back_pressed)
	_loot_choice.item_chosen.connect(_on_item_chosen)
	_mastery_row.talents_requested.connect(talents_requested.emit)
	_level_up_row.passive_tree_requested.connect(passive_tree_requested.emit)


## Zeigt die Berichte nach der Buchung: Talentbaum und Level-up.
func show_reports(reports: CombatRunReports) -> void:
	show_mastery(reports.mastery)
	show_level_up(reports.level_up)
	_unlock_hint = reports.unlock_hint
	_loot_hint_label.text = _unlock_hint
	_loot_hint_label.visible = not _unlock_hint.is_empty()


## Zeigt, was der Kampf zum Talentbaum des Feuerballs beigetragen hat (`null` = nichts zu zeigen).
func show_mastery(report: MasteryRunReport) -> void:
	_mastery_row.show_report(report)


## Zeigt ein Level-up aus diesem Kampf (`null` = nichts zu zeigen).
func show_level_up(report: LevelUpReport) -> void:
	_level_up_row.show_report(report)


## Zeigt den Sieg. `loot_offer` ist die gezogene Auswahl (`null`, wenn nichts fallen kann: dann gibt
## es nichts zu wählen).
func show_victory(boss_id: String, loot_offer: BossLootOffer) -> void:
	_boss_id = boss_id
	_offer = loot_offer
	_unique_find.show_finds([] as Array[GearDrop], GameState.game_content)
	_panel.title = ui_config.victory_title
	_message_label.text = ui_config.victory_format % _get_boss_name(boss_id)
	_show_screen()


## Zeigt den Sieg mit seiner ganzen Beute (`BossRunBooking.book_victory_loot`): Auswahl, Material
## mit Hinweis und den Fund eines Unikats (wartet es im vollen Lager, sagt der Moment das).
func show_victory_loot(boss_id: String, victory_loot: BossVictoryLoot) -> void:
	show_victory(boss_id, victory_loot.offer)
	show_material(victory_loot.material, victory_loot.loot_hint)
	var waiting: Array[GearDrop] = []
	var pending := GameState.get_meta_progression().gear.pending
	for drop in victory_loot.unique_drops:
		if pending.has(drop):
			waiting.append(drop)
	_unique_find.show_finds(victory_loot.unique_drops, GameState.game_content, waiting)


## Zeigt das Material des Siegs (schon gebucht) und den Einmal-Hinweis zur Beute (leer = keiner).
## Ohne Material bleibt der Abschnitt weg.
func show_material(material: Dictionary[String, int], loot_hint: String) -> void:
	_material_heading_label.visible = not material.is_empty()
	_material_list.show_loot(
		material,
		GameState.game_content,
		ui_config.material_icon_size_px,
		ui_config.material_entry_format
	)
	_loot_hint_label.text = DungeonUnlockHint.join(PackedStringArray([loot_hint, _unlock_hint]))
	_loot_hint_label.visible = not _loot_hint_label.text.is_empty()


## Die Zeilen des Materials, die gerade zu sehen sind (Menge und Name).
func get_material_texts() -> Array[String]:
	return _material_list.get_texts()


## Der Einmal-Hinweis zur Beute, der gerade zu sehen ist (leer ohne).
func get_loot_hint() -> String:
	return _loot_hint_label.text if _loot_hint_label.visible else ""


## Zeigt die Niederlage: keine Beute.
func show_defeat() -> void:
	_boss_id = ""
	_offer = null
	_unique_find.show_finds([] as Array[GearDrop], GameState.game_content)
	show_material({} as Dictionary[String, int], "")
	_panel.title = ui_config.defeat_title
	_message_label.text = ui_config.defeat_text
	_show_screen()


## Die Auswahl, die gerade gezeigt wird (`null` ohne).
func get_offer() -> BossLootOffer:
	return _offer


## Der Name des Boss aus den Inhalten; eine unbekannte ID (nur ein Fehler der Daten) zeigt die ID.
func _get_boss_name(boss_id: String) -> String:
	var encounter := GameState.game_content.get_boss_encounter(boss_id)
	return boss_id if encounter == null else encounter.display_name


func _show_screen() -> void:
	_damage_button.show_for(damage_meter)
	visible = true
	_refresh_choice()


func _refresh_choice() -> void:
	_damage_report.shows_encyclopedia = (
		_offer == null or _offer.get_phase() == BossLootOffer.Phase.CLAIMED
	)
	_loot_choice.visible = _offer != null
	if _offer != null:
		_loot_choice.show_offer(_offer, GameState.game_content)


## Die Wahl: Die Auswahl sperrt sich (`begin_claim`), das Item kommt ins Lager (eine Aktion des
## `GameState`, die der `SaveService` speichert), das Ergebnis geht an die Auswahl. Ein volles Lager
## ist ein gewöhnlicher Fall und wird nur gezeigt; jeder andere Fehlschlag (unbekannter Boss, Item
## nicht in der Beute, kein Spielstand) kann nur ein Fehler der Daten oder des Codes sein und wird
## mit Code und IDs geloggt (nie Spielstandinhalte).
func _on_item_chosen(item_id: String) -> void:
	if _offer == null or not _offer.begin_claim(item_id):
		return

	var claim_outcome := GameState.claim_boss_loot(
		_boss_id, item_id, _offer.get_quality_of(item_id), _offer.get_gear(item_id)
	)
	_offer.finish_claim(claim_outcome)
	if not claim_outcome.is_ok and claim_outcome.code != ErrorCodes.BOSS_LOOT_NO_STORAGE_SPACE:
		push_error(
			(
				"%s: Beute abholen gescheitert (Boss %s, Item %s). %s"
				% [claim_outcome.code, _boss_id, item_id, claim_outcome.message]
			)
		)
	_refresh_choice()


func _on_retry_pressed() -> void:
	retry_requested.emit()


func _on_back_pressed() -> void:
	back_requested.emit()
