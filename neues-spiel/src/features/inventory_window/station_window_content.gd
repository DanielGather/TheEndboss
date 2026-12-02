class_name StationWindowContent
extends VBoxContainer
## Gemeinsamer Teil der Fenster der Stationen (Schmelzofen, Schmiede): Sie bauen aus den Fächern der
## Station je ein `BagWindowContent` mit eigenem Raster (in der Reihe `%CompartmentsRow`), melden
## Kurzmeldungen (`toast_requested`) und sagen, wenn die Station nicht mehr im Lager liegt
## (`station_gone`). Die Fenster ändern nichts selbst: Ihre Knöpfe rufen Aktionen des `GameState`.
##
## Wer ein Fenster einhängt, ruft erst `setup` auf (vor dem Einhängen in den Baum) und verbindet die
## Signale der Raster (`get_boards`). Die Unterklasse überschreibt `_refresh` und ruft in `_ready`
## `_connect_refresh` auf.

## Eine Kurzmeldung soll erscheinen.
signal toast_requested(message: String)
## Die Station gibt es nicht mehr im Lager; das Fenster soll zugehen.
signal station_gone(station_instance_id: String)

const RecipePickerScene = preload("res://src/ui/recipe_picker.tscn")
const QualityInfoBoxScene = preload("res://src/ui/quality_info_box.tscn")

## Mindestgröße des "i" in Pixeln (Bedienbarkeit: mindestens 44, wie im Dungeon).
const QUALITY_INFO_BUTTON_MIN_SIZE_PX: float = 44.0

## Das Fach: der Inhalt eines Taschen-Fensters (`BagWindowContent`), hier mit eigener Überschrift.
@export var compartment_scene: PackedScene

## Die Instanz-ID der Station, deren Inhalt gezeigt wird.
var station_instance_id: String = ""

var _compartment_contents: Array[BagWindowContent] = []
var _recipe_picker: RecipePicker = null
var _quality_info_popup: PopupPanel = null


## Legt fest, welche Station gezeigt wird, und baut ihre Fächer. Vor dem Einhängen in den Baum
## aufrufen.
func setup(new_station_instance_id: String) -> void:
	station_instance_id = new_station_instance_id
	var station_def := _find_station_def()
	if station_def == null:
		return
	var compartments_row := get_node("%CompartmentsRow") as HBoxContainer
	for compartment in station_def.compartments:
		var compartment_content := compartment_scene.instantiate() as BagWindowContent
		compartment_content.setup(
			ContainerIds.of_compartment(station_instance_id, compartment.id), compartment.caption
		)
		compartment_content.bag_gone.connect(_on_compartment_gone)
		compartments_row.add_child(compartment_content)
		_compartment_contents.append(compartment_content)


## Die Raster der Fächer (auch vor dem Einhängen in den Baum).
func get_boards() -> Array[ItemGridBoard]:
	var boards: Array[ItemGridBoard] = []
	for compartment_content in _compartment_contents:
		boards.append(compartment_content.get_board())
	return boards


## Die Rezeptübersicht dieses Fensters, oder null, solange sie noch nie geöffnet wurde.
func get_recipe_picker() -> RecipePicker:
	return _recipe_picker


## Öffnet die Rezeptübersicht mit diesen Rezepten; `on_chosen` bekommt die ID des gewählten,
## `selected_recipe_id` (das gerade gewählte) bekommt beim Öffnen den Fokus. Die Übersicht entsteht
## erst beim ersten Öffnen: Ein Unterfenster, das schon im Baum hängt, bläht sonst das Fenster der
## Station auf.
func _open_recipe_picker(
	choices: Array[RecipeChoice], on_chosen: Callable, selected_recipe_id: String = ""
) -> void:
	if _recipe_picker == null:
		_recipe_picker = RecipePickerScene.instantiate() as RecipePicker
		add_child(_recipe_picker)
		_recipe_picker.recipe_chosen.connect(on_chosen)
	_recipe_picker.open_with(choices, selected_recipe_id)


## Das "i" der Qualität (PRD Crafting-Qualität 7.1): beim Darüberfahren die Übersicht der
## Qualitätsstufen und Kunstwerk-Effekte (`QualityInfoBox`, kompakt ohne Effekt-Erklärungen), per
## Klick als Fenster mit allen Erklärungen. `skill` ist der
## Beruf der Station (Level und Mitleids-Zähler). Die Unterklasse hängt es in ihre Knopfreihe, an
## die Stelle `index` (-1 = ans Ende; der Stationsrahmen will die Hauptaktion ganz rechts).
func _add_quality_info_button(
	parent: Control, skill: Skills.SkillType, index: int = -1
) -> InfoButton:
	var quality_config := GameState.game_content.quality_config
	var button := InfoButton.new()
	button.name = "QualityInfoButton"
	button.text = quality_config.info_button_text
	button.tooltip_text = quality_config.info_title
	button.custom_minimum_size = Vector2.ONE * QUALITY_INFO_BUTTON_MIN_SIZE_PX
	button.tooltip_factory = _build_quality_info_box.bind(skill, true)
	button.pressed.connect(_on_quality_info_pressed.bind(skill))
	parent.add_child(button)
	if index >= 0:
		parent.move_child(button, index)
	return button


## Das Fenster der Qualitäts-Übersicht, oder null, solange es noch nie geöffnet wurde.
func get_quality_info_popup() -> PopupPanel:
	return _quality_info_popup


## Das Level des gewählten Rezepts, wenn die Box seine Chancen zeigen soll; sonst
## `QualityInfoBox.NO_RECIPE` (nur die Zuschläge). Die Unterklasse überschreibt es.
func _get_quality_info_recipe_level() -> int:
	return QualityInfoBox.NO_RECIPE


## Die Kunstwerk-Effekte dieser Station; Standard: die des Juweliers.
func _get_quality_info_effect_pool() -> ArtworkEffectPool:
	return GameState.game_content.artwork_effect_pool


## Die Rahmen-Typen, die das "i" zeigt; Standard: keine. Der Juwelier überschreibt es.
func _get_quality_info_frame_types() -> FrameTypeConfig:
	return null


func _build_quality_info_box(skill: Skills.SkillType, is_compact: bool = false) -> Control:
	var box := QualityInfoBoxScene.instantiate() as QualityInfoBox
	box.is_compact = is_compact
	box.ready.connect(
		box.show_info.bind(
			GameState.game_content,
			GameState.save_data.skills.get_progress(skill).level,
			_get_quality_info_recipe_level(),
			GameState.get_quality_pity(skill),
			_get_quality_info_effect_pool(),
			_get_quality_info_frame_types()
		)
	)
	return box


func _on_quality_info_pressed(skill: Skills.SkillType) -> void:
	if _quality_info_popup == null:
		_quality_info_popup = PopupPanel.new()
		# Deckender Hintergrund wie im Regeln-Fenster, sonst ist die Schrift schlecht lesbar.
		_quality_info_popup.theme_type_variation = &"RulesWindowPanel"
		add_child(_quality_info_popup)
	for old_scroll in _quality_info_popup.get_children():
		_quality_info_popup.remove_child(old_scroll)
		old_scroll.queue_free()
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(_build_quality_info_box(skill))
	_quality_info_popup.add_child(scroll)
	_quality_info_popup.popup_centered_ratio(
		GameState.game_content.quality_config.info_popup_screen_ratio
	)


## Liest den Stand neu und zeigt ihn. Die Unterklasse überschreibt es.
func _refresh() -> void:
	pass


## Ruft `_refresh` bei jeder Änderung auf, die die Anzeige betrifft.
func _connect_refresh() -> void:
	GameState.grid_changed.connect(_refresh)
	GameState.skill_changed.connect(_refresh.unbind(1))
	GameState.load_state_changed.connect(_refresh.unbind(1))


func _find_station_def() -> StationItemDef:
	if not GameState.has_game():
		return null
	var station_entry := GameState.save_data.holdings.find_entry(station_instance_id)
	if station_entry == null:
		return null
	return GameState.game_content.get_item(station_entry.item_id) as StationItemDef


func _get_container_id(station_def: StationItemDef, role: StationCompartmentDef.Role) -> String:
	var compartment := station_def.get_compartment_by_role(role)
	return ContainerIds.of_compartment(station_instance_id, compartment.id)


func _count_items(entries: Array[GridItemEntry]) -> int:
	var total := 0
	for container_entry in entries:
		total += container_entry.count
	return total


func _on_compartment_gone(_container_id: String) -> void:
	station_gone.emit(station_instance_id)
