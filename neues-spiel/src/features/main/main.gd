class_name MainScreen
extends Control
## Die Hauptszene (`App.tsx` und `featureRegistry.ts` in TheIdle): links die Navigation mit einem
## Eintrag je eingeschaltetem Feature (`FeatureFlags`), in der Mitte das Panel des gewählten
## Features, rechts (im Debug-Build) der Item-Geber. Panels haben Schmelze,
## Schmiede, Charakter und Profil; ein Eintrag ohne Szene zeigt den Platzhalter "kommt später". In
## der Kopfzeile steht das Gesamtlevel (`TotalLevelLabel`). Dass etwas "im Hintergrund läuft", gibt
## es nicht mehr (kein Idle-Spiel), der Punkt der Referenz entfällt.
##
## Ein Feature, dessen Panel die ganze Breite braucht (Charakter), blendet die Seitenspalte aus
## (`FeatureEntry.shows_side_column`). Der Dungeon hat kein Panel: Sein Knopf öffnet die
## Dungeon-Welt (`FeatureEntry.fullscreen_scene`) im ganzen Fenster und blendet das Spiel-Layout
## aus. Der Boss hat die Boss-Auswahl als Panel; sie bittet mit `fullscreen_scene_requested` um die
## Arena des gewählten Boss (jedes Panel mit diesem Signal darf das). Eine Vollbild-Szene bittet mit
## `exit_requested` (Esc, "Zurück") um das Schließen, danach ist das Layout wieder da und das
## Feature gewählt, das es vorher war. Mit `restart_requested` ("Wiederholen") ersetzt die
## Hauptszene sie durch eine neue Instanz derselben Szene. Mit `feature_requested` ("Zu den
## Talenten", "Zum Passivbaum") schließt sie die Szene und wählt das genannte Feature.
##
## Patchnotes (PRD Patchnotes im Spiel): Ist das Spiel geladen, entscheidet `PatchNotesPlan`, ob
## nach einem Update ein Dialog mit den Neuerungen erscheint; die gesehene Version merkt ein
## `SettingsRepository` (nicht der Spielstand). Ein Klick auf die Versionsnummer in der Kopfzeile
## öffnet alle Patchnotes.
##
## UI-Größe (PRD UI-Überarbeitung 3): Die Hauptszene verdrahtet dasselbe `SettingsRepository` mit
## dem `InterfaceService` und setzt den Maßstab über den `DisplayAdapter` auf ihr Fenster, beim
## Start und bei jeder Änderung (Einstellungen hier oder im Pausenmenü eines Kampfes).
##
## Die Hauptszene startet das Spiel (Beschluss 33): Sie ist die einzige Stelle, die das echte
## `LocalFileSaveRepository` verdrahtet, und nur, wenn der `SaveService` noch kein Repository hat
## (was ein Test vorher gesetzt hat, bleibt). Danach ruft sie `GameState.start()`. Die Panels sind
## beim `_ready()` der Hauptszene schon bereit (Kinder zuerst) und füllen sich über die Signale des
## Ladens (Beschluss 35). Solange das Spiel nicht läuft, ist nur der Ladefehler-Dialog zu sehen:
## Es läuft kein Spiel, und nichts wird gespeichert (Beschluss 29).

## Vorgabe für `settings_repository` aller Hauptszenen. Ein Test setzt hier eine Fälschung, damit
## keine Hauptszene die echten Einstellungen berührt (wie beim `SaveService`); null im Spiel.
static var default_settings_repository: SettingsRepository = null
## Vorgabe für `changelog_source` aller Hauptszenen (null im Spiel).
static var default_changelog_source: ChangelogSource = null
## Vorgabe für `display_adapter` aller Hauptszenen. Ein Test setzt hier eine Fälschung, damit keine
## Hauptszene den Maßstab (UI-Größe) des Testlaufs ändert; null im Spiel.
static var default_display_adapter: DisplayAdapter = null

## Die Navigation: Beschriftung und Panel je Feature.
@export var registry: FeatureRegistry
## Der Platzhalter für ein Feature ohne Panel.
@export var placeholder_scene: PackedScene
## Der Text des Knopfes unten rechts, der die Patchnotes öffnet.
@export var patch_notes_ui_config: PatchNotesUiConfig
## Beschriftung des Knopfes unten links, der das Spiel schließt.
@export var quit_button_text: String = "Beenden"
## Größe des Fensters nach dem Zurückschalten aus dem Vollbild.
@export var display_config: DisplayConfig
## Schaltet zwischen Vollbild und Fenster um (F11, Alt+Enter). null = der Adapter für das echte
## Fenster; ein Test setzt eine Fälschung.
var display_adapter: DisplayAdapter = null
## Wo die gesehene Version steht. null = `default_settings_repository`, sonst die Datei unter
## `user://`; ein Test setzt eine Fälschung.
var settings_repository: SettingsRepository = null
## Woher der Text der Patchnotes kommt. null = `default_changelog_source`, sonst `CHANGELOG.md`.
var changelog_source: ChangelogSource = null

var _panels_by_feature: Dictionary[FeatureFlags.Feature, Control] = {}
var _nav_buttons_by_feature: Dictionary[FeatureFlags.Feature, Button] = {}
var _open_fullscreen_scene: FullscreenFeature = null
## Die Szene, aus der die offene Vollbild-Szene entstand (für "Wiederholen": eine neue Instanz
## derselben Szene).
var _open_fullscreen_packed_scene: PackedScene = null
var _changelog: Changelog = null
var _has_checked_patch_notes: bool = false
## Das Ambiente des offenen Panels: Es kommt zurück, wenn eine Vollbild-Szene schließt.
var _panel_ambience_scene: AmbienceScene.Id = AmbienceScene.Id.NONE
var _version_to_remember_after_ok: String = ""

@onready var _game_layout: Control = %GameLayout
@onready var _navigation: VBoxContainer = %Navigation
@onready var _panel_host: VBoxContainer = %PanelHost
@onready var _side_column: ScrollContainer = %SideColumn
@onready var _load_failure_dialog: LoadFailureDialog = %LoadFailureDialog
@onready var _version_label: Label = %VersionLabel
@onready var _patch_notes_dialog: PatchNotesDialog = %PatchNotesDialog
@onready var _patch_notes_button: Button = %PatchNotesButton
@onready var _quit_button: Button = %QuitButton
@onready var _settings_button: Button = %SettingsButton
@onready var _settings_window: SettingsWindow = %SettingsWindow


func _ready() -> void:
	if display_adapter == null:
		display_adapter = (
			default_display_adapter
			if default_display_adapter != null
			else DisplayAdapter.new(display_config)
		)
	_version_label.text = "v%s" % BuildInfoAdapter.get_version()
	_version_label.gui_input.connect(_on_version_label_gui_input)
	_patch_notes_button.text = patch_notes_ui_config.open_button
	_patch_notes_button.pressed.connect(_show_all_patch_notes)
	_quit_button.text = quit_button_text
	_quit_button.pressed.connect(_on_quit_chosen)
	_setup_patch_notes()
	_settings_button.text = _settings_window.ui_config.open_button
	_settings_button.pressed.connect(_settings_window.open)
	AudioService.use_settings_repository(settings_repository)
	InterfaceService.use_settings_repository(settings_repository)
	InterfaceService.settings_changed.connect(_on_interface_settings_changed)
	_apply_ui_scale()
	InventoryWindowManager.settings_repository = settings_repository
	_build_navigation()
	_load_failure_dialog.quit_chosen.connect(_on_quit_chosen)
	GameState.load_state_changed.connect(_on_load_state_changed)

	if not SaveService.has_repository():
		SaveService.setup(LocalFileSaveRepository.new())
	GameState.start()
	_update_for_load_state()
	_check_patch_notes()


## Ein Navigationsknopf je eingeschaltetem Feature, dazu ein Panel, außer der Eintrag öffnet eine
## Vollbild-Szene (dann ein Knopf, der sie öffnet, ohne umzuschalten); das erste Panel ist gewählt.
func _build_navigation() -> void:
	var feature_flags := GameState.game_content.feature_flags
	var button_group := ButtonGroup.new()
	var first_panel_button: Button = null
	var first_panel_feature := FeatureFlags.Feature.SMELTING
	for entry in registry.get_enabled_entries(feature_flags):
		var nav_button := Button.new()
		nav_button.text = entry.label
		nav_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		nav_button.theme_type_variation = &"NavButton"
		_navigation.add_child(nav_button)
		nav_button.pressed.connect(AudioService.play.bind(entry.select_sound))

		if entry.opens_fullscreen_scene():
			nav_button.pressed.connect(_open_fullscreen.bind(entry.fullscreen_scene))
			continue

		_panels_by_feature[entry.feature] = _add_panel(entry)
		_nav_buttons_by_feature[entry.feature] = nav_button
		nav_button.toggle_mode = true
		nav_button.button_group = button_group
		nav_button.pressed.connect(_show_feature.bind(entry.feature))
		if first_panel_button == null:
			first_panel_button = nav_button
			first_panel_feature = entry.feature

	if first_panel_button != null:
		first_panel_button.set_pressed_no_signal(true)
		_show_feature(first_panel_feature)


## Das Panel des Features (oder der Platzhalter), zunächst unsichtbar.
func _add_panel(entry: FeatureEntry) -> Control:
	var panel: Control
	if entry.is_built():
		panel = entry.panel_scene.instantiate() as Control
	else:
		var placeholder := placeholder_scene.instantiate() as PlaceholderPanel
		placeholder.show_feature(entry.label)
		panel = placeholder
	panel.visible = false
	_panel_host.add_child(panel)
	if panel.has_signal(&"fullscreen_scene_requested"):
		panel.connect(&"fullscreen_scene_requested", _open_fullscreen)
	return panel


func _show_feature(feature: FeatureFlags.Feature) -> void:
	for panel_feature in _panels_by_feature:
		_panels_by_feature[panel_feature].visible = panel_feature == feature
	var entry := registry.get_entry(feature)
	_side_column.visible = entry.shows_side_column
	_panel_ambience_scene = entry.ambience_scene
	AudioService.set_ambience(_panel_ambience_scene)


## Öffnet diese Vollbild-Szene (Arena, Dungeon) und blendet das Spiel-Layout aus; ein Neustart
## (`is_restart`) sagt es der neuen Instanz (`opened_as_restart`). Eine schon offene Szene bleibt
## die einzige. Die Wünsche der Szene gelten nur ihr selbst (`bind`): Eine Szene, die schon ersetzt
## oder geschlossen ist, aber im selben Bild noch einmal fragt, trifft ihre Nachfolgerin nicht.
func _open_fullscreen(packed_scene: PackedScene, is_restart: bool = false) -> void:
	if _open_fullscreen_scene != null:
		return
	var fullscreen_scene := packed_scene.instantiate() as FullscreenFeature
	assert(
		fullscreen_scene != null, "Die Registry prüft: fullscreen_scene ist ein FullscreenFeature"
	)
	fullscreen_scene.opened_as_restart = is_restart
	fullscreen_scene.exit_requested.connect(_close_fullscreen_scene.bind(fullscreen_scene))
	fullscreen_scene.restart_requested.connect(_restart_fullscreen_scene.bind(fullscreen_scene))
	fullscreen_scene.feature_requested.connect(_leave_fullscreen_for_feature.bind(fullscreen_scene))
	_open_fullscreen_scene = fullscreen_scene
	_open_fullscreen_packed_scene = packed_scene
	add_child(fullscreen_scene)
	if fullscreen_scene.ambience_scene != AmbienceScene.Id.NONE:
		AudioService.set_ambience(fullscreen_scene.ambience_scene)
	_update_for_load_state()


## Schließt diese Vollbild-Szene, wenn sie die offene ist, und zeigt das Spiel-Layout wieder.
## `remove_child` zuerst: Die Szene bittet aus ihrer eigenen Eingabe um das Schließen, `queue_free`
## löscht erst am Ende des Bildes.
func _close_fullscreen_scene(closing_scene: FullscreenFeature) -> void:
	if closing_scene != _open_fullscreen_scene:
		return
	_open_fullscreen_scene = null
	remove_child(closing_scene)
	closing_scene.queue_free()
	AudioService.set_ambience(_panel_ambience_scene)
	_update_for_load_state()


## Schließt die Vollbild-Szene und zeigt dieses Feature (wie ein Klick auf seinen Navigationsknopf).
## Ist das Feature selbst ein Vollbild (der Passivbaum), öffnet es dieses. Ohne Knopf (abgeschaltet)
## bleibt das Feature, das vorher gewählt war.
func _leave_fullscreen_for_feature(
	feature: FeatureFlags.Feature, closing_scene: FullscreenFeature
) -> void:
	_close_fullscreen_scene(closing_scene)
	var entry := registry.get_entry(feature)
	if entry != null and entry.opens_fullscreen_scene():
		if GameState.game_content.feature_flags.is_enabled(feature):
			_open_fullscreen(entry.fullscreen_scene)
		return
	var nav_button: Button = _nav_buttons_by_feature.get(feature)
	if nav_button == null:
		return
	nav_button.button_pressed = true
	_show_feature(feature)


## "Wiederholen": Die offene Szene wird durch eine neue Instanz derselben Szene ersetzt (die Arena
## beginnt einen frischen Kampf, gegen denselben Boss). Das Layout bleibt dabei ausgeblendet.
func _restart_fullscreen_scene(restarting_scene: FullscreenFeature) -> void:
	if restarting_scene != _open_fullscreen_scene:
		return
	var packed_scene := _open_fullscreen_packed_scene
	_close_fullscreen_scene(restarting_scene)
	_open_fullscreen(packed_scene, true)


## F11 und Alt+Enter (Action `toggle_fullscreen`) schalten zwischen Vollbild und Fenster um.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		display_adapter.toggle_fullscreen()
		get_viewport().set_input_as_handled()


## Das Spiel ist nur zu sehen, solange es läuft und keine Vollbild-Szene offen ist; bei einem
## Ladefehler steht allein der Dialog da (er zeigt sich selbst).
func _update_for_load_state() -> void:
	_game_layout.visible = GameState.has_game() and _open_fullscreen_scene == null


func _on_load_state_changed(_new_state: int) -> void:
	_update_for_load_state()
	_check_patch_notes()


## Liest die Patchnotes und verdrahtet den Dialog.
func _setup_patch_notes() -> void:
	if settings_repository == null:
		settings_repository = (
			default_settings_repository
			if default_settings_repository != null
			else LocalSettingsRepository.new()
		)
	if changelog_source == null:
		changelog_source = (
			default_changelog_source
			if default_changelog_source != null
			else FileChangelogSource.new()
		)
	_changelog = Changelog.parse(changelog_source.load_text())
	_patch_notes_dialog.closed.connect(_on_patch_notes_closed)


## Nach dem Laden des Spiels, einmal: Der Plan entscheidet, ob der Dialog "Neu in Version X"
## erscheint und welche Version zu merken ist. Ohne Dialog wird sofort gemerkt, mit Dialog nach
## "OK".
## Bei einem Ladefehler wartet die Prüfung, bis das Spiel läuft.
func _check_patch_notes() -> void:
	if _has_checked_patch_notes or not GameState.has_game():
		return
	_has_checked_patch_notes = true
	var current_version := BuildInfoAdapter.get_version()
	var plan := PatchNotesPlan.plan_patch_notes(
		_changelog, settings_repository.load_last_seen_version(), current_version
	)
	if plan.should_show:
		_version_to_remember_after_ok = plan.version_to_remember
		_patch_notes_dialog.show_update(plan.entries, current_version)
	elif not plan.version_to_remember.is_empty():
		_remember_version(plan.version_to_remember)


func _on_patch_notes_closed() -> void:
	if _version_to_remember_after_ok.is_empty():
		return
	_remember_version(_version_to_remember_after_ok)
	_version_to_remember_after_ok = ""


func _remember_version(version: String) -> void:
	var outcome := settings_repository.save_last_seen_version(version)
	if not outcome.is_ok:
		push_error("%s: Version %s nicht gemerkt. %s" % [outcome.code, version, outcome.message])


## Ein Linksklick auf die Versionsnummer zeigt alle Patchnotes.
func _on_version_label_gui_input(event: InputEvent) -> void:
	var mouse_event := event as InputEventMouseButton
	if (
		mouse_event == null
		or not mouse_event.pressed
		or mouse_event.button_index != MOUSE_BUTTON_LEFT
	):
		return
	_show_all_patch_notes()


func _show_all_patch_notes() -> void:
	_patch_notes_dialog.show_all(_changelog.get_entries())


## Setzt den Maßstab der UI-Größe auf das Fenster (beim Start und bei jeder Änderung, auch aus dem
## Pausenmenü eines Kampfes).
func _apply_ui_scale() -> void:
	display_adapter.apply_content_scale(get_window(), InterfaceService.get_content_scale())


func _on_interface_settings_changed(_settings: UiSettings) -> void:
	_apply_ui_scale()


## Beendet das Spiel. Gespeichert ist schon: Jede Aktion schreibt den Stand sofort (`SaveService`).
func _on_quit_chosen() -> void:
	get_tree().quit()
