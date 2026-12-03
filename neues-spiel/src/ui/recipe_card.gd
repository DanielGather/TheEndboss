class_name RecipeCard
extends PanelContainer
## Eine Karte der Rezeptübersicht: ein `RecipeInfo` in einem Kasten, der sich beim Darüberfahren
## hervorhebt und beim Anklicken (oder mit Enter) das Rezept wählt. Ein gesperrtes Rezept (Level
## fehlt) ist abgedunkelt, nur die Zeile mit Schloss und Level bleibt hell, und es lässt sich nicht
## wählen.

## Der Spieler hat diese Karte gewählt.
signal chosen(recipe_id: String)

var _recipe_id: String = ""
var _is_locked: bool = false

@onready var _info: RecipeInfo = %Info


func _ready() -> void:
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))
	focus_entered.connect(_set_hovered.bind(true))
	focus_exited.connect(_set_hovered.bind(false))


## Zeigt dieses Rezept; `card_width_px` ist die Breite der Karte.
func show_choice(choice: RecipeChoice, card_width_px: int, locked_alpha: float) -> void:
	_recipe_id = choice.recipe_id
	_is_locked = choice.is_locked
	custom_minimum_size.x = card_width_px
	_info.show_choice(choice)
	# Die Karte selbst nimmt die Klicks an, nicht ihre Teile.
	for part: Control in _info.find_children("*", "Control", true, false):
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.set_dimmed(locked_alpha if _is_locked else 1.0)
	mouse_default_cursor_shape = (
		Control.CURSOR_ARROW if _is_locked else Control.CURSOR_POINTING_HAND
	)
	focus_mode = Control.FOCUS_NONE if _is_locked else Control.FOCUS_ALL


## Das Rezept dieser Karte.
func get_recipe_id() -> String:
	return _recipe_id


## Kann diese Karte gewählt werden?
func is_choosable() -> bool:
	return not _is_locked


## Wählt die Karte, als hätte der Spieler sie angeklickt.
func choose() -> void:
	if _is_locked:
		return
	chosen.emit(_recipe_id)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		choose()
		accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		choose()
		accept_event()


func _set_hovered(is_hovered: bool) -> void:
	if _is_locked:
		return
	theme_type_variation = &"InventoryCardHover" if is_hovered else &"InventoryCard"
