class_name PassiveSpecializationBar
extends PanelContainer
## Die Leiste der Meisterschaften rechts neben dem Passivbaum (PRD Berufungen und Passivbaum
## 5.4/5.9, Etappe 8): je Thema eine Karte mit Streifen in der Akzentfarbe des Themas, ihrem Zustand
## (gesperrt mit Grund, offen, gewählt, ruhend) und den drei Meisterschaften als Knöpfe mit Name,
## Wirkung und „Nur im Dungeon“. Ein Klick meldet die Wahl (`option_chosen`, Call down, signal up:
## die Seite wählt über den `GameState`). Die Kopfzeile einer Karte klappt sie auf und zu; offene
## Themen und solche mit Wahl stehen offen. Die neu gewählte Karte leuchtet kurz auf, außer mit
## „Animationen reduzieren“ oder „Blitzen verringern“. Kennt den `GameState` nicht.

## Der Spieler wählt diese Meisterschaft (nie die schon gewählte).
signal option_chosen(theme_id: StringName, option_id: StringName)

@export var ui_config: PassiveTreeUiConfig

## Vom Spieler auf- oder zugeklappte Themen (Thema -> offen); sonst gilt der Zustand.
var _expanded: Dictionary[StringName, bool] = {}
## Das Thema, dessen Wahl gerade gemeldet wurde; seine Karte leuchtet beim nächsten Zeigen auf.
var _flash_theme_id: StringName = &""
var _choices: Dictionary[String, String] = {}

@onready var _title_label: Label = %SpecializationTitleLabel
@onready var _hint_label: Label = %SpecializationHintLabel
@onready var _theme_list: VBoxContainer = %SpecializationThemeList


func _ready() -> void:
	custom_minimum_size.x = ui_config.specialization_bar_min_width
	_title_label.text = ui_config.specialization_title_text
	_hint_label.text = ui_config.specialization_hint_text


## Baut die Karten für diese vergebenen Knoten und Wahlen neu.
func show_specializations(
	config: PassiveTreeConfig, allocated_ids: PackedStringArray, choices: Dictionary[String, String]
) -> void:
	_choices = choices
	for old_card in _theme_list.get_children():
		_theme_list.remove_child(old_card)
		old_card.queue_free()
	for theme in config.specialization_themes:
		if theme == null:
			continue
		var is_open := PassiveSpecializations.is_theme_open(config, allocated_ids, theme.id)
		var chosen := PassiveSpecializations.get_chosen_option(config, choices, theme.id)
		var card := _build_card(theme, is_open, chosen, _notable_names(config, theme.id))
		_theme_list.add_child(card)
		if theme.id == _flash_theme_id:
			_flash(card)


func _build_card(
	theme: PassiveSpecializationThemeDef,
	is_open: bool,
	chosen: PassiveSpecializationDef,
	notable_names: PackedStringArray
) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Theme_%s" % theme.id
	var style := StyleBoxFlat.new()
	style.bg_color = ui_config.specialization_card_color
	style.border_color = theme.accent_color
	style.border_width_left = ui_config.specialization_accent_width
	style.set_content_margin_all(8.0)
	style.content_margin_left = 8.0 + ui_config.specialization_accent_width
	card.add_theme_stylebox_override(&"panel", style)
	var box := VBoxContainer.new()
	box.theme_type_variation = &"TightVBox"
	card.add_child(box)
	var options := VBoxContainer.new()
	options.name = "Options"
	options.theme_type_variation = &"TightVBox"
	options.visible = _expanded.get(theme.id, is_open or chosen != null)
	var header := Button.new()
	header.name = "Header"
	header.text = theme.display_name
	header.theme_type_variation = &"SectionToggleButton"
	header.alignment = HORIZONTAL_ALIGNMENT_LEFT
	header.icon = (
		ui_config.specialization_expanded_icon
		if options.visible
		else ui_config.specialization_collapsed_icon
	)
	header.pressed.connect(_toggle.bind(theme.id, options, header))
	box.add_child(header)
	var state := Label.new()
	state.name = "State"
	state.theme_type_variation = &"DimLabel"
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	state.text = _state_text(is_open, chosen)
	box.add_child(state)
	if not is_open:
		# Auch an der Kopfzeile: Ein Knopf fängt die Maus und zeigt sonst den Infokasten der Karte nicht.
		card.tooltip_text = ui_config.specialization_locked_tooltip_format.format(
			{"names": ", ".join(notable_names)}
		)
		header.tooltip_text = card.tooltip_text
	for option in theme.options:
		if option != null:
			options.add_child(_build_option(theme, option, is_open, option == chosen))
	box.add_child(options)
	return card


func _state_text(is_open: bool, chosen: PassiveSpecializationDef) -> String:
	if chosen != null and is_open:
		return ui_config.specialization_chosen_format.format({"name": chosen.display_name})
	if chosen != null:
		return ui_config.specialization_dormant_format.format({"name": chosen.display_name})
	if is_open:
		return ui_config.specialization_open_text
	return ui_config.specialization_locked_text


func _build_option(
	theme: PassiveSpecializationThemeDef,
	option: PassiveSpecializationDef,
	is_open: bool,
	is_chosen: bool
) -> Button:
	var button := Button.new()
	button.name = "Option_%s" % option.id
	button.theme_type_variation = &"SecondaryButton"
	button.toggle_mode = true
	button.button_pressed = is_chosen
	button.disabled = not is_open
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var lines := PackedStringArray([option.display_name, option.get_description()])
	if option.dungeon_only:
		lines.append(ui_config.specialization_dungeon_only_text)
	button.text = "\n".join(lines)
	if is_chosen:
		var chosen_style := StyleBoxFlat.new()
		chosen_style.bg_color = ui_config.specialization_chosen_color
		chosen_style.border_color = theme.accent_color
		chosen_style.set_border_width_all(ui_config.specialization_chosen_border_width)
		chosen_style.set_corner_radius_all(6)
		chosen_style.set_content_margin_all(10.0)
		for style_name: StringName in [
			&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"
		]:
			button.add_theme_stylebox_override(style_name, chosen_style)
	button.pressed.connect(_on_option_pressed.bind(theme.id, option.id, button))
	return button


func _on_option_pressed(theme_id: StringName, option_id: StringName, button: Button) -> void:
	if _choices.get(String(theme_id), "") == String(option_id):
		# Die gewählte bleibt gewählt (ein Toggle-Knopf ließe sich sonst abwählen).
		button.set_pressed_no_signal(true)
		return
	_flash_theme_id = theme_id
	# Eine Wahl baut die Karten mehrmals im selben Bild neu (Signal und Meldung der Seite): Jede
	# davon leuchtet; vergessen wird das Thema erst danach.
	_forget_flash.call_deferred()
	option_chosen.emit(theme_id, option_id)


func _forget_flash() -> void:
	_flash_theme_id = &""


func _toggle(theme_id: StringName, options: Control, header: Button) -> void:
	options.visible = not options.visible
	_expanded[theme_id] = options.visible
	header.icon = (
		ui_config.specialization_expanded_icon
		if options.visible
		else ui_config.specialization_collapsed_icon
	)


## Die Namen der großen Knoten eines Themas (Infokasten eines gesperrten Themas).
func _notable_names(config: PassiveTreeConfig, theme_id: StringName) -> PackedStringArray:
	var names := PackedStringArray()
	for cluster in config.clusters:
		if cluster != null and cluster.specialization_theme == theme_id:
			names.append(cluster.notable_name)
	return names


## Die neu gewählte Karte leuchtet kurz auf.
func _flash(card: Control) -> void:
	if InterfaceService.is_motion_reduced() or InterfaceService.is_flashing_reduced():
		return
	var motion := InterfaceService.get_motion()
	# Halb so hell wie ein Knoten im Baum: Die Karte ist groß.
	var brightness := 1.0 + (motion.flash_brightness - 1.0) * 0.5
	card.modulate = Color(brightness, brightness, brightness, 1.0)
	create_tween().tween_property(card, "modulate", Color.WHITE, motion.flash_duration_s)
