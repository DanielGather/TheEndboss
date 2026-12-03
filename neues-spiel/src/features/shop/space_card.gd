class_name SpaceCard
extends PanelContainer
## Die Kachel eines Ausbaus im Shop (PRD Gold 3.4): Lager oder eine Tasche mit Stufe, Größe jetzt
## und danach und dem Knopf "Ausbauen · 200 Gold". Geht es nicht, ist der Knopf gesperrt, und statt
## des Preises steht der Grund darin ("Voll ausgebaut", "Es fehlen 100 Gold"; PRD GUI-Untermenüs
## P2). Den Ausbau führt die Seite aus (`upgrade_requested`).

## Der Spieler will diesen Container vergrößern.
signal upgrade_requested(container_id: String)

## Texte und Maße der Shop-Seite.
@export var ui_config: ShopUiConfig
## Format eines Goldbetrags.
@export var sale_ui_config: SaleUiConfig

## `ContainerIds.STORAGE` oder die Instanz-ID der Tasche.
var container_id: String = ""

@onready var _item_icon: ItemIcon = %ItemIcon
@onready var _name_label: Label = %NameLabel
@onready var _level_label: Label = %LevelLabel
@onready var _size_label: Label = %SizeLabel
@onready var _upgrade_button: Button = %UpgradeButton


func _ready() -> void:
	custom_minimum_size.x = ui_config.card_width_px
	_item_icon.set_icon_size(ui_config.icon_size_px)
	_upgrade_button.pressed.connect(func() -> void: upgrade_requested.emit(container_id))


## Zeigt diesen Container (nach dem Einhängen in den Baum).
func show_container(new_container_id: String) -> void:
	container_id = new_container_id
	_name_label.text = get_container_name(container_id, ui_config)
	_item_icon.visible = container_id != ContainerIds.STORAGE
	if _item_icon.visible:
		var grid_entry := GameState.save_data.holdings.find_entry(container_id)
		_item_icon.show_item(GameState.game_content.get_item(grid_entry.item_id), true)
	refresh()


## Stufe, Größe, Knopf und Grund neu lesen.
func refresh() -> void:
	var game_content := GameState.game_content
	var config := SpaceUpgrade.get_config(game_content)
	var save_data := GameState.save_data
	var level := SpaceUpgrade.get_level(save_data.meta_progression.economy, container_id)
	var max_level := SpaceUpgrade.get_max_level(container_id, config)
	var is_full := level >= max_level
	_level_label.text = ui_config.space_level_format.format({"level": level, "max": max_level})
	var inner := save_data.holdings.get_container_def(container_id, game_content).size
	var template := ui_config.space_full_format if is_full else ui_config.space_size_format
	var next := inner
	if not is_full:
		next = SpaceUpgrade.get_next_size(save_data, container_id, level, game_content)
	_size_label.text = template.format(
		{"width": inner.x, "height": inner.y, "next_width": next.x, "next_height": next.y}
	)
	var check := GameState.check_space_upgrade(container_id)
	_upgrade_button.disabled = not check.is_ok
	if is_full:
		_upgrade_button.text = ui_config.space_full_button
		return
	var price := SpaceUpgrade.get_price(save_data, container_id, level, config)
	_upgrade_button.text = ui_config.space_button_format.format(
		{"gold": sale_ui_config.format_gold(price)}
	)
	if not check.is_ok:
		_upgrade_button.text = ShopOfferCard.describe_block(check, price, ui_config, sale_ui_config)


## Der Name des Containers.
static func get_container_name(shown_id: String, texts: ShopUiConfig) -> String:
	if shown_id == ContainerIds.STORAGE:
		return texts.storage_name
	var grid_entry := GameState.save_data.holdings.find_entry(shown_id)
	return GameState.game_content.get_display_name(grid_entry.item_id)
