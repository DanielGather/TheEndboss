class_name JewelcraftingPanel
extends VBoxContainer
## Das Juwelier-Fenster (nach dem Muster von `SmithingPanel`): oben der Skill-Stand, links die Liste
## der herstellbaren Rahmen nach Level sortiert, rechts (nach dem Anklicken) das Detail mit
## Formvorschau und Boni (Rahmen) oder Werten (Schmuck), Material und dem Knopf "Herstellen". Das
## Herstellen ist sofort; das Ergebnis landet im Lager.
##
## Das Panel liest nur den `GameState` und ruft dessen Aktion `craft_jewelcrafting_recipe` auf; den
## Grund, warum ein Rezept nicht herstellbar ist, fragt es mit `check_jewelcrafting_recipe`. Es hat
## keinen Spielzustand-Cache: `refresh()` liest den Stand neu, einmal in `_ready()` und danach bei
## jedem Signal, das die Anzeige ändert. Die Auswahl in der Liste ist Zustand der Oberfläche und
## bleibt über ein `refresh()` erhalten. Alle Texte stehen in der `JewelcraftingUiConfig`.

const InfoBoxScene = preload("res://src/ui/quality_info_box.tscn")
const ArtworkPopupScene = preload("res://src/features/jewelcrafting/artwork_crafted_popup.tscn")

## Die Texte des Juweliers.
@export var ui_config: JewelcraftingUiConfig

var _selected_recipe_id: String = ""
var _debug_tools: JewelcraftingDebugTools = null
var _info_popup: PopupPanel = null
var _artwork_popup: ArtworkCraftedPopup = null

@onready var _titled_panel: TitledPanel = %TitledPanel
@onready var _not_loaded_label: Label = %NotLoadedLabel
@onready var _loaded_content: VBoxContainer = %LoadedContent
@onready var _skill_badge: SkillBadge = %SkillBadge
@onready var _info_button: InfoButton = %InfoButton
@onready var _recipe_layout: RecipeLayout = %RecipeLayout
@onready var _list_column: VBoxContainer = %ListColumn
@onready var _list_scroll: ScrollContainer = %ListScroll
@onready var _recipe_list: RecipeList = %RecipeList
@onready var _detail: JewelcraftingRecipeDetail = %Detail


## Die Rezepte in der Reihenfolge des Fensters: zuerst die Gruppe Schmuck, dann die Rahmen nach
## Gruppe (Groß, Klein, Mehrfach). In jeder Gruppe nach benötigtem Level, bei Gleichstand nach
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
	if (first_frame == null) != (second_frame == null):
		return first_frame == null
	if first_frame != null and first_frame.catalog_group != second_frame.catalog_group:
		return first_frame.catalog_group < second_frame.catalog_group
	if first.required_level != second.required_level:
		return first.required_level < second.required_level
	if first_frame != null and first_frame.sort_order != second_frame.sort_order:
		return first_frame.sort_order < second_frame.sort_order
	return _get_name(first, game_content) < _get_name(second, game_content)


## Der Rahmen des Ergebnisses; null bei Schmuck (und bei einem unbekannten Item).
static func _get_frame(recipe: RecipeDef, game_content: GameContent) -> FrameDef:
	var output_item := game_content.get_item(recipe.output_item_id) as GridEquipmentItemDef
	if output_item == null:
		return null
	return output_item.frame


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
	if JewelcraftingDebugTools.is_available():
		_debug_tools = JewelcraftingDebugTools.new()
		_list_column.add_child(_debug_tools)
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
	var progress := save_data.skills.get_progress(Skills.SkillType.JEWELCRAFTING)
	_skill_badge.show_skill(
		ui_config.skill_name, progress, game_content.get_level_curve(Skills.SkillType.JEWELCRAFTING)
	)

	# Rahmen liegen nur in den Rastern: aktives Raster und Lager zusammen zählen.
	var owned_quantities := OwnedItems.count_items_in_grids(
		save_data.active_grid, save_data.storage_grid
	)
	var recipes := sort_recipes_by_catalog(game_content.jewelcrafting_recipes, game_content)
	var section_titles: Array[String] = []
	for recipe in recipes:
		section_titles.append(_get_group_title(recipe, game_content))
	_recipe_list.show_recipes(
		recipes, game_content, progress.level, owned_quantities, _selected_recipe_id, section_titles
	)

	var selected_recipe := game_content.get_jewelcrafting_recipe(_selected_recipe_id)
	if _debug_tools != null:
		_debug_tools.show_recipe(_selected_recipe_id)
	_recipe_layout.show_detail(selected_recipe != null)
	if selected_recipe != null:
		_detail.show_recipe(
			selected_recipe,
			game_content,
			save_data.holdings.get_quantities(),
			owned_quantities.get(selected_recipe.output_item_id, 0),
			GameState.check_jewelcrafting_recipe(selected_recipe.id)
		)
		_detail.show_quality_line(_build_quality_line(selected_recipe, progress.level))


## Die Kurzzeile mit den Qualitäts-Chancen; leer bei einem Rezept ohne Qualitätswurf (Rahmen).
func _build_quality_line(recipe: JewelcraftingRecipeDef, skill_level: int) -> String:
	var game_content := GameState.game_content
	if not QualityRoll.is_quality_recipe(recipe, game_content):
		return ""
	return QualityRecipeLine.build(
		game_content.quality_config,
		skill_level,
		recipe.required_level,
		GameState.get_quality_pity(Skills.SkillType.JEWELCRAFTING)
	)


## Die Überschrift der Gruppe des Rezepts: Schmuck, wenn das Ergebnis kein Rahmen ist, sonst die
## Katalog-Gruppe des Rahmens.
func _get_group_title(recipe: RecipeDef, game_content: GameContent) -> String:
	var frame := _get_frame(recipe, game_content)
	if frame == null:
		return ui_config.jewelry_group_title
	return ui_config.get_group_title(frame.catalog_group)


## Das "i": Text aus der Config, per Klick ein großes Fenster.
func _setup_info_button() -> void:
	var quality_config := GameState.game_content.quality_config
	_info_button.text = quality_config.info_button_text
	_info_button.pressed.connect(_on_info_pressed)


## Eine frische Infobox für das gewählte Rezept. Ist keins gewählt oder hat das Rezept keinen
## Qualitätswurf (Rahmen), zeigt sie nur die Boni ohne Chancen.
func _build_info_box() -> Control:
	var game_content := GameState.game_content
	var recipe := game_content.get_jewelcrafting_recipe(_selected_recipe_id)
	var recipe_level := QualityInfoBox.NO_RECIPE
	if recipe != null and QualityRoll.is_quality_recipe(recipe, game_content):
		recipe_level = recipe.required_level
	var box := InfoBoxScene.instantiate() as QualityInfoBox
	var skill_level := GameState.save_data.skills.get_progress(Skills.SkillType.JEWELCRAFTING).level
	var pity_counter := GameState.get_quality_pity(Skills.SkillType.JEWELCRAFTING)
	box.ready.connect(box.show_info.bind(game_content, skill_level, recipe_level, pity_counter))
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
	var level_before := CraftingSounds.read_skill_level(Skills.SkillType.JEWELCRAFTING)
	var outcome := GameState.craft_jewelcrafting_recipe(recipe_id)
	if not outcome.is_ok:
		CraftingSounds.play_failure()
		_detail.show_feedback(outcome.message, true)
		return

	var recipe := GameState.game_content.get_jewelcrafting_recipe(recipe_id)
	CraftingSounds.play_success(
		_read_crafted_tier(),
		GameState.game_content.quality_config.craft_flash_min_tier,
		level_before,
		CraftingSounds.read_skill_level(Skills.SkillType.JEWELCRAFTING)
	)
	_show_crafted_message(recipe)


## Die Qualitätsstufe des Stücks, das gerade hergestellt wurde.
func _read_crafted_tier() -> ItemQuality.Tier:
	var crafted_instance_id := (
		"%s%d"
		% [
			JewelcraftingCraft.INSTANCE_ID_PREFIX,
			GameState.save_data.account_stats.equipment_crafted_count - 1
		]
	)
	return ItemQuality.get_tier(GameState.save_data.item_qualities, crafted_instance_id)


## Die Meldung nach dem Herstellen. Hat das neue Stück eine Qualität, steht sie im Namen und die
## Meldung hat die Farbe der Stufe; bei einem Kunstwerk folgt der Effekt.
func _show_crafted_message(recipe: JewelcraftingRecipeDef) -> void:
	var game_content := GameState.game_content
	var output_item := game_content.get_item(recipe.output_item_id) as GridEquipmentItemDef
	var crafted_instance_id := (
		"%s%d"
		% [
			JewelcraftingCraft.INSTANCE_ID_PREFIX,
			GameState.save_data.account_stats.equipment_crafted_count - 1
		]
	)
	var quality_look := QualityLook.create(
		output_item,
		ItemQuality.get_tier(GameState.save_data.item_qualities, crafted_instance_id),
		GameState.save_data.item_artwork_effects.get(crafted_instance_id, ""),
		game_content
	)
	if quality_look == null:
		_detail.show_feedback(
			ui_config.crafted_format % [output_item.display_name, recipe.xp_reward], false
		)
		return

	_play_craft_moment(output_item, quality_look)

	var message := ui_config.crafted_format % [quality_look.name_text, recipe.xp_reward]
	var effect := game_content.artwork_effect_pool.get_effect(
		GameState.save_data.item_artwork_effects.get(crafted_instance_id, "")
	)
	if effect != null:
		message += " " + ui_config.crafted_effect_format % effect.display_name
	_detail.show_feedback(message, false, quality_look.color)


## Der Herstell-Moment (PRD Crafting-Qualität 7.3): ab `craft_flash_min_tier` blitzt das Symbol in
## der Farbe der Stufe, ein Kunstwerk öffnet zusätzlich sein Pop-up.
func _play_craft_moment(output_item: GridEquipmentItemDef, quality_look: QualityLook) -> void:
	var quality_config := GameState.game_content.quality_config
	if quality_look.tier >= quality_config.craft_flash_min_tier:
		_detail.play_craft_flash(
			quality_look.color,
			quality_config.craft_flash_brightness,
			quality_config.craft_flash_duration_s
		)
	if not quality_look.is_artwork:
		return

	if _artwork_popup == null:
		_artwork_popup = ArtworkPopupScene.instantiate() as ArtworkCraftedPopup
		add_child(_artwork_popup)
	var item_stats := CharacterStats.compute_item_stats(
		output_item.id,
		0,
		GameState.game_content,
		null,
		quality_config.get_stat_factor(quality_look.tier)
	)
	_artwork_popup.show_artwork(output_item, item_stats, quality_look, quality_config)


## Das Pop-up des Kunstwerks (zum Prüfen), oder `null`, solange noch keins hergestellt wurde.
func get_artwork_popup() -> ArtworkCraftedPopup:
	return _artwork_popup


func _on_load_state_changed(_new_state: int) -> void:
	refresh()


func _on_skill_changed(skill_type: Skills.SkillType) -> void:
	if skill_type == Skills.SkillType.JEWELCRAFTING:
		refresh()
