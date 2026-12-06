class_name JewelcraftingPanel
extends VBoxContainer
## Das Juwelier-Fenster (nach dem Muster von `SmithingPanel`): links die Liste
## der herstellbaren Rahmen, rechts (nach dem Anklicken) das Detail mit
## Formvorschau und Boni, Material und dem Knopf "Herstellen". Das
## Herstellen ist sofort; das Ergebnis landet im Lager.
##
## Das Panel liest nur den `GameState` und ruft dessen Aktion `craft_jewelcrafting_recipe` auf; den
## Grund, warum ein Rezept nicht herstellbar ist, fragt es mit `check_jewelcrafting_recipe`. Es hat
## keinen Spielzustand-Cache: `refresh()` liest den Stand neu, einmal in `_ready()` und danach bei
## jedem Signal, das die Anzeige ändert. Die Auswahl in der Liste ist Zustand der Oberfläche und
## bleibt über ein `refresh()` erhalten. Alle Texte stehen in der `JewelcraftingUiConfig`.

const InfoBoxScene = preload("res://src/ui/quality_info_box.tscn")

## Die Texte des Juweliers.
@export var ui_config: JewelcraftingUiConfig

var _selected_recipe_id: String = ""
var _info_popup: PopupPanel = null

@onready var _titled_panel: TitledPanel = %TitledPanel
@onready var _not_loaded_label: Label = %NotLoadedLabel
@onready var _loaded_content: VBoxContainer = %LoadedContent
@onready var _info_button: InfoButton = %InfoButton
@onready var _recipe_layout: RecipeLayout = %RecipeLayout
@onready var _list_scroll: ScrollContainer = %ListScroll
@onready var _recipe_list: RecipeList = %RecipeList
@onready var _detail: JewelcraftingRecipeDetail = %Detail


## Die Rezepte in der Reihenfolge des Fensters: die Rahmen nach Gruppe (Groß, Klein, Mehrfach). In
## jeder Gruppe nach
## `sort_order` des Rahmens, dann nach Name des Ergebnisses. Die übergebene Liste bleibt gleich.
static func sort_recipes_by_catalog(
	recipes: Array[JewelcraftingRecipeDef], game_content: GameContent
) -> Array[RecipeDef]:
	var sorted_recipes: Array[RecipeDef] = []
	sorted_recipes.assign(recipes)
	sorted_recipes.sort_custom(
		func(first: RecipeDef, second: RecipeDef) -> bool:
			return _is_listed_before(first, second, game_content)
	)
	return sorted_recipes


static func _is_listed_before(
	first: RecipeDef, second: RecipeDef, game_content: GameContent
) -> bool:
	var first_frame := _get_frame(first, game_content)
	var second_frame := _get_frame(second, game_content)
	if first_frame.catalog_group != second_frame.catalog_group:
		return first_frame.catalog_group < second_frame.catalog_group
	if first_frame.sort_order != second_frame.sort_order:
		return first_frame.sort_order < second_frame.sort_order
	return _get_name(first, game_content) < _get_name(second, game_content)


## Der Rahmen des Ergebnisses (jedes Juwelier-Rezept ergibt einen, `GameContent.validate`).
static func _get_frame(recipe: RecipeDef, game_content: GameContent) -> FrameDef:
	return (game_content.get_item(recipe.output_item_id) as GridEquipmentItemDef).frame


static func _get_name(recipe: RecipeDef, game_content: GameContent) -> String:
	var output_item := game_content.get_item(recipe.output_item_id)
	if output_item == null:
		return ""
	return output_item.display_name


func _ready() -> void:
	_titled_panel.title = ui_config.panel_title
	_not_loaded_label.text = ui_config.not_loaded
	_list_scroll.custom_minimum_size.y = ui_config.list_height_px
	_recipe_layout.empty_text = ui_config.nothing_selected
	_recipe_layout.detail = _detail
	_recipe_list.recipe_selected.connect(_on_recipe_selected)
	_detail.craft_requested.connect(_on_craft_requested)
	_setup_info_button()
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.inventory_changed.connect(refresh)
	GameState.dungeon_progress_changed.connect(refresh)
	GameState.boss_records_changed.connect(refresh)
	GameState.grid_changed.connect(refresh)
	refresh()


## Liest den `GameState` und zeigt ihn.
func refresh() -> void:
	_not_loaded_label.visible = not GameState.has_game()
	_loaded_content.visible = GameState.has_game()
	if not GameState.has_game():
		return

	var game_content := GameState.game_content
	var save_data := GameState.save_data
	# Rahmen liegen nur in den Rastern: aktives Raster und Lager zusammen zählen.
	var owned_quantities := OwnedItems.count_items_in_grids(
		save_data.active_grid, save_data.storage_grid
	)
	var recipes := sort_recipes_by_catalog(game_content.jewelcrafting_recipes, game_content)
	var section_titles: Array[String] = []
	var lock_texts: Dictionary[String, String] = {}
	for recipe in recipes:
		section_titles.append(_get_group_title(recipe, game_content))
		var lock := GameState.get_recipe_lock(recipe)
		if not lock.is_ok:
			lock_texts[recipe.id] = lock.message
	_recipe_list.show_recipes(
		recipes, game_content, lock_texts, owned_quantities, _selected_recipe_id, section_titles
	)

	var selected_recipe := game_content.get_jewelcrafting_recipe(_selected_recipe_id)
	_recipe_layout.show_detail(selected_recipe != null)
	if selected_recipe != null:
		_detail.show_recipe(
			selected_recipe,
			game_content,
			save_data.holdings.get_quantities(),
			owned_quantities.get(selected_recipe.output_item_id, 0),
			GameState.check_jewelcrafting_recipe(selected_recipe.id)
		)


## Die Überschrift der Gruppe des Rezepts: die Katalog-Gruppe seines Rahmens.
func _get_group_title(recipe: RecipeDef, game_content: GameContent) -> String:
	return ui_config.get_group_title(_get_frame(recipe, game_content).catalog_group)


## Das "i": Text aus der Config, per Klick ein großes Fenster.
func _setup_info_button() -> void:
	var quality_config := GameState.game_content.quality_config
	_info_button.text = quality_config.info_button_text
	_info_button.pressed.connect(_on_info_pressed)


## Eine frische Infobox: die Qualitätsstufen mit Bonus und die Kunstwerk-Effekte.
func _build_info_box() -> Control:
	var box := InfoBoxScene.instantiate() as QualityInfoBox
	box.ready.connect(box.show_info.bind(GameState.game_content))
	return box


func _on_info_pressed() -> void:
	if _info_popup == null:
		_info_popup = PopupPanel.new()
		# Deckender Hintergrund wie im Regeln-Fenster, sonst ist die Schrift schlecht lesbar.
		_info_popup.theme_type_variation = &"RulesWindowPanel"
		add_child(_info_popup)
	for old_scroll in _info_popup.get_children():
		_info_popup.remove_child(old_scroll)
		old_scroll.queue_free()
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(_build_info_box())
	_info_popup.add_child(scroll)
	_info_popup.popup_centered_ratio(GameState.game_content.quality_config.info_popup_screen_ratio)


## Das Fenster der Infobox (zum Prüfen), oder `null`, solange noch keins geöffnet wurde.
func get_info_popup() -> PopupPanel:
	return _info_popup


func _on_recipe_selected(recipe_id: String) -> void:
	_selected_recipe_id = recipe_id
	_detail.clear_feedback()
	refresh()


func _on_craft_requested(recipe_id: String) -> void:
	var outcome := GameState.craft_jewelcrafting_recipe(recipe_id)
	if not outcome.is_ok:
		CraftingSounds.play_failure()
		_detail.show_feedback(outcome.message, true)
		return

	var recipe := GameState.game_content.get_jewelcrafting_recipe(recipe_id)
	CraftingSounds.play_success()
	var output_item := GameState.game_content.get_item(recipe.output_item_id)
	_detail.show_feedback(ui_config.crafted_format % output_item.display_name, false)


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
