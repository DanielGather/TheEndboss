class_name DevUpgradePanel
extends PanelContainer
## Das Dev-Panel des Dungeons (PRD Fähigkeiten-Upgrades 14, F7, nur im Debug-Build): ein Upgrade
## direkt geben, ein Level-up auslösen, nur legendäre Karten ziehen, Geisterbrand auslösen, einen
## Magnet spawnen oder seine Wirkung auslösen und den Pity-Zähler samt Heilbudget sehen; darunter
## der Beute-Teil (`DevLootSection`). Es
## entscheidet nichts: Es meldet die Wünsche, die Welt führt sie aus (Call down, signal up). Nur der
## Zustands-Schalter (PRD Elemente und Zustände 9) wirkt selbst auf die Horde, über
## `EnemyConditionDevTool`, und der Schalter „Start-Zauber wechseln“ (PRD Kettenblitz/Pulsschlag 8)
## auf den Zaubernden des Laufs, ebenso „Zweitzauber auslösen“ (PRD Zauber, Auslöser, Runenwörter 7,
## im Code gebaut). Texte stehen in `DungeonDevConfig`.

## Der Spieler will dieses Upgrade (ohne die Ziehung, aber mit seiner Maximalstufe).
signal give_requested(option_id: String)
## Der Spieler will ein Level-up auslösen.
signal level_up_requested
## Der Spieler schaltet "Nur Legendär ziehen" um.
signal only_legendary_toggled(is_enabled: bool)
## Der Spieler will Geisterbrand auslösen.
signal ghostfire_requested
## Der Spieler will sofort einen Magnet im Feld (PRD_Magnet_Pickup 5).
signal magnet_spawn_requested
## Der Spieler will sofort die Wirkung eines Magneten (alle Beute zieht zur Figur).
signal magnet_pull_requested

var _texts: DungeonDevConfig = null
var _content: DungeonContent = null
var _horde: EnemyHorde = null
var _is_debug_build: bool = false
var _option_ids: Array[String] = []
var _caster: DungeonSpellcaster = null
## Die Start-Zauber der Auswahl (die Fähigkeiten der Fertigkeits-Runen), in ihrer Reihenfolge.
var _spell_ids: Array[DungeonAbility.Id] = []
## Knopf „Zweitzauber auslösen“ (nur mit gebundenem Zauber zu sehen).
var _bound_button: Button = Button.new()
## Die Schalter der Wegmarken (Etappe A7), im Code gebaut wie `_bound_button`.
var _waypoints_button: Button = Button.new()
var _level_field: SpinBox = SpinBox.new()
var _level_button: Button = Button.new()
var _rank_button: Button = Button.new()
var _level_ups: DungeonLevelUps = null

@onready var _title_label: Label = %TitleLabel
@onready var _upgrade_select: OptionButton = %UpgradeSelect
@onready var _give_button: Button = %GiveButton
@onready var _level_up_button: Button = %LevelUpButton
@onready var _only_legendary_check: CheckBox = %OnlyLegendaryCheck
@onready var _ghostfire_button: Button = %GhostfireButton
@onready var _magnet_spawn_button: Button = %MagnetSpawnButton
@onready var _magnet_pull_button: Button = %MagnetPullButton
@onready var _condition_select: OptionButton = %ConditionSelect
@onready var _condition_button: Button = %ConditionButton
@onready var _spell_select: OptionButton = %SpellSelect
@onready var _spell_button: Button = %SpellButton
@onready var _loot_section: DevLootSection = %LootSection
@onready var _state_label: Label = %StateLabel


func _ready() -> void:
	visible = false
	_give_button.pressed.connect(_on_give_pressed)
	_level_up_button.pressed.connect(level_up_requested.emit)
	_only_legendary_check.toggled.connect(only_legendary_toggled.emit)
	_ghostfire_button.pressed.connect(ghostfire_requested.emit)
	_magnet_spawn_button.pressed.connect(magnet_spawn_requested.emit)
	_magnet_pull_button.pressed.connect(magnet_pull_requested.emit)
	_condition_button.pressed.connect(_on_condition_pressed)
	_spell_button.pressed.connect(_on_spell_pressed)
	_bound_button.visible = false
	_bound_button.pressed.connect(fire_bound_spell)
	_spell_button.get_parent().add_sibling(_bound_button)
	_bound_button.add_sibling(_waypoints_button)
	var level_row := HBoxContainer.new()
	level_row.add_child(_level_field)
	level_row.add_child(_level_button)
	_waypoints_button.add_sibling(level_row)
	level_row.add_sibling(_rank_button)
	_waypoints_button.pressed.connect(unlock_all_waypoints)
	_level_button.pressed.connect(func() -> void: set_level(int(_level_field.value)))
	_rank_button.pressed.connect(raise_spell_rank)


## Füllt die Auswahl mit allen Upgrades und setzt die Texte; der Zustands-Schalter wirkt auf
## `horde`, der Start-Zauber-Schalter auf `caster`, beide nur im Debug-Build.
func setup(
	content: DungeonContent,
	horde: EnemyHorde,
	is_debug_build: bool,
	caster: DungeonSpellcaster = null
) -> void:
	var texts := content.dev_config
	var options := content.abilities.upgrades
	_texts = texts
	_content = content
	_horde = horde
	_is_debug_build = is_debug_build
	_caster = caster
	_spell_button.text = texts.start_spell_button_text
	_bound_button.text = texts.bound_spell_button_text
	_bound_button.visible = caster != null and caster.get_bound() != null
	_waypoints_button.text = texts.waypoints_unlock_button_text
	_level_button.text = texts.set_level_button_text
	_rank_button.text = texts.spell_rank_button_text
	_level_field.min_value = 2
	_level_field.max_value = texts.max_dev_level
	_spell_select.clear()
	_spell_ids.clear()
	if GameState.game_content != null and GameState.game_content.runes != null:
		for skill_rune in GameState.game_content.runes.skill_runes:
			_spell_select.add_item(skill_rune.display_name)
			_spell_ids.append(skill_rune.ability_id)
	_title_label.text = texts.panel_title
	_give_button.text = texts.give_button_text
	_level_up_button.text = texts.level_up_button_text
	_only_legendary_check.text = texts.only_legendary_text
	_ghostfire_button.text = texts.ghostfire_button_text
	_magnet_spawn_button.text = texts.magnet_spawn_button_text
	_magnet_pull_button.text = texts.magnet_pull_button_text
	_condition_button.text = texts.condition_button_text
	_condition_select.clear()
	for condition_name in texts.condition_names:
		_condition_select.add_item(condition_name)
	_upgrade_select.clear()
	_option_ids.clear()
	for option in options:
		_upgrade_select.add_item(option.label)
		_option_ids.append(option.id)


## Die Level-ups des Laufs, auf die die Schalter der Wegmarken wirken.
func attach_level_ups(level_ups: DungeonLevelUps) -> void:
	_level_ups = level_ups


## Alle Wegmarken freischalten (nur im Debug-Build); gibt zurück, ob es wirkte.
func unlock_all_waypoints() -> bool:
	if not _is_debug_build or _level_ups == null:
		return false
	_level_ups.unlock_waypoints_for_dev()
	return true


## Springt auf dieses Level (nur im Debug-Build); gibt zurück, ob es wirkte.
func set_level(level: int) -> bool:
	if not _is_debug_build or _level_ups == null:
		return false
	_level_ups.set_level_for_dev(level)
	return true


## Zauberrang +1 (nur im Debug-Build); gibt zurück, ob es wirkte.
func raise_spell_rank() -> bool:
	if not _is_debug_build or _level_ups == null:
		return false
	_level_ups.raise_spell_rank_for_dev()
	return true


## Zeigt den Pity-Zähler und das Heilbudget.
func show_state(pity: int, lifesteal_budget: float) -> void:
	_state_label.text = _texts.state_format.format(
		{"pity": str(pity), "budget": UpgradeStrengthTexts.format_number(lifesteal_budget)}
	)


## Wählt dieses Upgrade in der Liste aus (zum Prüfen).
func select_option(option_id: String) -> void:
	_upgrade_select.select(_option_ids.find(option_id))


## Wie viele Upgrades zur Wahl stehen (zum Prüfen).
func get_option_count() -> int:
	return _option_ids.size()


## Legt diesen Zustand auf alle lebenden Gegner; gibt zurück, auf wie viele (0 außerhalb des
## Debug-Builds).
func apply_condition(condition: EnemyConditionDevTool.Condition) -> int:
	if not _is_debug_build or _horde == null or _content.status_effects == null:
		return 0
	return EnemyConditionDevTool.apply_to_all(
		_horde.get_enemies(), condition, _content.status_effects, _texts
	)


## Der Beute-Teil (PRD_Beute_Fortschrittskette 15); verdrahtet von `DungeonLootDevTools`.
func get_loot_section() -> DevLootSection:
	return _loot_section


## Der Text der Zustandszeile (zum Prüfen).
func get_state_text() -> String:
	return _state_label.text


func _on_give_pressed() -> void:
	var selected_index := _upgrade_select.selected
	if selected_index < 0 or selected_index >= _option_ids.size():
		return
	give_requested.emit(_option_ids[selected_index])


## Wechselt den Start-Zauber des Laufs zu diesem (nur im Debug-Build); gibt zurück, ob gewechselt
## wurde.
func switch_start_spell(ability_id: DungeonAbility.Id) -> bool:
	if not _is_debug_build or _caster == null:
		return false
	_caster.switch_start_spell(ability_id)
	return true


## Löst den gebundenen Zauber an der Figur aus (nur im Debug-Build); gibt zurück, ob es einen gab.
func fire_bound_spell() -> bool:
	if not _is_debug_build or _caster == null or _caster.get_bound() == null:
		return false
	_caster.get_bound().fire_at_figure()
	return true


func _on_spell_pressed() -> void:
	var selected_index := _spell_select.selected
	if selected_index < 0 or selected_index >= _spell_ids.size():
		return
	switch_start_spell(_spell_ids[selected_index])


func _on_condition_pressed() -> void:
	var selected_index := _condition_select.selected
	if selected_index < 0 or selected_index >= EnemyConditionDevTool.Condition.size():
		return
	apply_condition(selected_index as EnemyConditionDevTool.Condition)
