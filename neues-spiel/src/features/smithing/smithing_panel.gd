class_name SmithingPanel
extends VBoxContainer
## Das Schmiede-Fenster (SmithingPanel.tsx in TheIdle): oben der Skill-Stand, links die Liste der
## herstellbaren Stücke nach Level sortiert, rechts (nach dem Anklicken) das Detail mit Werten,
## Material und dem Knopf "Herstellen". Das Herstellen ist sofort (keine Produktionszeit); das
## Stück landet im Lager.
##
## Das Panel liest nur den `GameState` und ruft dessen Aktion `craft_smithing_recipe` auf; den
## Grund, warum ein Rezept nicht herstellbar ist, fragt es mit `check_smithing_recipe`. Es hat kein
## Spielzustand-Cache (Beschluss 35): `refresh()` liest den Stand neu, einmal in `_ready()` und
## danach bei jedem Signal, das die Anzeige ändert. Vor dem Laden steht ein Hinweis da. Die Auswahl
## in der Liste ist Zustand der Oberfläche und bleibt über ein `refresh()` erhalten. Alle Texte
## stehen in der `SmithingUiConfig`.

## Die Texte der Schmiede.
@export var ui_config: SmithingUiConfig

var _selected_recipe_id: String = ""

@onready var _titled_panel: TitledPanel = %TitledPanel
@onready var _not_loaded_label: Label = %NotLoadedLabel
@onready var _loaded_content: VBoxContainer = %LoadedContent
@onready var _skill_badge: SkillBadge = %SkillBadge
@onready var _recipe_layout: RecipeLayout = %RecipeLayout
@onready var _recipe_list: RecipeList = %RecipeList
@onready var _detail: SmithingRecipeDetail = %Detail


## Die Rezepte nach Level sortiert (stabil: gleiche Level behalten die Reihenfolge der Config, wie
## `RECIPES_BY_LEVEL` in SmithingPanel.tsx). Die übergebene Liste bleibt unverändert.
static func sort_recipes_by_level(recipes: Array[SmithingRecipeDef]) -> Array[SmithingRecipeDef]:
	var sorted_recipes: Array[SmithingRecipeDef] = []
	for recipe in recipes:
		var insert_index := sorted_recipes.size()
		while (
			insert_index > 0
			and sorted_recipes[insert_index - 1].required_level > recipe.required_level
		):
			insert_index -= 1
		sorted_recipes.insert(insert_index, recipe)
	return sorted_recipes


func _ready() -> void:
	_titled_panel.title = ui_config.panel_title
	_not_loaded_label.text = ui_config.not_loaded
	_recipe_layout.empty_text = ui_config.nothing_selected
	_recipe_layout.detail = _detail
	_recipe_list.recipe_selected.connect(_on_recipe_selected)
	_detail.craft_requested.connect(_on_craft_requested)
	GameState.load_state_changed.connect(_on_load_state_changed)
	GameState.skill_changed.connect(_on_skill_changed)
	GameState.inventory_changed.connect(refresh)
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
	var smithing_progress := save_data.skills.get_progress(Skills.SkillType.SMITHING)
	_skill_badge.show_skill(
		ui_config.skill_name,
		smithing_progress,
		game_content.get_level_curve(Skills.SkillType.SMITHING)
	)

	# Ausrüstung liegt nur in den Rastern: aktives Raster und Lager zusammen zählen.
	var owned_quantities := OwnedItems.count_items_in_grids(
		save_data.active_grid, save_data.storage_grid
	)
	var recipes: Array[RecipeDef] = []
	recipes.append_array(sort_recipes_by_level(game_content.smithing_recipes))
	_recipe_list.show_recipes(
		recipes, game_content, smithing_progress.level, owned_quantities, _selected_recipe_id
	)

	var selected_recipe := game_content.get_smithing_recipe(_selected_recipe_id)
	_recipe_layout.show_detail(selected_recipe != null)
	if selected_recipe != null:
		_detail.show_recipe(
			selected_recipe,
			game_content,
			save_data.holdings.get_quantities(),
			owned_quantities.get(selected_recipe.output_item_id, 0),
			GameState.check_smithing_recipe(selected_recipe.id)
		)


func _on_recipe_selected(recipe_id: String) -> void:
	_selected_recipe_id = recipe_id
	_detail.clear_feedback()
	refresh()


func _on_craft_requested(recipe_id: String) -> void:
	var level_before := CraftingSounds.read_skill_level(Skills.SkillType.SMITHING)
	var outcome := GameState.craft_smithing_recipe(recipe_id)
	if not outcome.is_ok:
		CraftingSounds.play_failure()
		_detail.show_feedback(outcome.message, true)
		return

	CraftingSounds.play_success(
		ItemQuality.Tier.NORMAL,
		GameState.game_content.quality_config.craft_flash_min_tier,
		level_before,
		CraftingSounds.read_skill_level(Skills.SkillType.SMITHING)
	)
	var recipe := GameState.game_content.get_smithing_recipe(recipe_id)
	var output_item := GameState.game_content.get_item(recipe.output_item_id)
	_detail.show_feedback(
		ui_config.crafted_format % [output_item.display_name, recipe.xp_reward], false
	)


func _on_load_state_changed(_new_state: int) -> void:
	refresh()


func _on_skill_changed(skill_type: Skills.SkillType) -> void:
	if skill_type == Skills.SkillType.SMITHING:
		refresh()
