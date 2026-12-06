class_name SmeltingPanel
extends VBoxContainer
## Das Schmelz-Fenster (SmeltingPanel.tsx in TheIdle): links die Liste der
## Barren, rechts (nach dem Anklicken) das Detail mit Material und dem Knopf
## "Herstellen". Anders als in der Referenz ist das Herstellen sofort (Beschluss 20): kein
## Fortschrittsbalken, keine Dauer, kein Stop.
##
## Das Panel liest nur den `GameState` und ruft dessen Aktion `craft_smelting_recipe` auf. Es hat
## kein Spielzustand-Cache (Beschluss 35): `refresh()` liest den Stand neu, einmal in `_ready()`
## und danach bei jedem Signal, das die Anzeige ändert. Vor dem Laden steht ein Hinweis da. Die
## Auswahl in der Liste ist Zustand der Oberfläche und bleibt über ein `refresh()` erhalten.

var _selected_recipe_id: String = ""

@onready var _not_loaded_label: Label = %NotLoadedLabel
@onready var _loaded_content: VBoxContainer = %LoadedContent
@onready var _recipe_layout: RecipeLayout = %RecipeLayout
@onready var _recipe_list: RecipeList = %RecipeList
@onready var _detail: SmeltingRecipeDetail = %Detail


func _ready() -> void:
	_recipe_layout.detail = _detail
	_recipe_list.recipe_selected.connect(_on_recipe_selected)
	_detail.craft_requested.connect(_on_craft_requested)
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.inventory_changed.connect(refresh)
	GameState.dungeon_progress_changed.connect(refresh)
	GameState.boss_records_changed.connect(refresh)
	refresh()


## Liest den `GameState` und zeigt ihn.
func refresh() -> void:
	_not_loaded_label.visible = not GameState.has_game()
	_loaded_content.visible = GameState.has_game()
	if not GameState.has_game():
		return

	var game_content := GameState.game_content
	var inventory := GameState.save_data.holdings.get_quantities()
	var recipes: Array[RecipeDef] = []
	recipes.append_array(game_content.smelting_recipes)
	var lock_texts: Dictionary[String, String] = {}
	for recipe in recipes:
		var lock := GameState.get_recipe_lock(recipe)
		if not lock.is_ok:
			lock_texts[recipe.id] = lock.message
	_recipe_list.show_recipes(recipes, game_content, lock_texts, inventory, _selected_recipe_id)

	var selected_recipe := game_content.get_smelting_recipe(_selected_recipe_id)
	_recipe_layout.show_detail(selected_recipe != null)
	if selected_recipe != null:
		var blocker := Eligibility.get_recipe_blocker(
			selected_recipe,
			inventory,
			GameState.save_data.dungeon_progress,
			GameState.save_data.boss_records
		)
		_detail.show_recipe(selected_recipe, game_content, inventory, blocker)


func _on_recipe_selected(recipe_id: String) -> void:
	_selected_recipe_id = recipe_id
	_detail.clear_feedback()
	refresh()


func _on_craft_requested(recipe_id: String) -> void:
	var outcome := GameState.craft_smelting_recipe(recipe_id)
	if not outcome.is_ok:
		CraftingSounds.play_failure()
		_detail.show_feedback(outcome.message, true)
		return

	CraftingSounds.play_success(
		ItemQuality.Tier.NORMAL, GameState.game_content.quality_config.craft_flash_min_tier
	)
	var recipe := GameState.game_content.get_smelting_recipe(recipe_id)
	var output_item := GameState.game_content.get_item(recipe.output_item_id)
	_detail.show_feedback(
		"%d× %s hergestellt." % [recipe.output_quantity, output_item.display_name], false
	)


func _on_load_state_changed(_new_state: int) -> void:
	refresh()
