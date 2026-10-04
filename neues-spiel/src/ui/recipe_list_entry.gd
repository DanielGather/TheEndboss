class_name RecipeListEntry
extends MarginContainer
## Ein Eintrag der Rezeptliste (ein `<li>` in RecipeList.tsx in TheIdle): Symbol, Name, "Lvl N" und
## rechts "×Menge" im Besitz, bei 0 gedämpft. Ein gesperrtes Rezept (Level fehlt) ist abgeblendet,
## das gewählte hat den "gedrückten" Rahmen. Ein Klick meldet die Rezept-ID.
##
## Der Knopf (`%Frame`) liegt unter dem Inhalt und füllt den Eintrag; der Inhalt fängt keine Klicks.
## Der Eintrag zeigt nur, was er bekommt: Er kennt weder den `GameState` noch den Inhalt.

## Der Eintrag wurde angeklickt.
signal recipe_chosen(recipe_id: String)

## Symbolgröße und Abblendung gesperrter Einträge.
@export var ui_config: RecipeUiConfig

var _recipe_id: String = ""

@onready var _frame: Button = %Frame
@onready var _recipe_icon: RecipeIcon = %RecipeIcon
@onready var _name_label: Label = %NameLabel
@onready var _level_label: Label = %LevelLabel
@onready var _owned_label: Label = %OwnedLabel


func _ready() -> void:
	_frame.pressed.connect(_on_frame_pressed)


func get_recipe_id() -> String:
	return _recipe_id


## Zeigt dieses Rezept mit seinem Ergebnis-Item. `owned_quantity` ist die Menge dieses Items im
## Besitz.
func show_recipe(
	recipe: RecipeDef, output_item: ItemDef, is_locked: bool, owned_quantity: int, is_selected: bool
) -> void:
	_recipe_id = recipe.id
	_recipe_icon.show_item(output_item, ui_config.list_icon_size_px)
	_name_label.text = output_item.display_name
	_level_label.text = "Lvl %d" % recipe.required_level
	_owned_label.text = "×%d" % owned_quantity
	_owned_label.theme_type_variation = &"DimLabel" if owned_quantity == 0 else &""
	modulate.a = ui_config.locked_entry_opacity if is_locked else 1.0
	set_marked(is_selected)


## Markiert den Eintrag als gewählt (oder nimmt die Markierung weg), ohne ein Signal zu melden.
func set_marked(is_marked: bool) -> void:
	_frame.set_pressed_no_signal(is_marked)


func _on_frame_pressed() -> void:
	recipe_chosen.emit(_recipe_id)
