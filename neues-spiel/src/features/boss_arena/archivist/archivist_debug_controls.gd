class_name ArchivistDebugControls
extends Control
## Debug-Tasten und Sprungliste im Kampf gegen den Archivar (nur im Debug-Build, PRD Boss4_Archivar,
## Abschnitt 13.1). N springt zum nächsten Abschnitt, B beginnt den laufenden neu, M öffnet und
## schließt die Liste unten rechts, C zeigt die Lösung, G macht unverwundbar. Tasten und Knöpfe
## melden nur den Wunsch; die Knöpfe nehmen keinen Fokus (Leertaste blinkt weiter). Was noch fehlt,
## ist ausgegraut. Oben links steht „Debug-Lauf“, sobald gesprungen wurde.

## Eine Taste oder ein Knopf; `section` zählt nur für `JUMP`.
signal trigger_requested(trigger: ArchivistBoss.DebugTrigger, section: ArchivistSection.Section)
## Die Taste „Spieler unverwundbar“.
signal invulnerability_toggle_requested

const ACTIONS: Dictionary[StringName, ArchivistBoss.DebugTrigger] = {
	&"debug_archivist_next_section": ArchivistBoss.DebugTrigger.NEXT_SECTION,
	&"debug_archivist_restart_section": ArchivistBoss.DebugTrigger.RESTART_SECTION,
	&"debug_archivist_show_solution": ArchivistBoss.DebugTrigger.TOGGLE_SOLUTION,
}
const JUMP_MENU_ACTION: StringName = &"debug_archivist_jump_menu"
const INVULNERABLE_ACTION: StringName = &"debug_invulnerable"
const JUMP_MENU_LABEL: String = "Sprungliste (M)"
const INVULNERABLE_LABEL: String = "Unverwundbar (G)"
## Die Knöpfe, die eine gebaute Mechanik sofort auslösen.
const MECHANIC_TRIGGERS: Dictionary[String, ArchivistBoss.DebugTrigger] = {
	"Runenfolge": ArchivistBoss.DebugTrigger.RUNES,
	"Spiegelschild": ArchivistBoss.DebugTrigger.MIRROR,
	"Zeichen": ArchivistBoss.DebugTrigger.SIGIL,
	"Arena-Schlag": ArchivistBoss.DebugTrigger.STRIKE,
}
## Die Knöpfe der fehlenden Mechaniken und die Etappe, in der sie kommen.
const MECHANICS: Dictionary[String, int] = {
	"Alle Laternen an": 7,
	"Dunkelheit an/aus": 7,
	"Labyrinth neu würfeln": 6,
}
## Abstand zum Rand des Fensters in Pixeln.
const MARGIN_PX: int = 16

var _texts: ArchivistUiConfig = null
var _menu: HBoxContainer = null
var _debug_run_label: Label = null


## Gibt die Texte. Vor dem Einhängen aufrufen.
func setup(texts: ArchivistUiConfig) -> void:
	_texts = texts


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, MARGIN_PX)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_debug_run_label = Label.new()
	_debug_run_label.text = _texts.debug_run_text
	_debug_run_label.visible = false
	_debug_run_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_debug_run_label)
	_build_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(JUMP_MENU_ACTION):
		get_viewport().set_input_as_handled()
		_toggle_menu()
		return
	if event.is_action_pressed(INVULNERABLE_ACTION):
		get_viewport().set_input_as_handled()
		invulnerability_toggle_requested.emit()
		return
	for action in ACTIONS:
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			trigger_requested.emit(ACTIONS[action], ArchivistSection.Section.OPENING)
			return


## Es wurde gesprungen: Oben links steht ab jetzt „Debug-Lauf“.
func show_debug_run() -> void:
	_debug_run_label.visible = true


func is_debug_run_shown() -> bool:
	return _debug_run_label.visible


func is_menu_open() -> bool:
	return _menu.visible


## Die Knöpfe der Abschnitte in ihrer Reihenfolge.
func get_section_buttons() -> Array[Node]:
	return _menu.get_child(1).get_children()


## Die Knöpfe der Mechaniken.
func get_mechanic_buttons() -> Array[Node]:
	return _menu.get_child(0).get_children()


## Zwei Spalten: links die Mechaniken, rechts die Abschnitte; anfangs geschlossen.
func _build_menu() -> void:
	var box := VBoxContainer.new()
	add_child(box)
	_menu = HBoxContainer.new()
	_menu.visible = false
	box.add_child(_menu)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(foot)
	_add_button(foot, JUMP_MENU_LABEL).pressed.connect(_toggle_menu)
	_add_button(foot, INVULNERABLE_LABEL).pressed.connect(invulnerability_toggle_requested.emit)
	var mechanics := _add_column()
	for mechanic in MECHANIC_TRIGGERS:
		_add_button(mechanics, mechanic).pressed.connect(
			trigger_requested.emit.bind(
				MECHANIC_TRIGGERS[mechanic], ArchivistSection.Section.OPENING
			)
		)
	for mechanic in MECHANICS:
		var coming := _texts.coming_format.format({"name": mechanic, "stage": MECHANICS[mechanic]})
		_add_button(mechanics, coming).disabled = true
	var sections := _add_column()
	for section: ArchivistSection.Section in ArchivistSection.Section.values():
		var section_name := _texts.get_section_name(section)
		if not ArchivistSection.is_built(section):
			var stage := ArchivistSection.COMING_IN_STAGE[section]
			section_name = _texts.coming_format.format({"name": section_name, "stage": stage})
		var button := _add_button(sections, section_name)
		button.disabled = not ArchivistSection.is_built(section)
		button.pressed.connect(
			trigger_requested.emit.bind(ArchivistBoss.DebugTrigger.JUMP, section)
		)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _toggle_menu() -> void:
	_menu.visible = not _menu.visible


func _add_column() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_END
	_menu.add_child(column)
	return column


func _add_button(column: BoxContainer, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = &"SecondaryButton"
	column.add_child(button)
	return button
