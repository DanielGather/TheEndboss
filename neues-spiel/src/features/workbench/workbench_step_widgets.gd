class_name WorkbenchStepWidgets
extends RefCounted
## Bausteine der Schritte mit Boss-Ressource (Item-Umbau Teil 3): Überschriften, eine Liste von
## Umschalt-Knöpfen (Plätze, Optionen) und Affix-Plätze als Text wie in der Werkbank.


## Die Affix-Plätze dieses Stücks als Text wie in der Werkbank: "Leben +31 (T2, 30–39)", mit
## Qualität und Rahmen des Stücks (`instance_id`); ohne Grundwert.
static func describe_places(instance_id: String, piece: ItemAffixes) -> Array[String]:
	var texts: Array[String] = []
	if piece == null:
		return texts
	for rolled in piece.affixes:
		texts.append(describe_rolled(instance_id, rolled))
	return texts


## Ein Platz als Text wie in der Werkbank, mit Qualität und Rahmen des Stücks `instance_id`.
static func describe_rolled(instance_id: String, rolled: RolledAffix) -> String:
	var content := GameState.game_content
	var line := GearAffixLines.build_line(
		rolled,
		false,
		content.gear_affixes,
		content.quality_config.get_stat_factor(
			ItemQuality.get_tier(GameState.save_data.item_qualities, instance_id)
		),
		GameState.get_frame_bonus_of(instance_id)
	)
	if line == null:
		return String(rolled.affix_id)
	return " ".join(PackedStringArray([line.text, line.tier_text])).strip_edges()


## Eine Überschrift über einer Wahl im Schritt.
static func add_heading(box: Container, text: String) -> void:
	var heading := Label.new()
	heading.text = text.to_upper()
	heading.theme_type_variation = &"SectionHeadingLabel"
	box.add_child(heading)


## Füllt `list` mit einem Umschalt-Knopf je Text (gewählt: `selected`); ein Klick ruft
## `on_pressed` mit dem Index. Vorhandene Knöpfe werden wiederverwendet.
static func fill_choice_buttons(
	list: VBoxContainer, texts: Array[String], selected: int, on_pressed: Callable
) -> void:
	var buttons := list.get_children()
	for index in maxi(texts.size(), buttons.size()):
		if index >= texts.size():
			(buttons[index] as Button).visible = false
			continue
		var button: Button = null
		if index < buttons.size():
			button = buttons[index] as Button
		else:
			button = Button.new()
			button.toggle_mode = true
			button.theme_type_variation = &"SecondaryButton"
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.pressed.connect(func() -> void: on_pressed.call(button.get_index()))
			list.add_child(button)
		button.text = texts[index]
		button.visible = true
		button.disabled = false
		button.set_pressed_no_signal(index == selected)


## Die Texte der sichtbaren Knöpfe in `list` (für Tests).
static func get_button_texts(list: VBoxContainer) -> Array[String]:
	var texts: Array[String] = []
	if list == null:
		return texts
	for child in list.get_children():
		if (child as Button).visible:
			texts.append((child as Button).text)
	return texts
