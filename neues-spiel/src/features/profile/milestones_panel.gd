class_name MilestonesPanel
extends VBoxContainer
## Der Profil-Reiter „Meilensteine“ (PRD Account-Meilensteine 6.1): Gesamt-Kills, Fortschritt zum
## nächsten Meilenstein, freie Punkte, die Boni mit „−“ und „+“ und die nächsten Meilensteine. Liest
## nur den `GameState`; „+“ und „−“ gehen über `invest_milestone_point`/`withdraw_milestone_point`,
## sofort und ohne Rückfrage. `refresh()` bei jedem Signal, das die Zahlen ändert. Im Debug-Build
## stehen unten Dev-Knöpfe (PRD 7): Kills gutschreiben, alle Punkte zurücknehmen, zurücksetzen.

const MilestoneBonusRowScene = preload("res://src/features/profile/milestone_bonus_row.tscn")

## Texte und Maße.
@export var ui_config: MilestonesUiConfig

## Ist das ein Debug-Build? Nur dann gibt es die Dev-Knöpfe. Ein Test setzt es vor dem Einhängen.
var is_debug_build: bool = OS.is_debug_build()

var _message: String = ""

@onready var _panel: TitledPanel = %MilestonesTitledPanel
@onready var _not_loaded_label: Label = %MilestonesNotLoadedLabel
@onready var _content: VBoxContainer = %MilestonesContent
@onready var _kills_label: Label = %MilestoneKillsLabel
@onready var _next_bar: ProgressBar = %NextMilestoneBar
@onready var _next_label: Label = %NextMilestoneLabel
@onready var _available_label: Label = %AvailablePointsLabel
@onready var _hint_label: Label = %MilestonesHintLabel
@onready var _bonus_list: VBoxContainer = %BonusList
@onready var _message_label: Label = %MilestonesMessageLabel
@onready var _upcoming_heading: Label = %UpcomingHeadingLabel
@onready var _upcoming_list: VBoxContainer = %UpcomingList
@onready var _dev_row: HBoxContainer = %MilestonesDevRow


func _ready() -> void:
	_panel.title = ui_config.title_text
	_hint_label.text = ui_config.hint_text
	_upcoming_heading.text = ui_config.upcoming_heading
	GameState.load_state_changed.connect(func(_state: int) -> void: refresh())
	GameState.meta_progression_changed.connect(refresh)
	_build_dev_row()
	refresh()


## Liest den `GameState` und zeigt alles neu.
func refresh() -> void:
	_not_loaded_label.visible = not GameState.has_game()
	_content.visible = GameState.has_game()
	if not GameState.has_game():
		return
	var config := GameState.game_content.meta_progression
	var state := GameState.get_meta_progression()
	_show_header(state, config.milestones)
	_show_bonuses(state, config.bonus_pool)
	_show_upcoming(state.total_kill_count, config.milestones)
	_message_label.text = _message
	_message_label.visible = not _message.is_empty()


func get_rows() -> Array[MilestoneBonusRow]:
	var rows: Array[MilestoneBonusRow] = []
	for child in _bonus_list.get_children():
		rows.append(child as MilestoneBonusRow)
	return rows


func _show_header(state: MetaProgressionState, milestones: MilestoneConfig) -> void:
	var kills := state.total_kill_count
	_kills_label.text = ui_config.kills_format.format(
		{"kills": GermanNumberFormat.format_whole_number(kills)}
	)
	_next_bar.value = MilestoneCalc.get_fraction_to_next(kills, milestones) * _next_bar.max_value
	var next := MilestoneCalc.get_next(kills, milestones)
	if next == null:
		_next_label.text = ui_config.all_reached_text
	else:
		_next_label.text = (
			ui_config
			. next_format
			. format(
				{
					"remaining":
					GermanNumberFormat.format_whole_number(next.required_kills - kills),
					"kills": GermanNumberFormat.format_whole_number(next.required_kills),
					"points": next.points_awarded,
				}
			)
		)
	_available_label.text = ui_config.available_format.format(
		{"points": MilestoneCalc.get_available_points(state, milestones)}
	)


func _show_bonuses(state: MetaProgressionState, pool: MetaBonusPoolConfig) -> void:
	var can_invest := GameState.get_available_milestone_points() > 0
	while _bonus_list.get_child_count() < pool.bonuses.size():
		var row := MilestoneBonusRowScene.instantiate() as MilestoneBonusRow
		_bonus_list.add_child(row)
		row.invest_requested.connect(_on_invest_requested)
		row.withdraw_requested.connect(_on_withdraw_requested)
	for index in pool.bonuses.size():
		var bonus := pool.bonuses[index]
		(_bonus_list.get_child(index) as MilestoneBonusRow).show_bonus(
			bonus, state.get_invested(bonus.stat), can_invest, ui_config
		)


func _show_upcoming(kills: int, milestones: MilestoneConfig) -> void:
	for child in _upcoming_list.get_children():
		child.queue_free()
	var upcoming := MilestoneCalc.get_upcoming(kills, milestones, ui_config.upcoming_count)
	_upcoming_heading.visible = not upcoming.is_empty()
	for milestone in upcoming:
		var line := Label.new()
		line.theme_type_variation = &"DimLabel"
		line.text = (
			ui_config
			. upcoming_format
			. format(
				{
					"kills": GermanNumberFormat.format_whole_number(milestone.required_kills),
					"points": milestone.points_awarded,
				}
			)
		)
		_upcoming_list.add_child(line)


func _build_dev_row() -> void:
	_dev_row.visible = is_debug_build
	if not is_debug_build:
		return
	_add_dev_button(
		ui_config.dev_add_kills_format.format(
			{"kills": GermanNumberFormat.format_whole_number(ui_config.dev_kill_step)}
		),
		func() -> void: GameState.debug_add_total_kills(ui_config.dev_kill_step)
	)
	_add_dev_button(ui_config.dev_withdraw_all_text, _withdraw_all)
	_add_dev_button(ui_config.dev_reset_text, GameState.debug_reset_meta_progression)


func _add_dev_button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = &"SecondaryButton"
	button.pressed.connect(action)
	_dev_row.add_child(button)


## Dev: nimmt jeden verteilten Punkt zurück (so oft wie nötig).
func _withdraw_all() -> void:
	var state := GameState.get_meta_progression()
	for stat in state.invested_points:
		for _point in state.get_invested(stat):
			GameState.withdraw_milestone_point(stat)


func _on_invest_requested(stat: Stats.StatKey) -> void:
	_apply(GameState.invest_milestone_point(stat))


func _on_withdraw_requested(stat: Stats.StatKey) -> void:
	_apply(GameState.withdraw_milestone_point(stat))


func _apply(outcome: Outcome) -> void:
	_message = "" if outcome.is_ok else outcome.message
	refresh()
