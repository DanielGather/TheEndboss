class_name JewelcraftingRecipeDetail
extends PanelContainer
## Die rechte Spalte des Juwelier-Fensters (nach dem Muster von `SmithingRecipeDetail`): Kopf mit
## Name und benötigtem Level, die Formvorschau des Rahmens (`FramePatternPreview`), seine Boni
## (Platzierungs- und Vollständigkeitsbonus aus `FrameDef`), das Material mit vorhandener Menge, die
## XP-Belohnung und der Knopf "Herstellen". Alle Texte stehen in der `JewelcraftingUiConfig`.
##
## Ist das Rezept nicht herstellbar, ist der Knopf aus und darunter steht die Meldung der Domain
## (`JEWELCRAFTING_LEVEL_TOO_LOW`, `_MISSING_MATERIALS`, `_STORAGE_FULL`). Der Baustein bekommt den
## Grund als `Outcome` und kennt den `GameState` nicht; das Panel führt die Aktion aus.

## Der Spieler will dieses Rezept herstellen.
signal craft_requested(recipe_id: String)

## Die Texte des Juweliers.
@export var ui_config: JewelcraftingUiConfig

var _recipe_id: String = ""

@onready var _header: RecipeDetailHeader = %Header
@onready var _stats_heading: Label = %StatsHeading
@onready var _stat_list: ItemStatList = %StatList
@onready var _shape_heading: Label = %ShapeHeading
@onready var _preview: FramePatternPreview = %Preview
@onready var _legend_label: Label = %LegendLabel
@onready var _bonus_heading: Label = %BonusHeading
@onready var _bonus_cells_label: Label = %BonusCellsLabel
@onready var _placement_bonus_label: Label = %PlacementBonusLabel
@onready var _complete_bonus_label: Label = %CompleteBonusLabel
@onready var _active_only_label: Label = %ActiveOnlyLabel
@onready var _materials_heading: Label = %MaterialsHeading
@onready var _materials: RecipeMaterials = %Materials
@onready var _reward_label: Label = %RewardLabel
@onready var _craft_button: Button = %CraftButton
@onready var _quality_line_label: Label = %QualityLineLabel
@onready var _blocked_label: Label = %BlockedLabel
@onready var _feedback_label: Label = %FeedbackLabel


## Der Prozentwert eines Bonus mit Vorzeichen: 0.1 wird "+10 %".
static func format_bonus(bonus: float) -> String:
	return "+%s %%" % UpgradeStrengthTexts.format_number(bonus * 100.0)


func _ready() -> void:
	_stats_heading.text = ui_config.stats_heading.to_upper()
	_shape_heading.text = ui_config.shape_heading.to_upper()
	_legend_label.text = ui_config.shape_legend
	_bonus_heading.text = ui_config.bonus_heading.to_upper()
	_active_only_label.text = ui_config.active_only_hint
	_materials_heading.text = ui_config.materials_heading.to_upper()
	_craft_button.text = ui_config.craft_button
	_craft_button.pressed.connect(_on_craft_button_pressed)


## Zeigt dieses Rezept. `inventory` ist das Mengen-Inventar (Barren), `owned_quantity` die Zahl der
## Rahmen dieser Art in beiden Rastern, `blocker` der Grund, warum es nicht herstellbar ist (Erfolg
## = herstellbar).
func show_recipe(
	recipe: JewelcraftingRecipeDef,
	game_content: GameContent,
	inventory: Dictionary[String, int],
	owned_quantity: int,
	blocker: Outcome
) -> void:
	_recipe_id = recipe.id
	var output_item := game_content.get_item(recipe.output_item_id) as GridEquipmentItemDef
	_header.show_header(
		output_item,
		EquipmentSlotLabels.get_label(output_item.equipment_slot),
		ui_config.level_format % recipe.required_level,
		blocker.code == ErrorCodes.JEWELCRAFTING_LEVEL_TOO_LOW,
		owned_quantity
	)

	_show_frame_parts(output_item, game_content.frame_types)
	_show_stats(output_item)

	_materials.show_materials(recipe.inputs, game_content, inventory)
	_reward_label.text = ui_config.reward_format % recipe.xp_reward
	_craft_button.disabled = not blocker.is_ok
	_blocked_label.visible = not blocker.is_ok
	_blocked_label.text = blocker.message


## Die Kurzzeile mit den Chancen unter dem Knopf; leer = ausgeblendet (Rezept ohne Qualität).
func show_quality_line(line_text: String) -> void:
	_quality_line_label.text = line_text
	_quality_line_label.visible = not line_text.is_empty()


## Ein Rahmen zeigt Formvorschau und Boni, Schmuck (kein Rahmen) zeigt stattdessen seine Werte.
func _show_frame_parts(output_item: GridEquipmentItemDef, type_config: FrameTypeConfig) -> void:
	var is_frame := output_item.frame != null
	for frame_only_node: CanvasItem in [
		_shape_heading,
		_preview,
		_legend_label,
		_bonus_heading,
		_bonus_cells_label,
		_placement_bonus_label,
		_complete_bonus_label,
		_active_only_label,
	]:
		frame_only_node.visible = is_frame
	if not is_frame:
		return

	_preview.show_shape(output_item.shape)
	_bonus_cells_label.text = ui_config.bonus_cells_format % _preview.get_bonus_cells().size()
	_placement_bonus_label.text = (
		ui_config.placement_bonus_format
		% [format_bonus(type_config.single_stat_bonus), format_bonus(type_config.double_stat_bonus)]
	)
	_complete_bonus_label.text = (
		ui_config.complete_bonus_format % format_bonus(type_config.complete_bonus)
	)


func _show_stats(output_item: GridEquipmentItemDef) -> void:
	var has_stats := output_item.frame == null
	_stats_heading.visible = has_stats
	_stat_list.visible = has_stats
	if has_stats:
		_stat_list.show_stats(output_item.stats)


## Zeigt eine Meldung unter dem Knopf: der Erfolg des letzten Herstellens oder der Grund, warum es
## nicht ging (`is_error`, rot). Sie bleibt, bis `clear_feedback` sie wegnimmt.
## `accent_color` (durchsichtig = keine) färbt die Meldung, zum Beispiel in der Farbe der Qualität.
func show_feedback(
	message: String, is_error: bool, accent_color: Color = Color.TRANSPARENT
) -> void:
	_feedback_label.text = message
	_feedback_label.theme_type_variation = &"DangerLabel" if is_error else &"AccentLabel"
	if accent_color.a > 0.0:
		_feedback_label.add_theme_color_override(&"font_color", accent_color)
	else:
		_feedback_label.remove_theme_color_override(&"font_color")
	_feedback_label.visible = true


## Lässt das Symbol des Rezepts nach dem Herstellen aufblitzen (siehe `RecipeDetailHeader`).
func play_craft_flash(flash_color: Color, brightness: float, duration_s: float) -> void:
	_header.flash_icon(flash_color, brightness, duration_s)


## Die Farbe des Symbols im Kopf (zum Prüfen; Weiß = kein Blitz).
func get_icon_modulate() -> Color:
	return _header.get_icon_modulate()


func clear_feedback() -> void:
	_feedback_label.visible = false


func _on_craft_button_pressed() -> void:
	craft_requested.emit(_recipe_id)
