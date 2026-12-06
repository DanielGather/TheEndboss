class_name RecipeChoice
extends RefCounted
## Ein Rezept, wie die Rezeptübersicht es zeigt (`RecipePicker`, `RecipeInfo`): das Stück mit Form
## und Werten, Name, Zeile mit Kosten, Gruppe und ob es noch gesperrt ist. Der
## Juwelier baut daraus ihre Liste; die Übersicht liest nur dieses Objekt und kennt weder
## Spielstand noch Rezepte.

## Das Rezept.
var recipe_id: String
## Überschrift der Gruppe, in der das Rezept steht (z. B. "Kupferbarren" oder "Schmuck").
var group_title: String
## Das Stück, das entsteht; liefert Form und Werte.
var item: GridEquipmentItemDef
## Name des Stücks.
var title: String
## Zeile unter dem Namen: die Kosten; gesperrt davor Schloss und Grund.
var subtitle: String
## Ist das Rezept noch nicht freigeschaltet?
var is_locked: bool
## Weitere Zeilen statt der Werte (bei einem Rahmen seine Boni); leer = die Werte des Stücks.
var detail_lines: Array[String] = []
## Trägt das Stück Sockel (und lässt sich damit beim Juwelier prägen)?
var has_sockets: bool = false
## Zeile zu den Sockeln: "◆ Prägbar: 1–2 Sockel" (darunter "mit Essenz bis 4") oder "Keine Sockel".
var socket_line: String = ""


## Baut die Auswahl-Daten für dieses Rezept. `lock` sagt, ob es freigeschaltet ist
## (`GameState.get_recipe_lock`: Erfolg = frei, sonst steht der Grund in der Meldung). Null,
## wenn das Ergebnis keine Ausrüstung ist (das
## prüft schon `GameContent.validate()`).
static func from_recipe(
	recipe: SmithingRecipeDef,
	group_title_text: String,
	extra_lines: Array[String],
	lock: Outcome,
	game_content: GameContent,
	ui_config: RecipePickerUiConfig
) -> RecipeChoice:
	var output_item := game_content.get_item(recipe.output_item_id) as GridEquipmentItemDef
	if output_item == null:
		return null
	var choice := RecipeChoice.new()
	choice.recipe_id = recipe.id
	choice.group_title = group_title_text
	choice.item = output_item
	choice.title = output_item.display_name
	choice.is_locked = not lock.is_ok
	choice.detail_lines = extra_lines
	_set_socket_line(choice, game_content.socket_config, ui_config)
	if choice.is_locked:
		choice.subtitle = ui_config.locked_subtitle_format.format(
			{"reason": lock.message, "cost": build_cost_text(recipe, ui_config)}
		)
	else:
		choice.subtitle = ui_config.subtitle_format.format(
			{"cost": build_cost_text(recipe, ui_config)}
		)
	return choice


## Wie viele Sockel das Stück je nach Qualität trägt und wie viele mit Extra-Sockeln aus Essenzen
## höchstens (`SocketRules.count_for`); ohne `SocketConfig` keine Zeile.
static func _set_socket_line(
	choice: RecipeChoice, socket_config: SocketConfig, ui_config: RecipePickerUiConfig
) -> void:
	# Ein Rahmen trägt nie Sockel; die Zeile wäre bei jedem Rahmen nur Rauschen.
	if socket_config == null or choice.item.frame != null:
		return
	var min_count := SocketRules.count_for(choice.item, ItemQuality.Tier.NORMAL, socket_config)
	var max_count := min_count
	var max_with_essence := min_count
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		max_count = maxi(max_count, SocketRules.count_for(choice.item, tier, socket_config))
		max_with_essence = maxi(
			max_with_essence,
			SocketRules.count_for(choice.item, tier, socket_config, socket_config.max_sockets)
		)
	choice.has_sockets = max_with_essence > 0
	if not choice.has_sockets:
		choice.socket_line = ui_config.no_sockets_text
		return
	var sockets_text := str(max_count)
	if min_count != max_count:
		sockets_text = ui_config.socket_range_format.format({"min": min_count, "max": max_count})
	choice.socket_line = ui_config.socket_format.format({"sockets": sockets_text})
	if max_with_essence > max_count:
		choice.socket_line += ui_config.socket_essence_format.format({"max": max_with_essence})


## Die Barren des Rezepts als Text, z. B. "3 Barren".
static func build_cost_text(recipe: SmithingRecipeDef, ui_config: RecipePickerUiConfig) -> String:
	var ingot_count := 0
	for recipe_input in recipe.inputs:
		ingot_count += recipe_input.quantity
	return ui_config.cost_format.format({"count": ingot_count})
