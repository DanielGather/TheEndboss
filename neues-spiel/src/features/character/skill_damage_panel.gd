class_name SkillDamagePanel
extends VBoxContainer
## Der Schaden pro Treffer der Fertigkeit des Stabs im Charakter-Screen: eine Kopfzeile mit dem
## Treffer im Dungeon und im Boss-Kampf; ein Klick klappt auf, woher er kommt (Angriffsschaden,
## Runen, Passivbaum, Talente, Relikte). Die Zahlen kommen aus der `SkillDamageBreakdown`, also
## aus derselben Rechnung wie im Kampf (Regel 9: nichts wird gecacht); das Panel frischt auf, wenn
## sich Werte, Raster, Runen, Passivbaum, Talente oder Relikte ändern. Aufbau wie `StatRow`: Der
## Knopf (`%Frame`) liegt unter dem Inhalt, der Inhalt fängt keine Klicks.

## Texte der Aufschlüsselung.
@export var ui_config: SkillDamageUiConfig

var _is_open: bool = false

@onready var _panel: TitledPanel = %Panel
@onready var _frame: Button = %Frame
@onready var _name_label: Label = %NameLabel
@onready var _hint_label: Label = %HintLabel
@onready var _value_label: Label = %ValueLabel
@onready var _details: VBoxContainer = %Details
@onready var _rows: VBoxContainer = %Rows
@onready var _note_label: Label = %NoteLabel


## Die Aufschlüsselung für den Stab im aktiven Raster mit diesen Charakterwerten; `null` ohne
## Spiel oder ohne Stab mit Fertigkeits-Rune. `extra_sources` kommen dazu (die Karten eines Laufs).
static func build_breakdown(
	ui: SkillDamageUiConfig,
	character_stats: AbilityCharacterStats,
	extra_sources: Array[SkillDamageSource] = []
) -> SkillDamageBreakdown:
	var loadout := GameState.get_staff_loadout() as StaffLoadout
	if loadout == null:
		return null
	var abilities := GameState.game_content.dungeon.abilities
	var ability_id := loadout.get_start_ability_id()
	var ability_tags: int = abilities.get_ability_tags().get(ability_id, AbilityStats.ALL_TAGS)
	var sources := SkillDamageSources.from_loadout(loadout, ui)
	sources.append_array(
		SkillDamageSources.from_passive_nodes(
			GameState.get_allocated_passive_node_list(), ability_tags, ui
		)
	)
	sources.append_array(
		SkillDamageSources.from_effect_group(
			ui.gear_affixes_label, GameState.get_start_ability_gear_effects()
		)
	)
	sources.append_array(
		SkillDamageSources.from_effect_group(
			ui.vocation_effects_label, GameState.get_start_ability_vocation_effects()
		)
	)
	sources.append_array(
		SkillDamageSources.from_mastery_nodes(
			GameState.get_mastery_nodes(loadout.skill_rune.id), ui
		)
	)
	sources.append_array(
		SkillDamageSources.from_relics(GameState.get_active_relics(), ability_id, ui)
	)
	sources.append_array(extra_sources)
	return SkillDamageBreakdown.build(
		loadout.skill_rune.display_name,
		abilities.get_start_spell_def(ability_id),
		character_stats,
		sources,
		GameState.get_upgrade_limits(),
		loadout.staff
	)


func _ready() -> void:
	_frame.pressed.connect(_on_frame_pressed)
	_panel.title = ui_config.panel_title
	_hint_label.text = ui_config.collapsed_hint
	_note_label.text = ui_config.hint_text
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.stats_changed.connect(refresh)
	GameState.grid_changed.connect(refresh)
	GameState.meta_progression_changed.connect(refresh)
	GameState.mastery_changed.connect(refresh)
	GameState.relics_changed.connect(refresh)
	refresh()


## Liest den Stand des `GameState` und zeigt ihn. Vor dem Laden ist das Panel nicht zu sehen.
func refresh() -> void:
	visible = GameState.has_game()
	_details.visible = _is_open
	_frame.set_pressed_no_signal(_is_open)
	if not GameState.has_game():
		return
	var breakdown := build_breakdown(
		ui_config,
		AbilityCharacterStats.from_final_stats(
			GameState.get_final_stats(), GameState.game_content.character_config
		)
	)
	for old_row in _rows.get_children():
		_rows.remove_child(old_row)
		old_row.queue_free()
	_frame.disabled = breakdown == null
	_hint_label.visible = breakdown != null
	if breakdown == null:
		_name_label.text = ui_config.no_skill_text
		_value_label.text = ""
		_details.visible = false
		return
	var lines := ui_config.build_lines(breakdown, true)
	_name_label.text = lines[0].label
	_value_label.text = ui_config.describe_summary(breakdown)
	for line_index in range(1, lines.size()):
		_rows.add_child(_build_row(lines[line_index]))


## Die Zeilen, wie sie zu sehen sind: "Name: Wert".
func get_line_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for row in _rows.get_children():
		texts.append(
			"%s: %s" % [(row.get_child(0) as Label).text, (row.get_child(1) as Label).text]
		)
	return texts


func _build_row(line: RunStatLine) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := Label.new()
	name_label.text = line.label
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.theme_type_variation = &"DimLabel"
	row.add_child(name_label)
	var value_label := Label.new()
	value_label.text = line.value_text
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	return row


func _on_frame_pressed() -> void:
	_is_open = not _is_open
	refresh()


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
