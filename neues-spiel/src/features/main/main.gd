class_name MainScreen
extends Control
## Die Hauptszene (`App.tsx` und `featureRegistry.ts` in TheIdle): links die Seitenleiste (PRD
## UI-Überarbeitung, Etappe 4) mit Titel, Gesamtlevel (`TotalLevelLabel`) und Version, darunter
## die Navigation in Gruppen (`FeatureEntry.nav_group`, Überschriften in der
## `NavigationUiConfig`) mit einem Eintrag je eingeschaltetem Feature (`FeatureFlags`) und
## seinem Symbol, unten Einstellungen, Patchnotes und Beenden. Rechts daneben das Panel des
## gewählten Features; ein Eintrag ohne Szene zeigt den Platzhalter "kommt später". Ein Marker
## gleitet zum gewählten Eintrag (`SideNavigation`), ein neues Panel blendet weich ein
## (`UiMotion.fade_slide_in`). Dass etwas "im Hintergrund läuft", gibt es nicht mehr (kein
## Idle-Spiel), der Punkt der Referenz entfällt.
##
## Im Debug-Build liegen Item-Geber und Balancing-Fenster in einer Schublade rechts, die beim Start
## zu ist; F2 (Action `toggle_debug_drawer`) klappt sie auf und zu.
##
## Der Dungeon hat kein Panel: Sein Knopf öffnet die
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
## `SettingsRepository` (nicht der Spielstand). Ein Klick auf die Versionsnummer in der
## Seitenleiste öffnet alle Patchnotes.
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
## Der Text des Knopfes in der Seitenleiste, der die Patchnotes öffnet.
@export var patch_notes_ui_config: PatchNotesUiConfig
## Beschriftung des Knopfes ganz unten in der Seitenleiste, der das Spiel schließt.
@export var quit_button_text: String = "Beenden"
## Gruppenüberschriften, Symbole der Fußleiste und Breite der Seitenleiste.
@export var navigation_ui_config: NavigationUiConfig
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
## Alle Navigationsknöpfe, auch die einer Vollbild-Szene (für Sperre und Hinweis-Punkt).
var _entry_buttons: Dictionary[FeatureFlags.Feature, Button] = {}
var _open_fullscreen_scene: FullscreenFeature = null
## Die Szene, aus der die offene Vollbild-Szene entstand (für "Wiederholen": eine neue Instanz
## derselben Szene).
var _open_fullscreen_packed_scene: PackedScene = null
var _changelog: Changelog = null
var _has_checked_patch_notes: bool = false
## Das Ambiente des offenen Panels: Es kommt zurück, wenn eine Vollbild-Szene schließt.
var _panel_ambience_scene: AmbienceScene.Id = AmbienceScene.Id.NONE
var _version_to_remember_after_ok: String = ""
## Das zuletzt gezeigte Panel (ein Wechsel blendet weich ein, das erste beim Start nicht).
var _shown_panel: Control = null

@onready var _game_layout: Control = %GameLayout
@onready var _sidebar: Control = %Sidebar
@onready var _side_navigation: SideNavigation = %SideNavigation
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
	_sidebar.custom_minimum_size.x = navigation_ui_config.sidebar_width_px
	_patch_notes_button.text = patch_notes_ui_config.open_button
	_patch_notes_button.icon = navigation_ui_config.patch_notes_icon
	_patch_notes_button.pressed.connect(_show_all_patch_notes)
	_quit_button.text = quit_button_text
	_quit_button.icon = navigation_ui_config.quit_icon
	_quit_button.pressed.connect(_on_quit_chosen)
	_setup_patch_notes()
	_settings_button.text = _settings_window.ui_config.open_button
	_settings_button.icon = navigation_ui_config.settings_icon
	_settings_button.pressed.connect(_settings_window.open)
	_settings_window.encyclopedia_requested.connect(_open_encyclopedia)
	AudioService.use_settings_repository(settings_repository)
	InterfaceService.use_settings_repository(settings_repository)
	InterfaceService.settings_changed.connect(_on_interface_settings_changed)
	_apply_ui_scale()
	InventoryWindowManager.settings_repository = settings_repository
	get_tree().node_added.connect(_on_node_added)
	_build_navigation()
	_load_failure_dialog.quit_chosen.connect(_on_quit_chosen)
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.boss_records_changed.connect(_refresh_nav_locks)
	GameState.meta_progression_changed.connect(_refresh_nav_locks)

	if not SaveService.has_repository():
		SaveService.setup(LocalFileSaveRepository.new())
	GameState.start()
	_update_for_load_state()
	_check_patch_notes()


## Die Navigation in Gruppen: je Gruppe mit eingeschalteten Features ihre Überschrift, darunter ein
## Knopf je Feature, dazu ein Panel, außer der Eintrag öffnet eine Vollbild-Szene (dann ein Knopf,
## der sie öffnet, ohne umzuschalten); das erste Panel ist gewählt.
func _build_navigation() -> void:
	var button_group := ButtonGroup.new()
	var first_panel_button: Button = null
	var first_panel_feature := FeatureFlags.Feature.SMELTING
	var current_group := -1
	for entry in _entries_in_navigation_order():
		if entry.nav_group != current_group:
			current_group = entry.nav_group
			if entry.nav_group == FeatureEntry.NavGroup.KNOWLEDGE:
				_side_navigation.add_spacer()
			else:
				_side_navigation.add_group(navigation_ui_config.get_group_title(entry.nav_group))
		var nav_button := _side_navigation.add_entry(entry.label, entry.icon)
		nav_button.pressed.connect(AudioService.play.bind(entry.select_sound))
		_entry_buttons[entry.feature] = nav_button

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


## Die eingeschalteten Einträge nach Gruppen (Reihenfolge von `FeatureEntry.NavGroup`), innerhalb
## einer Gruppe in der Reihenfolge der Features.
func _entries_in_navigation_order() -> Array[FeatureEntry]:
	var enabled_entries := registry.get_enabled_entries(GameState.game_content.feature_flags)
	var ordered_entries: Array[FeatureEntry] = []
	for group: FeatureEntry.NavGroup in FeatureEntry.NavGroup.values():
		var group_entries := enabled_entries.filter(
			func(entry: FeatureEntry) -> bool: return entry.nav_group == group
		)
		ordered_entries.append_array(group_entries)
	return ordered_entries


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


## Jeder Knopf „Mehr in der Enzyklopädie“ in einem Panel öffnet seine Seite, auch in Fenstern, die
## erst später aufgehen (Taschen und Stationen im Lager der Charakter-Seite).
func _on_node_added(node: Node) -> void:
	var is_in_fullscreen := (
		_open_fullscreen_scene != null and _open_fullscreen_scene.is_ancestor_of(node)
	)
	if not node is EncyclopediaButton or not (_panel_host.is_ancestor_of(node) or is_in_fullscreen):
		return
	var button := node as EncyclopediaButton
	if not button.page_requested.is_connected(_open_encyclopedia):
		button.page_requested.connect(_open_encyclopedia)


func _show_feature(feature: FeatureFlags.Feature) -> void:
	for panel_feature in _panels_by_feature:
		_panels_by_feature[panel_feature].visible = panel_feature == feature
	_side_navigation.select(_nav_buttons_by_feature[feature])
	var panel := _panels_by_feature[feature]
	if _shown_panel != null and _shown_panel != panel:
		_animate_page_in.call_deferred(panel)
	_shown_panel = panel
	var entry := registry.get_entry(feature)
	_panel_ambience_scene = entry.ambience_scene
	AudioService.set_ambience(_panel_ambience_scene)


## Ein Knopf „Mehr in der Enzyklopädie“: zeigt sie mit dieser Seite. Ist sie abgeschaltet, geschieht
## nichts. Kommt der Knopf aus einer Vollbild-Szene (Passivbaum, Berufung), schließt sie zuerst.
func _open_encyclopedia(page: InfoSection.Category, subject_id: String) -> void:
	var feature := FeatureFlags.Feature.ENCYCLOPEDIA
	var nav_button: Button = _nav_buttons_by_feature.get(feature)
	if nav_button == null:
		return
	if _open_fullscreen_scene != null:
		_close_fullscreen_scene(_open_fullscreen_scene)
	nav_button.button_pressed = true
	_show_feature(feature)
	(_panels_by_feature[feature] as EncyclopediaScreen).open_page(page, subject_id)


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
## Das Panel dieses Features (zum Prüfen; null für eine Vollbild-Szene oder ein abgeschaltetes).
func get_panel(feature: FeatureFlags.Feature) -> Control:
	return _panels_by_feature.get(feature, null)


## Blendet ein neues Panel ein, nachdem sein Container es platziert hat (deshalb verzögert).
func _animate_page_in(panel: Control) -> void:
	if panel.visible:
		UiMotion.fade_slide_in(panel)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		display_adapter.toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_debug_drawer") and OS.is_debug_build():
		_side_column.visible = not _side_column.visible
		get_viewport().set_input_as_handled()


## Das Spiel ist nur zu sehen, solange es läuft und keine Vollbild-Szene offen ist; bei einem
## Ladefehler steht allein der Dialog da (er zeigt sich selbst).
func _update_for_load_state() -> void:
	_game_layout.visible = GameState.has_game() and _open_fullscreen_scene == null


func _on_load_state_changed(_new_state: int) -> void:
	_update_for_load_state()
	_refresh_nav_locks()
	_check_patch_notes()


## Gesperrte Einträge (`FeatureLock`, heute die Berufung bis zum ersten Deathknight-Sieg): blasser,
## mit Schloss und dem Grund als Tooltip. Sie bleiben anklickbar und zeigen dort den Grund groß. Ein
## Punkt markiert einen Eintrag mit etwas Neuem (Berufung frei, aber noch keine gewählt).
func _refresh_nav_locks() -> void:
	for feature in _entry_buttons:
		var button := _entry_buttons[feature]
		var entry := registry.get_entry(feature)
		var reason := FeatureLock.get_reason(feature)
		var is_locked := not reason.is_empty()
		button.tooltip_text = reason
		button.icon = navigation_ui_config.locked_icon if is_locked else entry.icon
		button.modulate.a = navigation_ui_config.locked_alpha if is_locked else 1.0
		_side_navigation.set_attention(
			button,
			FeatureLock.needs_attention(feature),
			navigation_ui_config.attention_color,
			navigation_ui_config.attention_dot_radius_px
		)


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
	_patch_notes_dialog.encyclopedia_requested.connect(_open_encyclopedia)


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
