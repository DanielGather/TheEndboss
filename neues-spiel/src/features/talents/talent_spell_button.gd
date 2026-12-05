class_name TalentSpellButton
extends Button
## Ein Eintrag der Zauber-Leiste im Talente-Screen (PRD Talentbäume der Zauber 8): Name des Zaubers,
## darunter seine Kills und der nächste Rang (oder „Talente folgen“ ohne Baum), links ein Streifen
## in seiner Akzentfarbe (Regel 14), beim gewählten Eintrag doppelt so breit. Ein Zauber, dessen
## Fertigkeits-Rune der Spieler noch nie hatte, steht gesperrt mit Schloss und „???“ da, in
## neutralem Grau statt seiner Farbe, damit sie ihn nicht verrät. Kennt den `GameState` nicht:
## Der Screen gibt den Eintrag herein.

## Der Zauber des Eintrags (`TalentSpellEntry.ability_id`).
var ability_id: StringName = &""

var _ui_config: MasteryUiConfig
var _stripe: ColorRect
var _content: MarginContainer
var _name_label: Label
var _kills_label: Label
var _rank_label: Label


## Baut die Teile; einmal vor dem Einhängen.
func setup(ui_config: MasteryUiConfig) -> void:
	_ui_config = ui_config
	toggle_mode = true
	theme_type_variation = &"SecondaryButton"
	clip_contents = true
	_stripe = ColorRect.new()
	_stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stripe.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	add_child(_stripe)
	_content = MarginContainer.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var padding := roundi(ui_config.spell_entry_padding_px)
	_content.add_theme_constant_override(
		&"margin_left", padding + roundi(2.0 * ui_config.spell_accent_width_px)
	)
	_content.add_theme_constant_override(&"margin_right", padding)
	_content.add_theme_constant_override(&"margin_top", padding)
	_content.add_theme_constant_override(&"margin_bottom", padding)
	add_child(_content)
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.theme_type_variation = &"TightVBox"
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	_content.add_child(lines)
	_name_label = _add_line(lines, &"")
	_kills_label = _add_line(lines, &"HintLabel")
	_rank_label = _add_line(lines, &"HintLabel")
	_content.minimum_size_changed.connect(_fit_height)
	toggled.connect(func(_is_pressed: bool) -> void: _update_stripe_width())


## Zeigt diesen Zauber; `is_selected` = sein Baum ist gerade zu sehen.
func show_entry(entry: TalentSpellEntry, is_selected: bool) -> void:
	ability_id = entry.ability_id
	disabled = not entry.is_known
	set_pressed_no_signal(is_selected)
	_stripe.color = entry.accent_color if entry.is_known else _ui_config.locked_color
	_name_label.theme_type_variation = &"" if entry.is_known else &"DimLabel"
	_rank_label.visible = entry.is_known
	if not entry.is_known:
		_name_label.text = "%s %s" % [_ui_config.lock_symbol, _ui_config.unknown_spell_name]
		_kills_label.text = _ui_config.unknown_spell_text
		tooltip_text = _ui_config.unknown_spell_tooltip
	else:
		_name_label.text = entry.display_name
		var kills := entry.progress.total_kills
		var kills_format := CountText.pick(
			kills, _ui_config.kills_one_format, _ui_config.kills_format
		)
		_kills_label.text = kills_format.format(
			{"kills": GermanNumberFormat.format_whole_number(kills)}
		)
		_rank_label.text = _describe_next_rank(entry)
		tooltip_text = "%s\n%s · %s" % [entry.display_name, _kills_label.text, _rank_label.text]
	_update_stripe_width()
	_fit_height()


## Die erste Zeile (Name oder Schloss mit „???“).
func get_name_text() -> String:
	return _name_label.text


## Die zweite Zeile (Kills oder warum der Zauber verdeckt ist).
func get_kills_text() -> String:
	return _kills_label.text


## Die dritte Zeile (nächster Rang); leer bei einem verdeckten Zauber.
func get_rank_text() -> String:
	return _rank_label.text if _rank_label.visible else ""


## Die Farbe des Streifens am linken Rand.
func get_accent_color() -> Color:
	return _stripe.color


func _describe_next_rank(entry: TalentSpellEntry) -> String:
	if not entry.has_tree():
		return _ui_config.spell_pending_text
	if entry.get_next_rank() == 0:
		return _ui_config.spell_all_ranks_text
	return (
		_ui_config
		. spell_next_rank_format
		. format(
			{
				"rank": entry.get_next_rank(),
				"threshold": GermanNumberFormat.format_whole_number(entry.get_next_rank_kills()),
			}
		)
	)


func _add_line(lines: VBoxContainer, variation: StringName) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.theme_type_variation = variation
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(label)
	return label


func _update_stripe_width() -> void:
	var factor := 2.0 if button_pressed else 1.0
	_stripe.offset_right = _ui_config.spell_accent_width_px * factor


## Der Eintrag ist so hoch wie seine zwei Zeilen, mindestens `spell_entry_min_height_px`.
func _fit_height() -> void:
	custom_minimum_size.y = maxf(
		_ui_config.spell_entry_min_height_px, _content.get_combined_minimum_size().y
	)
