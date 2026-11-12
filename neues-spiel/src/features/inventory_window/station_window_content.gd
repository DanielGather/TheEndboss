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

## Das Fach: der Inhalt eines Taschen-Fensters (`BagWindowContent`), hier mit eigener Überschrift.
@export var compartment_scene: PackedScene

## Die Instanz-ID der Station, deren Inhalt gezeigt wird.
var station_instance_id: String = ""

var _compartment_contents: Array[BagWindowContent] = []
var _recipe_picker: RecipePicker = null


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


## Öffnet die Rezeptübersicht mit diesen Rezepten; `on_chosen` bekommt die ID des gewählten. Die
## Übersicht entsteht erst beim ersten Öffnen: Ein Unterfenster, das schon im Baum hängt, bläht
## sonst das Fenster der Station auf.
func _open_recipe_picker(choices: Array[RecipeChoice], on_chosen: Callable) -> void:
	if _recipe_picker == null:
		_recipe_picker = RecipePickerScene.instantiate() as RecipePicker
		add_child(_recipe_picker)
		_recipe_picker.recipe_chosen.connect(on_chosen)
	_recipe_picker.open_with(choices)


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
