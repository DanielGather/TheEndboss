class_name SmeltingRecipeDetail
extends PanelContainer
## Die rechte Spalte der Schmelze (SmeltingRecipeDetail.tsx in TheIdle): was das gewählte Rezept
## ergibt, das benötigte Material (mit vorhandener Menge), die XP-Belohnung und der Knopf. Anders
## als in der Referenz läuft das Schmelzen nicht über die Zeit (Beschluss 20): keine Dauer, kein
## Stop, der Knopf stellt sofort her.
##
## Ist das Rezept nicht herstellbar, ist der Knopf aus und daneben steht der Grund. Der Baustein
## bekommt den Grund als `Outcome` von `Eligibility.get_recipe_blocker` und kennt den `GameState`
## nicht; das Panel führt die Aktion aus (Signal nach oben).

## Der Spieler will dieses Rezept herstellen.
signal craft_requested(recipe_id: String)

var _recipe_id: String = ""

@onready var _header: RecipeDetailHeader = %Header
@onready var _result_label: Label = %ResultLabel
@onready var _materials: RecipeMaterials = %Materials
@onready var _reward_label: Label = %RewardLabel
@onready var _craft_button: Button = %CraftButton
@onready var _blocked_label: Label = %BlockedLabel
@onready var _feedback_label: Label = %FeedbackLabel


func _ready() -> void:
	_craft_button.pressed.connect(_on_craft_button_pressed)


## Zeigt dieses Rezept. `inventory` ist das Mengen-Inventar, `blocker` der Grund, warum es nicht
## herstellbar ist (Erfolg = herstellbar).
func show_recipe(
	recipe: SmeltingRecipeDef,
	game_content: GameContent,
	inventory: Dictionary[String, int],
	blocker: Outcome
) -> void:
	_recipe_id = recipe.id
	var output_item := game_content.get_item(recipe.output_item_id)
	_header.show_header(
		output_item,
		"",
		"Schmelz-Level %d" % recipe.required_level,
		blocker.code == ErrorCodes.RECIPE_LEVEL_TOO_LOW,
		inventory.get(output_item.id, 0)
	)
	_result_label.text = "%d× %s" % [recipe.output_quantity, output_item.display_name]
	_materials.show_materials(recipe.inputs, game_content, inventory)
	_reward_label.text = "Belohnung: +%d XP" % recipe.xp_reward
	_craft_button.disabled = not blocker.is_ok
	_blocked_label.visible = not blocker.is_ok
	_blocked_label.text = _describe_blocker(blocker, recipe)


## Zeigt eine Meldung unter dem Knopf: der Erfolg des letzten Herstellens oder der Grund, warum es
## nicht ging (`is_error`, rot). Sie bleibt, bis `clear_feedback` sie wegnimmt.
func show_feedback(message: String, is_error: bool) -> void:
	_feedback_label.text = message
	_feedback_label.theme_type_variation = &"DangerLabel" if is_error else &"AccentLabel"
	_feedback_label.visible = true


func clear_feedback() -> void:
	_feedback_label.visible = false


## Der Text zum Grund (BLOCKER_MESSAGES in der Referenz). Ein anderer Grund zeigt die Meldung der
## Domain.
func _describe_blocker(blocker: Outcome, recipe: SmeltingRecipeDef) -> String:
	var blocker_text := blocker.message
	match blocker.code:
		ErrorCodes.RECIPE_LEVEL_TOO_LOW:
			blocker_text = "Benötigt Schmelz-Level %d" % recipe.required_level
		ErrorCodes.RECIPE_MISSING_MATERIALS:
			blocker_text = "Nicht genug Material"
	return blocker_text


func _on_craft_button_pressed() -> void:
	craft_requested.emit(_recipe_id)
