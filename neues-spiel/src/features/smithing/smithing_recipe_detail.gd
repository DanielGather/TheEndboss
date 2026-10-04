class_name SmithingRecipeDetail
extends PanelContainer
## Die rechte Spalte der Schmiede (RecipeDetail.tsx in TheIdle): Kopf mit Name, Ausrüstungsart und
## benötigtem Schmiede-Level, die Werte des Ergebnis-Items (`ItemStatList`, "Keine Werte", wenn es
## keinen gibt), das benötigte Material mit vorhandener Menge, die XP-Belohnung und der Knopf
## "Herstellen". Alle Texte stehen in der `SmithingUiConfig`.
##
## Ist das Rezept nicht herstellbar, ist der Knopf aus und darunter steht die Meldung der Domain
## (`SMITHING_LEVEL_TOO_LOW`, `SMITHING_MISSING_MATERIALS`, `SMITHING_STORAGE_FULL`; in der
## Referenz `craftPlan.message` neben dem Knopf). Der Baustein bekommt den Grund als `Outcome` und
## kennt den `GameState` nicht; das Panel führt die Aktion aus (Signal nach oben). Die Werte des
## Ergebnis-Items liest er aus dem Item selbst (Config), er rechnet nichts.

## Der Spieler will dieses Rezept herstellen.
signal craft_requested(recipe_id: String)

## Die Texte der Schmiede.
@export var ui_config: SmithingUiConfig

var _recipe_id: String = ""

@onready var _header: RecipeDetailHeader = %Header
@onready var _stats_heading: Label = %StatsHeading
@onready var _stat_list: ItemStatList = %StatList
@onready var _no_stats_label: Label = %NoStatsLabel
@onready var _materials_heading: Label = %MaterialsHeading
@onready var _materials: RecipeMaterials = %Materials
@onready var _reward_label: Label = %RewardLabel
@onready var _craft_button: Button = %CraftButton
@onready var _blocked_label: Label = %BlockedLabel
@onready var _feedback_label: Label = %FeedbackLabel


func _ready() -> void:
	_stats_heading.text = ui_config.stats_heading.to_upper()
	_no_stats_label.text = ui_config.no_stats
	_materials_heading.text = ui_config.materials_heading.to_upper()
	_craft_button.text = ui_config.craft_button
	_craft_button.pressed.connect(_on_craft_button_pressed)


## Zeigt dieses Rezept. `inventory` ist das Mengen-Inventar (Barren), `owned_quantity` die Zahl der
## Stücke des Ergebnisses in beiden Rastern, `blocker` der Grund, warum es nicht herstellbar ist
## (Erfolg = herstellbar).
func show_recipe(
	recipe: SmithingRecipeDef,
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
		blocker.code == ErrorCodes.SMITHING_LEVEL_TOO_LOW,
		owned_quantity
	)

	var has_stats := ItemStatList.has_any_stat(output_item.stats)
	_stat_list.visible = has_stats
	_no_stats_label.visible = not has_stats
	if has_stats:
		_stat_list.show_stats(output_item.stats)

	_materials.show_materials(recipe.inputs, game_content, inventory)
	_reward_label.text = ui_config.reward_format % recipe.xp_reward
	_craft_button.disabled = not blocker.is_ok
	_blocked_label.visible = not blocker.is_ok
	_blocked_label.text = blocker.message


## Zeigt eine Meldung unter dem Knopf: der Erfolg des letzten Herstellens oder der Grund, warum es
## nicht ging (`is_error`, rot). Sie bleibt, bis `clear_feedback` sie wegnimmt.
func show_feedback(message: String, is_error: bool) -> void:
	_feedback_label.text = message
	_feedback_label.theme_type_variation = &"DangerLabel" if is_error else &"AccentLabel"
	_feedback_label.visible = true


func clear_feedback() -> void:
	_feedback_label.visible = false


func _on_craft_button_pressed() -> void:
	craft_requested.emit(_recipe_id)
