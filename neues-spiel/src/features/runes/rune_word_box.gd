class_name RuneWordBox
extends VBoxContainer
## Die Runenwörter im Runen-Fenster (PRD Zauber, Auslöser, Runenwörter 6.2 und 6.4, Etappe 15): je
## Wort im Stab eine Zeile mit Name und Stufe in seiner Farbe (lesbar aufgehellt, Regel 14), eine
## leuchtende Linie mit Schein, die seine Plätze in der Reihe der Unterstützungs-Plätze verbindet,
## der Hinweis nach dem Entdecken oder Lesen (verschwindet nach `word_note_visible_s`) und der
## Knopf „Runentafel lesen“ in der Farbe der Tafel, der auch ohne Stab zu sehen ist.
##
## Beim ersten Bilden eines Worts (`GameState.rune_words_discovered`) pulsiert sein Schein, Funken
## in seiner Farbe sprühen am Hinweis und ein Ton spielt, nur in einem sichtbaren Fenster und
## einmal je Meldung. „Blitzen verringern“ dämpft den Puls, „Bewegung verringern“ lässt die Funken
## weg. Werte aus der `RuneUiConfig`, Texte der Tafel aus der `RuneTabletConfig`.

const ICON_CONFIG: ItemIconConfig = preload("res://src/config/item_icon_config.tres")

var _word_labels: Array[Label] = []
var _words_column: VBoxContainer = null
var _note_label: Label = null
var _note_timer: Timer = null
var _tablet_button: Button = null
## Die Reihe der Unterstützungs-Plätze, auf deren Fläche die Linien liegen.
var _slots_row: Control = null
## Je Wort im Stab seine Plätze (Knöpfe), Plätze als Nummern und seine Farbe.
var _link_slots: Array[Array] = []
var _linked_indices: Array[Array] = []
var _link_colors: PackedColorArray = PackedColorArray()
var _link_word_ids: Array[StringName] = []
## Stärke des Pulses (1 = eben entdeckt, 0 = ruhig) und die Wörter, die pulsieren.
var _pulse: float = 0.0
var _pulse_word_ids: Array[StringName] = []
var _pulse_tween: Tween = null
var _burst_count: int = 0


func _ready() -> void:
	_words_column = VBoxContainer.new()
	_words_column.theme_type_variation = &"TightVBox"
	add_child(_words_column)
	_note_label = Label.new()
	_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_label.visible = false
	add_child(_note_label)
	_note_timer = Timer.new()
	_note_timer.one_shot = true
	_note_timer.timeout.connect(_hide_note)
	add_child(_note_timer)
	_tablet_button = Button.new()
	_tablet_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tablet_button.visible = false
	_tablet_button.pressed.connect(_on_tablet_pressed)
	add_child(_tablet_button)


## Zeigt die Wörter von `loadout` (`null` = keine) und verbindet ihre Plätze `slots` (Plätze der
## Unterstützungs-Runen von links nach rechts) auf der Reihe `slots_row`.
func show_words(loadout: StaffLoadout, slots: Array[RuneSlotButton], slots_row: Control) -> void:
	_attach_row(slots_row)
	for old_label in _word_labels:
		_words_column.remove_child(old_label)
		old_label.queue_free()
	_word_labels.clear()
	_link_slots.clear()
	_linked_indices.clear()
	_link_colors = PackedColorArray()
	_link_word_ids.clear()
	if loadout != null and GameState.has_game():
		var ui := GameState.game_content.runes.ui
		for loadout_word in loadout.rune_words:
			_add_word(loadout_word, slots, ui)
	_words_column.visible = not _word_labels.is_empty()
	if _slots_row != null:
		_slots_row.queue_redraw()


## Der Knopf der Runentafel, wenn eine in Taschen oder Lager liegt.
func show_tablet_button() -> void:
	var tablet := _get_tablet()
	var count := GameState.save_data.holdings.count_of(tablet.item_id) if tablet != null else 0
	_tablet_button.visible = count > 0
	if count <= 0:
		return
	var ui := GameState.game_content.runes.ui
	_tablet_button.custom_minimum_size.y = ui.list_row_height_px
	_tablet_button.text = tablet.read_button_format.format({"count": str(count)})
	_tablet_button.tooltip_text = tablet.read_button_tooltip
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_focus_color"]:
		_tablet_button.add_theme_color_override(color_name, tablet.accent_color)
	var tablet_item := GameState.game_content.get_item(tablet.item_id)
	var icon_def := ICON_CONFIG.get_icon(tablet_item.icon_ref) if tablet_item != null else null
	_tablet_button.icon = icon_def.texture if icon_def != null else null


## Meldet neu entdeckte Wörter: Hinweis, und in einem sichtbaren Fenster Puls, Funken und Ton.
func announce(word_ids: Array[StringName]) -> void:
	if not GameState.has_game():
		return
	var words := GameState.game_content.runes.words
	var names: PackedStringArray = []
	var first_color := Color.WHITE
	for word_id in word_ids:
		var word := words.get_word(word_id)
		if word == null:
			continue
		if names.is_empty():
			first_color = word.accent_color
		names.append(word.display_name)
	if names.is_empty():
		return
	var ui := GameState.game_content.runes.ui
	show_note(ui.rune_word_discovered_format.format({"name": ", ".join(names)}))
	if not is_visible_in_tree():
		return
	AudioService.play(ui.word_discovered_sound)
	_start_pulse(word_ids, ui)
	if not InterfaceService.is_motion_reduced():
		_burst(first_color, ui, word_ids)


## Zeigt einen Hinweis; er verschwindet nach `word_note_visible_s`.
func show_note(text: String) -> void:
	_note_label.text = text
	_note_label.visible = not text.is_empty()
	if text.is_empty() or not GameState.has_game():
		_note_timer.stop()
		return
	_note_timer.start(GameState.game_content.runes.ui.word_note_visible_s)


## Die Zeilen der Wörter (leer, wenn keins steht).
func get_words_text() -> String:
	var lines: PackedStringArray = []
	for label in _word_labels:
		lines.append(label.text)
	return "\n".join(lines)


func get_word_labels() -> Array[Label]:
	return _word_labels


## Der Hinweis nach dem Entdecken eines Worts oder dem Lesen einer Tafel (leer = keiner).
func get_note_text() -> String:
	return _note_label.text if _note_label.visible else ""


func get_note_timer() -> Timer:
	return _note_timer


## Der Knopf „Runentafel lesen“ (nur sichtbar mit einer Tafel im Besitz).
func get_tablet_button() -> Button:
	return _tablet_button


## Je Wort die Nummern seiner Plätze, die eine Linie verbindet.
func get_linked_slots() -> Array[Array]:
	return _linked_indices


## Je Wort die Farbe seiner Linie.
func get_link_colors() -> PackedColorArray:
	return _link_colors


## Wie oft der Entdeckungs-Effekt Funken gesprüht hat.
func get_burst_count() -> int:
	return _burst_count


## Pulsiert gerade der Schein eines eben entdeckten Worts?
func is_pulsing() -> bool:
	return _pulse > 0.0


func _add_word(
	loadout_word: LoadoutRuneWord, slots: Array[RuneSlotButton], ui: RuneUiConfig
) -> void:
	var word := loadout_word.word
	var label := Label.new()
	label.text = ui.rune_word_line_format.format(
		{"name": word.display_name, "level": str(loadout_word.level)}
	)
	label.tooltip_text = word.description
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.add_theme_color_override(
		&"font_color",
		ColorContrast.readable(word.accent_color, ui.text_background_color, ui.min_text_contrast)
	)
	_words_column.add_child(label)
	_word_labels.append(label)
	var word_slots: Array[RuneSlotButton] = []
	var indices: Array[int] = []
	for slot_index in loadout_word.slot_indices:
		if slot_index < slots.size():
			word_slots.append(slots[slot_index])
			indices.append(slot_index)
	_link_slots.append(word_slots)
	_linked_indices.append(indices)
	_link_colors.append(word.accent_color)
	_link_word_ids.append(word.id)


func _attach_row(slots_row: Control) -> void:
	if slots_row == _slots_row:
		return
	if _slots_row != null and _slots_row.draw.is_connected(_draw_links):
		_slots_row.draw.disconnect(_draw_links)
	_slots_row = slots_row
	if _slots_row == null:
		return
	_slots_row.draw.connect(_draw_links)
	var container := _slots_row as Container
	if container != null:
		container.sort_children.connect(_slots_row.queue_redraw)


## Unter den Plätzen (die Reihe zeichnet vor ihren Kindern): je Wort ein leuchtender Rand um jeden
## seiner Plätze und eine Linie von Mitte zu Mitte, sichtbar in den Lücken.
func _draw_links() -> void:
	if not GameState.has_game():
		return
	var ui := GameState.game_content.runes.ui
	for link_index in _link_slots.size():
		var rects := _get_slot_rects(_link_slots[link_index])
		if rects.is_empty():
			continue
		var color := _link_colors[link_index]
		var pulse := _pulse if _pulse_word_ids.has(_link_word_ids[link_index]) else 0.0
		var glow := Color(color, clampf(ui.word_link_glow_alpha * (1.0 + 2.0 * pulse), 0.0, 1.0))
		var halo := ui.word_link_halo_px * (1.0 + pulse)
		var first := rects[0].get_center()
		var last := rects[rects.size() - 1].get_center()
		_slots_row.draw_line(first, last, glow, ui.word_link_width_px * 3.0, true)
		_slots_row.draw_line(first, last, color, ui.word_link_width_px, true)
		for rect in rects:
			_slots_row.draw_rect(rect.grow(halo * 2.0), glow, false, ui.word_link_width_px)
			_slots_row.draw_rect(
				rect.grow(halo), color, false, maxf(1.0, ui.word_link_width_px * 0.6)
			)


## Die Flächen der Plätze in den Koordinaten der Reihe (Platz in seiner Spalte, Spalte in der
## Reihe).
func _get_slot_rects(slots: Array) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for slot: RuneSlotButton in slots:
		if not is_instance_valid(slot) or slot.get_parent() == null:
			continue
		var column := slot.get_parent() as Control
		rects.append(Rect2(column.position + slot.position, slot.size))
	return rects


func _start_pulse(word_ids: Array[StringName], ui: RuneUiConfig) -> void:
	_pulse_word_ids = word_ids.duplicate()
	var strength := 1.0
	if InterfaceService.is_flashing_reduced():
		strength = ui.word_discovery_reduced_pulse
	if _pulse_tween != null:
		_pulse_tween.kill()
	_set_pulse(strength)
	_pulse_tween = create_tween()
	_pulse_tween.tween_method(_set_pulse, strength, 0.0, ui.word_discovery_pulse_s)


func _set_pulse(strength: float) -> void:
	_pulse = strength
	if _slots_row != null:
		_slots_row.queue_redraw()


## Zählt den Effekt und lässt die Funken ein Bild später sprühen, wenn Hinweis und Plätze geordnet
## sind: am Hinweis und entlang der Linie jedes Worts, das im Stab steht.
func _burst(color: Color, ui: RuneUiConfig, word_ids: Array[StringName]) -> void:
	_burst_count += 1
	await get_tree().process_frame
	if is_instance_valid(_note_label) and _note_label.is_visible_in_tree():
		# Nur über dem Text, nicht über der ganzen Breite der Zeile.
		var font := _note_label.get_theme_font(&"font")
		var font_size := _note_label.get_theme_font_size(&"font_size")
		var text_width := font.get_string_size(_note_label.text, 0, -1, font_size).x
		var area := Rect2(
			Vector2.ZERO, Vector2(minf(text_width, _note_label.size.x), _note_label.size.y)
		)
		_emit_sparks(_note_label, area, color, ui)
	if _slots_row == null or not is_instance_valid(_slots_row):
		return
	for link_index in _link_slots.size():
		if not word_ids.has(_link_word_ids[link_index]):
			continue
		var rects := _get_slot_rects(_link_slots[link_index])
		if rects.is_empty():
			continue
		var area := rects[0].merge(rects[rects.size() - 1])
		_emit_sparks(_slots_row, area, _link_colors[link_index], ui)


## Ein Stoß Funken über der Fläche `area` von `host`, die aufsteigen und verblassen.
func _emit_sparks(host: CanvasItem, area: Rect2, color: Color, ui: RuneUiConfig) -> void:
	var sparks := CPUParticles2D.new()
	sparks.one_shot = true
	sparks.explosiveness = 0.85
	sparks.amount = ui.word_burst_amount
	sparks.lifetime = ui.word_burst_lifetime_s
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = area.size * 0.5
	sparks.position = area.get_center()
	sparks.direction = Vector2.UP
	sparks.spread = 70.0
	sparks.gravity = Vector2(0.0, ui.word_burst_speed_px.x)
	sparks.initial_velocity_min = ui.word_burst_speed_px.x
	sparks.initial_velocity_max = ui.word_burst_speed_px.y
	sparks.scale_amount_min = 2.5
	sparks.scale_amount_max = 4.5
	var fade := Gradient.new()
	fade.set_color(0, Color(color.lightened(0.25), 1.0))
	fade.set_color(1, Color(color, 0.0))
	sparks.color_ramp = fade
	sparks.finished.connect(sparks.queue_free)
	host.add_child(sparks)
	sparks.emitting = true


func _hide_note() -> void:
	_note_label.visible = false


func _on_tablet_pressed() -> void:
	var read := GameState.read_rune_tablet()
	var tablet := _get_tablet()
	if read.is_ok:
		show_note((read as RuneTabletRead).describe(GameState.game_content))
	elif read.code == ErrorCodes.RUNE_TABLET_NOTHING_TO_REVEAL and tablet != null:
		show_note(tablet.nothing_to_reveal_text)
	else:
		show_note(read.message)
	show_tablet_button()


func _get_tablet() -> RuneTabletConfig:
	if not GameState.has_game() or GameState.game_content.runes == null:
		return null
	var words := GameState.game_content.runes.words
	return words.tablet if words != null else null
