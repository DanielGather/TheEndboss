class_name RunStatsWindow
extends Control
## Das Charakterfenster im Dungeon (Tab): alle Werte, die im Lauf zählen, mit Leben, Krit, Tempo,
## Plus-Schaden, AOE-Radius und mehr. Neu, ohne Vorbild in der Referenz. Es hält den Lauf an,
## solange es offen ist, und schließt mit Tab, Esc oder dem Knopf.
##
## Die Welt meldet geänderte Werte (`run_stats_changed`), das Leben (`player_hp_changed`), Start
## und Ende des Laufs; die Zeilen baut `RunStatsUiConfig`. Nur für die Karten des Laufs in der
## Aufschlüsselung „Schaden pro Treffer“ fragt es die Welt, in der es hängt (`owner`). Geöffnet
## wird nur im laufenden Lauf und nur, wenn nichts anderes den Baum anhält (Level-up, Pause).
## Es läuft immer (`PROCESS_MODE_ALWAYS`), damit Tab auch im laufenden Spiel ankommt.

## Texte des Fensters.
@export var ui_config: RunStatsUiConfig
## Grenzen der Upgrades (Abklingzeit) wie im Kampf.
@export var dungeon_config: DungeonConfig
## Texte der Aufschlüsselung „Schaden pro Treffer“.
@export var skill_damage_ui: SkillDamageUiConfig

var _character: AbilityCharacterStats = null
var _bonuses: AbilityEffectTally = null
var _hp: float = 0.0
var _is_enabled: bool = false
var _artwork_effects: ArtworkEffectSet = ArtworkEffectSet.new()
var _relics: RelicEffectSet = RelicEffectSet.create_empty()

@onready var _panel: TitledPanel = %Panel
@onready var _rows: VBoxContainer = %Rows
@onready var _skill_rows: VBoxContainer = %SkillRows
@onready var _hint_label: Label = %HintLabel
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	visible = false
	_panel.title = ui_config.title
	_hint_label.text = ui_config.paused_hint
	_close_button.text = ui_config.close_button_format.format(
		{"key": InputActionText.get_key_text(&"run_stats")}
	)
	_close_button.pressed.connect(close)


## Die Werte des Laufs, wie die Welt sie meldet; ein offenes Fenster zeigt sie sofort.
func set_stats(character: AbilityCharacterStats, bonuses: AbilityEffectTally) -> void:
	_character = character
	_bonuses = bonuses
	if visible:
		_refresh()


## Das Leben jetzt.
func set_hp(hp: float, _max_hp: float) -> void:
	_hp = hp


## Der Lauf hat begonnen: Das Fenster darf sich öffnen. Die Kunstwerk-Effekte stehen ab jetzt fest
## (PRD Crafting-Qualität 5.1) und ändern sich im Lauf nicht.
func enable() -> void:
	_is_enabled = true
	_artwork_effects = GameState.get_active_artwork_effects()
	_relics = GameState.get_active_relics()


## Der Lauf ist zu Ende (`run_finished`): Das Fenster öffnet sich nicht mehr.
func disable(_result: DungeonRunResult) -> void:
	_is_enabled = false


func open() -> void:
	if visible or not _is_enabled or _character == null or get_tree().paused:
		return
	get_tree().paused = true
	_refresh()
	visible = true
	_close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false


## `_input` statt `_unhandled_input`: Tab ist in Godot auch "nächstes Steuerelement" und käme sonst
## nicht bis hier.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"run_stats"):
		get_viewport().set_input_as_handled()
		if visible:
			close()
		else:
			open()
	elif visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## Die Zeilen, wie sie zu sehen sind: "Name: Wert", Überschriften ohne Wert. Erst die Werte des
## Laufs, dann die Spalte „Schaden pro Treffer“.
func get_line_texts() -> PackedStringArray:
	var texts := PackedStringArray()
	for row in _rows.get_children() + _skill_rows.get_children():
		if row is Label:
			texts.append((row as Label).text)
			continue
		var parts := PackedStringArray()
		for cell in row.get_children():
			parts.append((cell as Label).text)
		texts.append(": ".join(parts))
	return texts


func _refresh() -> void:
	for old_row in _rows.get_children() + _skill_rows.get_children():
		old_row.get_parent().remove_child(old_row)
		old_row.queue_free()
	var limits := dungeon_config.upgrade_limits if dungeon_config != null else null
	for line in ui_config.build_lines(_character, _bonuses, _hp, limits):
		_rows.add_child(_build_row(line))
	_add_skill_damage()
	_add_artwork_effects()
	_add_relics()


## Die Spalte „Schaden pro Treffer“ der Fertigkeit des Stabs neben den Werten: woher ihr Schaden
## in diesem Lauf kommt, mit den gewählten Karten. Ohne Stab mit Fertigkeits-Rune entfällt sie.
func _add_skill_damage() -> void:
	_skill_rows.visible = false
	if skill_damage_ui == null:
		return
	var breakdown := SkillDamagePanel.build_breakdown(
		skill_damage_ui, _character, _collect_card_sources()
	)
	if breakdown == null:
		return
	_skill_rows.visible = true
	for line in skill_damage_ui.build_lines(breakdown, false):
		_skill_rows.add_child(_build_row(line))
	var note_label := Label.new()
	note_label.text = skill_damage_ui.hint_text
	note_label.theme_type_variation = &"DimLabel"
	note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skill_rows.add_child(note_label)


## Die gewählten Karten (und Wegmarken) des Laufs, die für die Fertigkeit des Stabs gelten, als
## eine Quelle; leer, wenn das Fenster in keiner Welt hängt.
func _collect_card_sources() -> Array[SkillDamageSource]:
	var world := owner as DungeonWorld
	if world == null:
		return [] as Array[SkillDamageSource]
	var abilities := GameState.game_content.dungeon.abilities
	var ability_id := GameState.get_start_ability_id()
	var tags: int = abilities.get_ability_tags().get(ability_id, AbilityStats.ALL_TAGS)
	var card_effects := AbilityStats.select_applicable_upgrade_effects(
		ability_id,
		world.get_run().get_leveling().get_chosen_upgrade_ids(),
		abilities.upgrades,
		tags
	)
	# Die Wegmarken wirken wie Karten (PRD Karten, Builds und Entwicklungen 10).
	var waypoints := world.get_run().get_leveling().get_upgrades().waypoints
	card_effects.append_array(waypoints.get_effects_for(ability_id, tags))
	return [SkillDamageSource.from_effects(skill_damage_ui.cards_label, card_effects, true)]


## Der Abschnitt der Relikte (PRD_Sockel_Praegen 7.1): je Relikt Name in der Farbe der Stufe und
## die Beschreibung mit den echten Werten; doppelte und nicht passende mit Grund. Im Debug-Build
## dazu eine Zeile mit den rohen Werten der Relikte (`RunModifiers`). Ohne Relikte entfällt er.
func _add_relics() -> void:
	if _relics.relics.is_empty():
		return
	var game_content := GameState.game_content
	var visual := game_content.relics.visual
	_rows.add_child(_build_row(RunStatLine.heading(visual.run_heading)))
	for active in _relics.relics:
		var name_label := Label.new()
		name_label.text = active.relic.display_name
		if not active.is_active():
			name_label.text += (
				" (%s)"
				% (
					visual.duplicate_text
					if active.status == ActiveRelic.Status.DUPLICATE
					else visual.no_room_text
				)
			)
		name_label.add_theme_color_override(&"font_color", visual.get_tier_color(active.relic.tier))
		_rows.add_child(name_label)
		var description_label := Label.new()
		description_label.text = active.relic.describe(active.rolls_t)
		description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_rows.add_child(description_label)
		var drawback := active.relic.describe_drawback(active.rolls_t)
		if not drawback.is_empty():
			var drawback_label := Label.new()
			drawback_label.text = drawback
			drawback_label.theme_type_variation = &"DangerLabel"
			_rows.add_child(drawback_label)
	if OS.is_debug_build():
		var modifiers := RunModifiersBuilder.build({}, game_content.consumables, _relics)
		var dev_label := Label.new()
		dev_label.theme_type_variation = &"DimLabel"
		dev_label.text = (
			visual
			. dev_modifiers_format
			. format(
				{
					"choices": str(modifiers.extra_choices),
					"radius": str(modifiers.pickup_radius_percent),
					"damage": str(modifiers.ability_damage_percent),
				}
			)
		)
		_rows.add_child(dev_label)


## Der Abschnitt der Kunstwerk-Effekte: Überschrift, dann je Effekt Name und Erklärung. Ohne Effekt
## entfällt er.
func _add_artwork_effects() -> void:
	if _artwork_effects.is_empty():
		return
	_rows.add_child(_build_row(RunStatLine.heading(ui_config.artwork_heading)))
	for effect in _artwork_effects.get_effects():
		var effect_row := VBoxContainer.new()
		var name_label := Label.new()
		name_label.text = effect.display_name
		name_label.theme_type_variation = &"AccentLabel"
		effect_row.add_child(name_label)
		var description_label := Label.new()
		description_label.text = effect.describe()
		description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		effect_row.add_child(description_label)
		_rows.add_child(effect_row)


func _build_row(line: RunStatLine) -> Control:
	var name_label := Label.new()
	name_label.text = line.label
	if line.is_heading:
		name_label.theme_type_variation = &"SectionHeadingLabel"
		return name_label
	var row := HBoxContainer.new()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var value_label := Label.new()
	value_label.text = line.value_text
	value_label.theme_type_variation = &"AccentLabel"
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	return row
