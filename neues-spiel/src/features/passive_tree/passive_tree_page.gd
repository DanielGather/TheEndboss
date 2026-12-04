class_name PassiveTreePage
extends VBoxContainer
## Der Eintrag „Passivbaum“ der Navigation (Wunsch von Daniel vom 15.11.2026): oben Level, EP
## bis zum nächsten Level und freie Punkte, darunter der Baum (`PassiveTreeView`) und die
## Bedienung. Liest nur den `GameState`; Vergeben (der ganze Weg zum Knoten) und Zurücknehmen gehen
## über `allocate_passive_path` und `refund_passive_node`, sofort und ohne Rückfrage. Über dem Baum
## stehen das Suchfeld mit der Zahl der Treffer und die Knöpfe „Kleiner“, „Größer“, „Zum Start“
## (PRD Stäbe/Runen/Passivbaum 7.6). Ein Fehlschlag
## steht als Meldung über dem Baum. `refresh()` bei jedem Signal, das Level oder Baum ändert. Im
## Debug-Build schreibt ein Dev-Knopf Kills gut (zum Testen der Level-ups). Seit 15.11.2026 füllt
## die Seite das ganze Fenster (`PassiveTreeScreen`); der Knopf „Zurück“ oben links bittet um das
## Schließen.
##
## PRD GUI-Untermenüs P11: Die Kopfzeile hat drei Zonen – links „Zurück“ und Titel, in der Mitte die
## freien Punkte (groß, Akzent) mit Level und EP darunter, rechts Suche (Rand und Lupe), die
## Zoom-Knöpfe als eine Gruppe und der Enzyklopädie-Knopf. Treffer der Suche und Meldungen stehen in
## der Zeile darunter, die Dev-Knöpfe in einer eingeklappten Debug-Zeile unter dem Baum.
##
## PRD Berufungen und Passivbaum, Etappe 8: Rechts neben dem Baum steht die Leiste der
## Meisterschaften (`PassiveSpecializationBar`); eine Wahl geht über
## `choose_passive_specialization`. Große Knoten ohne Wahl ihres Themas tragen ein Zeichen.

## Der Spieler will den Baum verlassen (Knopf „Zurück“).
signal back_requested

@export var ui_config: PassiveTreeUiConfig

## Ist das ein Debug-Build? Nur dann gibt es den Dev-Knopf. Ein Test setzt es vor dem Einhängen.
var is_debug_build: bool = OS.is_debug_build()

var _message: String = ""

@onready var _back_button: Button = %PassiveBackButton
@onready var _title_label: Label = %PassiveTitleLabel
@onready var _level_label: Label = %PassiveLevelLabel
@onready var _xp_bar: ProgressBar = %PassiveXpBar
@onready var _points_label: Label = %PassivePointsLabel
@onready var _status_row: HBoxContainer = %StatusRow
@onready var _message_label: Label = %PassiveMessageLabel
@onready var _not_loaded_label: Label = %PassiveNotLoadedLabel
@onready var _hint_label: Label = %PassiveHintLabel
@onready var _view: PassiveTreeView = %PassiveTreeView
@onready var _specialization_bar: PassiveSpecializationBar = %SpecializationBar
@onready var _search_field: LineEdit = %PassiveSearchField
@onready var _search_hits_label: Label = %PassiveSearchHitsLabel
@onready var _zoom_out_button: Button = %PassiveZoomOutButton
@onready var _zoom_in_button: Button = %PassiveZoomInButton
@onready var _to_start_button: Button = %PassiveToStartButton
@onready var _debug_box: HBoxContainer = %DebugBox
@onready var _dev_toggle: Button = %DevToggle
@onready var _dev_row: HBoxContainer = %DevRow


func _ready() -> void:
	_back_button.text = ui_config.back_button_text
	_back_button.pressed.connect(back_requested.emit)
	_title_label.text = ui_config.title_text
	_hint_label.text = ui_config.hint_text
	_not_loaded_label.text = ui_config.not_loaded_text
	_view.ui_config = ui_config
	_view.power_preview_provider = GameState.preview_passive_nodes
	_view.spell_fit_provider = _describe_spell_fit
	_view.allocate_requested.connect(_on_allocate_requested)
	_view.refund_requested.connect(_on_refund_requested)
	_specialization_bar.option_chosen.connect(_on_specialization_chosen)
	_search_field.placeholder_text = ui_config.search_placeholder_text
	_search_field.right_icon = ui_config.search_icon
	_search_field.text_changed.connect(search)
	_zoom_out_button.text = ui_config.zoom_out_button_text
	_zoom_out_button.pressed.connect(func() -> void: _view.zoom_by(1.0 / ui_config.zoom_step))
	_zoom_in_button.text = ui_config.zoom_in_button_text
	_zoom_in_button.pressed.connect(func() -> void: _view.zoom_by(ui_config.zoom_step))
	_to_start_button.text = ui_config.to_start_button_text
	_to_start_button.pressed.connect(_view.reset_view)
	_build_dev_row()
	GameState.load_state_changed.connect(func(_state: int) -> void: refresh())
	GameState.meta_progression_changed.connect(refresh)
	refresh()


## Liest den `GameState` und zeigt alles neu.
func refresh() -> void:
	var has_game := GameState.has_game()
	_not_loaded_label.visible = not has_game
	_view.visible = has_game
	_specialization_bar.visible = has_game
	if not has_game:
		return
	var level := GameState.get_character_level()
	if level.is_max_level():
		_level_label.text = ui_config.max_level_format.format({"level": level.level})
		_xp_bar.value = _xp_bar.max_value
	else:
		_level_label.text = ui_config.level_format.format(
			{"level": level.level, "xp": level.xp_into_level, "needed": level.xp_for_next}
		)
		_xp_bar.max_value = level.xp_for_next
		_xp_bar.value = level.xp_into_level
	var free_points := GameState.get_available_passive_points()
	_points_label.text = ui_config.points_format.format(
		{"free": free_points, "total": level.total_points}
	)
	_message_label.text = _message
	_message_label.visible = not _message.is_empty()
	_show_status_row()
	_view.show_layout(GameState.game_content.passive_tree)
	_view.show_socket_gems(_collect_socket_gems())
	var allocated := GameState.get_allocated_passive_nodes()
	_view.show_tree(GameState.get_passive_tree(), allocated, free_points)
	var choices := GameState.get_passive_specialization_choices()
	var config := GameState.game_content.passive_tree
	_specialization_bar.show_specializations(config, allocated, choices)
	_view.show_open_choices(
		PassiveSpecializations.get_pending_notable_ids(config, allocated, choices)
	)


## Sucht im Baum (wie Tippen ins Suchfeld): Treffer leuchten, daneben steht ihre Zahl; ohne Treffer
## ein Hinweis, was sich suchen lässt.
func search(query: String) -> void:
	if _search_field.text != query:
		_search_field.text = query
	var hit_count := _view.set_search(query)
	if query.strip_edges().is_empty():
		_search_hits_label.text = ""
	elif hit_count == 0:
		_search_hits_label.text = ui_config.search_no_hits_text
	else:
		_search_hits_label.text = ui_config.search_hits_format.format({"count": str(hit_count)})
	_search_hits_label.visible = not _search_hits_label.text.is_empty()
	_show_status_row()


## Die Zeile unter der Kopfzeile steht nur da, wenn sie etwas zeigt (Meldung oder Treffer).
func _show_status_row() -> void:
	_status_row.visible = _message_label.visible or _search_hits_label.visible


## Setzt die Eingabe ins Suchfeld (Action `passive_search`).
func focus_search() -> void:
	_search_field.grab_focus()
	_search_field.select_all()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_action_pressed(&"passive_search"):
		return
	get_viewport().set_input_as_handled()
	focus_search()


## Die Relikte in den Fassungen des Baums (Knoten-ID -> Stein mit Zeilen für den Infokasten).
func _collect_socket_gems() -> Dictionary[String, PassiveSocketGem]:
	var gems: Dictionary[String, PassiveSocketGem] = {}
	var game_content := GameState.game_content
	for socket in game_content.passive_tree.sockets:
		var holder := TreeSockets.holder_id(socket.id)
		var minted_list := GameState.get_relics().get_sockets(holder)
		if minted_list.is_empty():
			continue
		var relic := game_content.relics.get_relic(minted_list[0].relic_id)
		if relic == null:
			continue
		var relic_text := relic.display_name
		if not relic.rolls.is_empty():
			relic_text += (
				" · "
				+ game_content.relics.visual.format_roll_quality(
					relic.roll_quality(minted_list[0].rolls_t)
				)
			)
		var lines: Array[String] = [ui_config.socket_relic_format.format({"relic": relic_text})]
		lines.append_array(RelicLook.describe_lines(relic, minted_list[0].rolls_t, game_content))
		gems[TreeSockets.node_id_of(holder)] = PassiveSocketGem.create(
			game_content.relics.visual.get_tier_color(relic.tier), lines
		)
	return gems


func get_view() -> PassiveTreeView:
	return _view


## Die Dev-Knöpfe (nur im Debug-Build) in der eingeklappten Debug-Zeile unter dem Baum: Kills
## gutschreiben und alle Passivpunkte.
func _build_dev_row() -> void:
	_debug_box.visible = is_debug_build
	_dev_row.visible = false
	if not is_debug_build:
		return
	_dev_toggle.text = ui_config.dev_toggle_text
	_dev_toggle.toggled.connect(func(is_open: bool) -> void: _dev_row.visible = is_open)
	_add_dev_button(
		"DevAddKillsButton",
		ui_config.dev_add_kills_format.format({"kills": ui_config.dev_kill_step}),
		func() -> Outcome: return GameState.debug_add_total_kills(ui_config.dev_kill_step)
	)
	_add_dev_button(
		"DevAllPointsButton",
		ui_config.dev_all_points_text,
		GameState.debug_reach_max_character_level
	)


func _add_dev_button(button_name: String, label_text: String, action: Callable) -> void:
	var dev_button := Button.new()
	dev_button.name = button_name
	dev_button.theme_type_variation = &"SecondaryButton"
	dev_button.text = label_text
	dev_button.pressed.connect(func() -> void: _show_outcome(action.call()))
	_dev_row.add_child(dev_button)


func _on_allocate_requested(node_id: String) -> void:
	_show_outcome(GameState.allocate_passive_path(node_id))


func _on_specialization_chosen(theme_id: StringName, option_id: StringName) -> void:
	_show_outcome(GameState.choose_passive_specialization(theme_id, option_id))


func _on_refund_requested(node_id: String) -> void:
	_show_outcome(GameState.refund_passive_node(node_id))


func _show_outcome(outcome: Outcome) -> void:
	_message = "" if outcome.is_ok else outcome.message
	refresh()


## Was von diesen Effekten eines Knotens mit dem Start-Zauber im Stab wirkt (`SpellFit`); leer ohne
## Stab oder wenn alles wirkt.
func _describe_spell_fit(effects: Array[AbilityUpgradeEffect]) -> String:
	var loadout := GameState.get_staff_loadout() as StaffLoadout
	if loadout == null:
		return ""
	return SpellFit.describe_for_loadout(effects, loadout, GameState.game_content)
