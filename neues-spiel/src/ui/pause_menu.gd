class_name PauseMenu
extends Control
## Das Pausenmenü der Echtzeit-Läufe (Boss-Kampf und Dungeon; in der Referenz: die Knöpfe
## "Aufgeben" in BossGame.ts und "Verlassen" in DungeonScreen.tsx): ein Rahmen über dem
## abgedunkelten Lauf mit den Knöpfen "Weiterspielen" und "Aufgeben". Esc schließt es wieder, wie
## "Weiterspielen". Ein Baustein für beide, keine zweite Variante.
##
## Es läuft nur, solange der Baum pausiert (`PROCESS_MODE_WHEN_PAUSED`, Regel 10), und führt nichts
## selbst aus: Es meldet den Wunsch, der Lauf pausiert, setzt fort oder gibt auf (Call down, signal
## up). Was "Aufgeben" bedeutet (Niederlage im Boss-Kampf, Ende mit Buchung im Dungeon), entscheidet
## der Lauf.
##
## „Schaden anzeigen“ (PRD Damage-Meter A7) öffnet die Auswertung des laufenden Kampfes; Esc
## schließt dann nur sie. Den Knopf zur Enzyklopädie hat sie hier nicht (er verließe den Lauf).

## Der Spieler will weiterspielen (Knopf oder Esc).
signal resume_requested
## Der Spieler gibt den Lauf auf.
signal forfeit_requested
## Der Spieler will die Regeln des Dungeons lesen (nur im Dungeon, `show_rules_button`).
signal rules_requested

## Überschrift und Knöpfe.
@export var ui_config: PauseMenuUiConfig
## Das Live-Meter des Laufs (setzt die Szene des Laufs); „Schaden anzeigen“ zeigt sein Zählwerk.
## Ohne bleibt der Knopf versteckt.
@export var damage_meter: DamageMeterPanel

@onready var _dimmer: Control = %Dimmer
@onready var _panel: TitledPanel = %Panel
@onready var _resume_button: Button = %ResumeButton
@onready var _forfeit_button: Button = %ForfeitButton
@onready var _rules_button: Button = %RulesButton
@onready var _settings_button: Button = %SettingsButton
@onready var _settings_window: SettingsWindow = %SettingsWindow
@onready var _damage_button: DamageReportButton = %DamageReportButton
@onready var _damage_report: DamageReportWindow = %DamageReportWindow


func _ready() -> void:
	_panel.title = ui_config.pause_title
	_resume_button.text = ui_config.resume_button
	_forfeit_button.text = ui_config.forfeit_button
	_resume_button.pressed.connect(resume_requested.emit)
	_forfeit_button.pressed.connect(forfeit_requested.emit)
	_rules_button.pressed.connect(rules_requested.emit)
	_settings_button.text = _settings_window.ui_config.pause_menu_button
	_settings_button.pressed.connect(_settings_window.open)


## Zeigt den Knopf für die Regeln des Dungeons (im Boss-Kampf gibt es ihn nicht) mit diesem Text.
func show_rules_button(text: String) -> void:
	_rules_button.text = text
	_rules_button.visible = true


## Der Knopf für die Regeln (zum Prüfen).
func get_rules_button() -> Button:
	return _rules_button


## Esc setzt fort, solange das Menü offen ist (und kein Fenster darüber).
func _unhandled_input(event: InputEvent) -> void:
	if (
		not visible
		or _settings_window.is_open()
		or _damage_report.is_open()
		or not event.is_action_pressed(&"ui_cancel")
	):
		return
	get_viewport().set_input_as_handled()
	resume_requested.emit()


## Zeigt das Menü; der Fokus liegt auf "Weiterspielen", damit Enter es auslöst.
func open() -> void:
	visible = true
	UiMotion.pop_in(_panel, _dimmer)
	AudioService.play(SoundEvent.Id.UI_POP)
	AudioService.set_paused_ducking(true)
	_damage_button.show_for(damage_meter)
	_resume_button.grab_focus()


func close() -> void:
	visible = false
	AudioService.play(SoundEvent.Id.UI_POP)
	AudioService.set_paused_ducking(false)
