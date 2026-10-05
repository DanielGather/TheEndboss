class_name MainScreen
extends Control
## Die Hauptszene (`App.tsx` und `featureRegistry.ts` in TheIdle): links die Navigation mit einem
## Eintrag je eingeschaltetem Feature (`FeatureFlags`), in der Mitte das Panel des gewählten
## Features, rechts das Loot-Fenster (und im Debug-Build der Item-Geber). Belegt sind Schmelze,
## Schmiede, Charakter und Profil, Boss und Dungeon zeigen einen Platzhalter "kommt später". In der
## Kopfzeile steht das Gesamtlevel (`TotalLevelLabel`). Dass etwas "im Hintergrund läuft", gibt es
## nicht mehr (kein Idle-Spiel), der Punkt der Referenz entfällt.
##
## Ein Feature, dessen Panel die ganze Breite braucht (Charakter), blendet die Seitenspalte aus
## (`FeatureEntry.shows_side_column`).
##
## Die Hauptszene startet das Spiel (Beschluss 33): Sie ist die einzige Stelle, die das echte
## `LocalFileSaveRepository` verdrahtet, und nur, wenn der `SaveService` noch kein Repository hat
## (was ein Test vorher gesetzt hat, bleibt). Danach ruft sie `GameState.start()`. Die Panels sind
## beim `_ready()` der Hauptszene schon bereit (Kinder zuerst) und füllen sich über die Signale des
## Ladens (Beschluss 35). Solange das Spiel nicht läuft, ist nur der Ladefehler-Dialog zu sehen:
## Es läuft kein Spiel, und nichts wird gespeichert (Beschluss 29).

## Die Navigation: Beschriftung und Panel je Feature.
@export var registry: FeatureRegistry
## Der Platzhalter für ein Feature ohne Panel.
@export var placeholder_scene: PackedScene
## Größe des Fensters nach dem Zurückschalten aus dem Vollbild.
@export var display_config: DisplayConfig
## Schaltet zwischen Vollbild und Fenster um (F11, Alt+Enter). null = der Adapter für das echte
## Fenster; ein Test setzt eine Fälschung.
var display_adapter: DisplayAdapter = null

var _panels_by_feature: Dictionary[FeatureFlags.Feature, Control] = {}

@onready var _game_layout: Control = %GameLayout
@onready var _navigation: VBoxContainer = %Navigation
@onready var _panel_host: VBoxContainer = %PanelHost
@onready var _side_column: VBoxContainer = %SideColumn
@onready var _load_failure_dialog: LoadFailureDialog = %LoadFailureDialog


func _ready() -> void:
	if display_adapter == null:
		display_adapter = DisplayAdapter.new(display_config)
	_build_navigation()
	_load_failure_dialog.quit_chosen.connect(_on_quit_chosen)
	GameState.load_state_changed.connect(_on_load_state_changed)

	if not SaveService.has_repository():
		SaveService.setup(LocalFileSaveRepository.new())
	GameState.start()
	_update_for_load_state()


## Ein Navigationsknopf und ein Panel je eingeschaltetem Feature; das erste ist gewählt.
func _build_navigation() -> void:
	var feature_flags := GameState.game_content.feature_flags
	var button_group := ButtonGroup.new()
	var enabled_entries := registry.get_enabled_entries(feature_flags)
	for entry in enabled_entries:
		_panels_by_feature[entry.feature] = _add_panel(entry)

		var nav_button := Button.new()
		nav_button.text = entry.label
		nav_button.toggle_mode = true
		nav_button.button_group = button_group
		nav_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		nav_button.theme_type_variation = &"NavButton"
		nav_button.pressed.connect(_show_feature.bind(entry.feature))
		_navigation.add_child(nav_button)

	if not enabled_entries.is_empty():
		(_navigation.get_child(0) as Button).set_pressed_no_signal(true)
		_show_feature(enabled_entries[0].feature)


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
	return panel


func _show_feature(feature: FeatureFlags.Feature) -> void:
	for panel_feature in _panels_by_feature:
		_panels_by_feature[panel_feature].visible = panel_feature == feature
	_side_column.visible = registry.get_entry(feature).shows_side_column


## F11 und Alt+Enter (Action `toggle_fullscreen`) schalten zwischen Vollbild und Fenster um.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		display_adapter.toggle_fullscreen()
		get_viewport().set_input_as_handled()


## Das Spiel ist nur zu sehen, solange es läuft; bei einem Ladefehler steht allein der Dialog da
## (er zeigt sich selbst).
func _update_for_load_state() -> void:
	_game_layout.visible = GameState.has_game()


func _on_load_state_changed(_new_state: int) -> void:
	_update_for_load_state()


func _on_quit_chosen() -> void:
	get_tree().quit()
