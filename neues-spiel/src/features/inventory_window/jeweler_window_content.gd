class_name JewelerWindowContent
extends StationWindowContent
## Der Inhalt des Fensters einer Juwelier-Station (PRD Inventar 5.5). Von oben nach unten: das
## gewählte Rezept mit der Form des Stücks (`RecipeInfo`; bei einem Rahmen mit seinen Boni), die
## Kurzzeile mit den aktuellen Qualitäts-Chancen, die Fächer (Barren, Fertig) und die Knöpfe "Rezept
## wählen …", "Barren einfüllen", "Herstellen" und "Fertiges → Lager".
##
## "Rezept wählen …" öffnet die Rezeptübersicht (`RecipePicker`): ein großes Fenster mit einer Karte
## je Rezept in den Gruppen Schmuck, Groß, Klein und Mehrfach; die Form zeigt, wie viele Felder ein
## Stück belegt und wo ein Rahmen seine Bonusfelder hat. Das gewählte Rezept ist Zustand der
## Oberfläche. Die Knöpfe rufen die Aktionen des `GameState`; Fehler und Ergebnisse kommen als
## Kurzmeldung, ein Kunstwerk öffnet zusätzlich sein Pop-up.
##
## PRD GUI-Untermenüs P6 (Stationsrahmen aus P4, wie die Schmiede in P5): oben Berufszeile und
## Enzyklopädie-Knopf; beim Öffnen ist das erste herstellbare Rezept gewählt (sonst das erste,
## dessen Level reicht), so dass der Detailbereich nie leer ist; bis der Spieler selbst wählt, folgt
## diese Vorwahl den Barren. Ein leerer Juwelier nennt den nächsten Schritt. Unten links die
## Nebenaktionen, rechts die einzige Hauptaktion "Herstellen · N Barren"; gesperrt steht ihr Grund
## im Knopf, beim Leeren im Tooltip. Der Fokus liegt beim Öffnen auf dem sinnvollen nächsten Knopf.

const ArtworkPopupScene = preload("res://src/features/jewelcrafting/artwork_crafted_popup.tscn")
const ImprintPanelScene = preload("res://src/features/relic_imprint/relic_imprint_panel.tscn")
const CorruptionPanelScene = preload(
	"res://src/features/rune_corruption/rune_corruption_panel.tscn"
)
const ModalScene = preload("res://src/ui/ui_modal.tscn")

## Texte der Knöpfe, Zeilen und Meldungen.
@export var ui_config: JewelerUiConfig
## Gruppen-Überschriften des Juwelier-Fensters.
@export var jewelcrafting_ui_config: JewelcraftingUiConfig
## Texte des Fensters „Schwarzglut“ (Verderben und Zerlegen) und seines Knopfs.
@export var corruption_ui_config: RuneCorruptionUiConfig

var _selected_recipe_id: String = ""
## Hat der Spieler das Rezept selbst gewählt? Bis dahin folgt die Vorwahl dem Inhalt des Juweliers.
var _is_recipe_chosen: bool = false
var _artwork_popup: ArtworkCraftedPopup = null
var _imprint_modal: UiModal = null
var _imprint_open_button: Button = null
var _corruption_modal: UiModal = null
var _corruption_open_button: Button = null

@onready var _summary: RecipeInfo = %Summary
@onready var _info_label: Label = %InfoLabel
@onready var _quality_label: Label = %QualityLabel
@onready var _pick_button: Button = %PickRecipeButton
@onready var _fill_button: Button = %FillButton
@onready var _craft_button: Button = %CraftButton
@onready var _empty_button: Button = %EmptyButton


func _ready() -> void:
	_fill_button.text = ui_config.fill_button_text
	_pick_button.text = ui_config.pick_recipe_button_text
	_empty_button.text = ui_config.empty_button_text
	_pick_button.pressed.connect(_on_pick_pressed)
	_fill_button.pressed.connect(_on_fill_pressed)
	_craft_button.pressed.connect(_on_craft_pressed)
	_empty_button.pressed.connect(_on_empty_pressed)
	# Beide links vor dem Abstand: Die Hauptaktion steht ganz rechts.
	_add_quality_info_button(
		_empty_button.get_parent(), Skills.SkillType.JEWELCRAFTING, _empty_button.get_index() + 1
	)
	_add_imprint_button(_empty_button.get_parent(), _empty_button.get_index() + 2)
	_add_corruption_button(_empty_button.get_parent(), _empty_button.get_index() + 3)
	_connect_refresh()
	_refresh()
	_focus_next_step.call_deferred()


## Die Rezepte der Übersicht in der Reihenfolge Schmuck, Groß, Klein, Mehrfach, darin nach Level.
func _build_choices() -> Array[RecipeChoice]:
	var game_content := GameState.game_content
	var level := GameState.save_data.skills.jewelcrafting.level
	var choices: Array[RecipeChoice] = []
	for recipe: JewelcraftingRecipeDef in JewelcraftingPanel.sort_recipes_by_catalog(
		game_content.jewelcrafting_recipes, game_content
	):
		var choice := _build_choice(recipe, level)
		if choice != null:
			choices.append(choice)
	return choices


func _build_choice(recipe: JewelcraftingRecipeDef, skill_level: int) -> RecipeChoice:
	var game_content := GameState.game_content
	var output_item := game_content.get_item(recipe.output_item_id) as GridEquipmentItemDef
	if output_item == null:
		return null
	var group_title := jewelcrafting_ui_config.jewelry_group_title
	var detail_lines: Array[String] = []
	if output_item.frame != null:
		group_title = jewelcrafting_ui_config.get_group_title(output_item.frame.catalog_group)
		detail_lines = _build_frame_lines(game_content.frame_types)
	return RecipeChoice.from_recipe(
		recipe, group_title, detail_lines, skill_level, game_content, _summary.ui_config
	)


## Die Boni eines Rahmens als eine Zeile (statt der Werte, die ein Rahmen nicht hat): Sie hängen am
## Typ, den der Juwelier würfelt (PRD_Rahmen_Umrandung 3.2).
func _build_frame_lines(type_config: FrameTypeConfig) -> Array[String]:
	var lines: Array[String] = [
		(
			ui_config
			. frame_bonus_format
			. format(
				{
					"single": JewelcraftingRecipeDetail.format_bonus(type_config.single_stat_bonus),
					"double": JewelcraftingRecipeDetail.format_bonus(type_config.double_stat_bonus),
					"complete": JewelcraftingRecipeDetail.format_bonus(type_config.complete_bonus),
				}
			)
		)
	]
	return lines


## Das erste Rezept der Übersicht, das sich jetzt herstellen ließe; sonst das erste, dessen Level
## reicht; sonst das erste überhaupt.
func _find_default_recipe_id() -> String:
	var choices := _build_choices()
	if choices.is_empty():
		return ""
	var first_unlocked_id := ""
	for choice in choices:
		if choice.is_locked:
			continue
		if GameState.check_jeweler(station_instance_id, choice.recipe_id).is_ok:
			return choice.recipe_id
		if first_unlocked_id.is_empty():
			first_unlocked_id = choice.recipe_id
	return first_unlocked_id if not first_unlocked_id.is_empty() else choices[0].recipe_id


func _refresh() -> void:
	if not GameState.has_game():
		return
	var station_def := _find_station_def()
	if station_def == null:
		station_gone.emit(station_instance_id)
		return

	var holdings := GameState.save_data.holdings
	var input_container_id := _get_container_id(station_def, StationCompartmentDef.Role.INPUT)
	var output_container_id := _get_container_id(station_def, StationCompartmentDef.Role.OUTPUT)

	if not _is_recipe_chosen:
		_selected_recipe_id = _find_default_recipe_id()
	_update_summary()
	var ingot_count := _count_items(holdings.get_container_entries(input_container_id))
	_info_label.text = ui_config.stock_format.format({"ingots": ingot_count})
	if ingot_count == 0:
		_info_label.text = ui_config.empty_hint_text
	_update_quality_line()
	_update_craft_button()
	_empty_button.disabled = holdings.get_container_entries(output_container_id).is_empty()
	_empty_button.tooltip_text = ui_config.output_empty_text if _empty_button.disabled else ""


## Das gewählte Rezept oben im Fenster, oder der Hinweis, eins zu wählen.
func _update_summary() -> void:
	var recipe := GameState.game_content.get_jewelcrafting_recipe(_selected_recipe_id)
	var choice: RecipeChoice = null
	if recipe != null:
		choice = _build_choice(recipe, GameState.save_data.skills.jewelcrafting.level)
	if choice == null:
		_summary.show_empty(_summary.ui_config.nothing_selected_text)
		return
	_summary.show_choice(choice)


## Die Chancen auf Qualität beim gewählten Rezept; leer bei einem Rahmen (der hat keine).
func _update_quality_line() -> void:
	var game_content := GameState.game_content
	var recipe := game_content.get_jewelcrafting_recipe(_selected_recipe_id)
	var has_quality := recipe != null and QualityRoll.is_quality_recipe(recipe, game_content)
	_quality_label.visible = has_quality
	if has_quality:
		_quality_label.text = QualityRecipeLine.build(
			game_content.quality_config,
			GameState.save_data.skills.jewelcrafting.level,
			recipe.required_level,
			GameState.get_quality_pity(Skills.SkillType.JEWELCRAFTING)
		)


## Das "i" des Juweliers erklärt auch die Rahmen-Typen (Daniel 23.11.2026).
func _get_quality_info_frame_types() -> FrameTypeConfig:
	return GameState.game_content.frame_types


## Die Box zeigt die Chancen des gewählten Rezepts, wenn es einen Qualitätswurf hat.
func _get_quality_info_recipe_level() -> int:
	var game_content := GameState.game_content
	var recipe := game_content.get_jewelcrafting_recipe(_selected_recipe_id)
	if recipe == null or not QualityRoll.is_quality_recipe(recipe, game_content):
		return QualityInfoBox.NO_RECIPE
	return recipe.required_level


## Die Hauptaktion mit den Barren des Rezepts; gesperrt steht der Grund im Knopf.
func _update_craft_button() -> void:
	var recipe := GameState.game_content.get_jewelcrafting_recipe(_selected_recipe_id)
	if recipe == null:
		_craft_button.disabled = true
		_craft_button.text = _summary.ui_config.nothing_selected_text
		return
	var check := GameState.check_jeweler(station_instance_id, _selected_recipe_id)
	_craft_button.disabled = not check.is_ok
	_craft_button.text = ui_config.craft_format.format(
		{"cost": RecipeChoice.build_cost_text(recipe, _summary.ui_config)}
	)
	if not check.is_ok:
		_craft_button.text = _describe_block(check)


## Warum nicht hergestellt werden kann, kurz genug für den Knopf.
func _describe_block(check: Outcome) -> String:
	if check.code == ErrorCodes.JEWELER_OUTPUT_FULL:
		return ui_config.output_full_text
	return check.message.trim_suffix(".")


## Beim Öffnen: die Hauptaktion, wenn sie geht; bei vollem Fertig-Fach das Leeren; sonst das
## Einfüllen.
func _focus_next_step() -> void:
	if not is_inside_tree():
		return
	if not _craft_button.disabled:
		_craft_button.grab_focus()
		return
	var check := GameState.check_jeweler(station_instance_id, _selected_recipe_id)
	if check.code == ErrorCodes.JEWELER_OUTPUT_FULL:
		_empty_button.grab_focus()
		return
	_fill_button.grab_focus()


func _on_pick_pressed() -> void:
	_open_recipe_picker(_build_choices(), _on_recipe_chosen, _selected_recipe_id)


func _on_recipe_chosen(recipe_id: String) -> void:
	_selected_recipe_id = recipe_id
	_is_recipe_chosen = true
	_refresh()


func _on_fill_pressed() -> void:
	var outcome := GameState.fill_jeweler_with_ingots(station_instance_id)
	if not outcome.is_ok:
		_report_failure(outcome)
		return
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED)
	toast_requested.emit(ui_config.filled_format % (outcome as BulkTransferPlan).moved_count)


func _on_craft_pressed() -> void:
	var level_before := CraftingSounds.read_skill_level(Skills.SkillType.JEWELCRAFTING)
	var outcome := GameState.craft_in_jeweler(station_instance_id, _selected_recipe_id)
	if not outcome.is_ok:
		_report_failure(outcome)
		return
	var jeweler_result := outcome as JewelerResult
	var quality_config := GameState.game_content.quality_config
	CraftingSounds.play_success(
		jeweler_result.tier,
		quality_config.craft_flash_min_tier,
		level_before,
		CraftingSounds.read_skill_level(Skills.SkillType.JEWELCRAFTING)
	)
	var recipe := GameState.game_content.get_jewelcrafting_recipe(_selected_recipe_id)
	var output_item := (
		GameState.game_content.get_item(recipe.output_item_id) as GridEquipmentItemDef
	)
	var frame_type := GameState.game_content.frame_types.get_type(jeweler_result.frame_type_id)
	if frame_type != null:
		toast_requested.emit(
			ui_config.crafted_frame_format.format(
				{"item": output_item.display_name, "type": frame_type.display_name}
			)
		)
		return
	if jeweler_result.tier == ItemQuality.Tier.NORMAL:
		toast_requested.emit(
			ui_config.crafted_normal_format.format({"item": output_item.display_name})
		)
		return
	var tier_name := quality_config.get_tier_def(jeweler_result.tier).display_name
	toast_requested.emit(
		ui_config.crafted_format.format({"item": output_item.display_name, "quality": tier_name})
	)
	_show_artwork_popup(output_item, jeweler_result)


## Ein Kunstwerk öffnet sein Pop-up (PRD Crafting-Qualität 7.3), wie im Juwelier-Fenster.
func _show_artwork_popup(output_item: GridEquipmentItemDef, jeweler_result: JewelerResult) -> void:
	var game_content := GameState.game_content
	var quality_look := QualityLook.create(
		output_item, jeweler_result.tier, jeweler_result.effect_id, game_content
	)
	if quality_look == null or not quality_look.is_artwork:
		return
	if _artwork_popup == null:
		_artwork_popup = ArtworkPopupScene.instantiate() as ArtworkCraftedPopup
		add_child(_artwork_popup)
	var quality_config := game_content.quality_config
	var item_stats := CharacterStats.compute_item_stats(
		output_item.id, 0, game_content, null, quality_config.get_stat_factor(quality_look.tier)
	)
	_artwork_popup.show_artwork(output_item, item_stats, quality_look, quality_config)


## Der Knopf „Prägen…“ (PRD_Sockel_Praegen 6.1): öffnet das Fenster des Prägens. Er kommt an die
## Stelle `index` der Knopfreihe.
func _add_imprint_button(parent: Control, index: int) -> void:
	var imprint_button := Button.new()
	imprint_button.name = "ImprintButton"
	imprint_button.text = GameState.game_content.relic_imprint.open_button_text
	imprint_button.pressed.connect(open_imprint)
	parent.add_child(imprint_button)
	parent.move_child(imprint_button, index)
	_imprint_open_button = imprint_button


## Öffnet das Fenster „Prägen“ in der Mitte über dem ganzen Spiel (PRD GUI-Untermenüs P13: ein
## `UiModal` wie „Runen im Stab“; entsteht beim ersten Öffnen). Die Tastatur steht dann auf dem
## nächsten Schritt, nach dem Schließen wieder auf „Prägen…“.
func open_imprint() -> void:
	if _imprint_modal == null:
		_imprint_modal = _build_imprint_modal()
	get_imprint_panel().refresh()
	_imprint_modal.open()
	get_imprint_panel().grab_start_focus()


## Das Fenster „Prägen“, oder null, solange es noch nie geöffnet wurde.
func get_imprint_modal() -> UiModal:
	return _imprint_modal


## Der Inhalt des Fensters „Prägen“, oder null, solange es noch nie geöffnet wurde.
func get_imprint_panel() -> RelicImprintPanel:
	if _imprint_modal == null:
		return null
	return _imprint_modal.get_body().get_child(0) as RelicImprintPanel


func _build_imprint_modal() -> UiModal:
	var panel := ImprintPanelScene.instantiate() as RelicImprintPanel
	var modal := _build_modal(&"ImprintLayer", GameState.game_content.relic_imprint.title, panel)
	modal.closed.connect(_on_imprint_closed)
	return modal


## Eine Ebene über dem ganzen Bildschirm (`top_level`, nimmt selbst keine Klicks), darin das
## `UiModal` mit dem Inhalt `panel`. Der Inhalt hängt vor dem Einhängen am Modal, das ihn in
## `_ready()` in seinen Inhaltsbereich verschiebt.
func _build_modal(layer_name: StringName, modal_title: String, panel: Control) -> UiModal:
	var layer := Control.new()
	layer.name = layer_name
	layer.top_level = true
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var modal := ModalScene.instantiate() as UiModal
	modal.title = modal_title
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	modal.add_child(panel)
	layer.add_child(modal)
	return modal


## Der Knopf „Schwarzglut…“ (PRD Barriere/Schwarzglut/Verderben 6.1, Etappe 9): öffnet das Fenster
## mit den Reitern „Verderben“ und „Zerlegen“. Er kommt an die Stelle `index` der Knopfreihe.
func _add_corruption_button(parent: Control, index: int) -> void:
	var corruption_button := Button.new()
	corruption_button.name = "CorruptionButton"
	corruption_button.text = corruption_ui_config.open_button_text
	corruption_button.pressed.connect(open_corruption)
	parent.add_child(corruption_button)
	parent.move_child(corruption_button, index)
	_corruption_open_button = corruption_button


## Öffnet das Fenster „Schwarzglut“ in der Mitte über dem ganzen Spiel (wie „Prägen“; entsteht beim
## ersten Öffnen); die Tastatur steht dann auf dem nächsten Schritt.
func open_corruption() -> void:
	if _corruption_modal == null:
		var panel := CorruptionPanelScene.instantiate() as RuneCorruptionPanel
		var ui := corruption_ui_config
		_corruption_modal = _build_modal(&"CorruptionLayer", ui.title, panel)
		_corruption_modal.set_accent(ui.accent_color)
		_corruption_modal.closed.connect(_on_corruption_closed)
	get_corruption_panel().refresh()
	_corruption_modal.open()
	get_corruption_panel().grab_start_focus()


## Das Fenster „Schwarzglut“, oder null, solange es noch nie geöffnet wurde.
func get_corruption_modal() -> UiModal:
	return _corruption_modal


## Der Inhalt des Fensters „Schwarzglut“, oder null, solange es noch nie geöffnet wurde.
func get_corruption_panel() -> RuneCorruptionPanel:
	if _corruption_modal == null:
		return null
	return _corruption_modal.get_body().get_child(0) as RuneCorruptionPanel


## Rückfrage und Schauspiel enden mit dem Fenster; die Tastatur steht wieder auf „Schwarzglut…“.
func _on_corruption_closed() -> void:
	get_corruption_panel().drop_question()
	if _corruption_open_button != null and _corruption_open_button.is_visible_in_tree():
		_corruption_open_button.grab_focus()


## Eine offene Rückfrage geht mit dem Fenster zu (sonst nähme sie das nächste Esc).
func _on_imprint_closed() -> void:
	get_imprint_panel().drop_question()
	if _imprint_open_button != null and _imprint_open_button.is_visible_in_tree():
		_imprint_open_button.grab_focus()


func _on_empty_pressed() -> void:
	var outcome := GameState.empty_jeweler_output(station_instance_id)
	if not outcome.is_ok:
		_report_failure(outcome)
		return
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED)
	toast_requested.emit(ui_config.emptied_format % (outcome as BulkTransferPlan).moved_count)


func _report_failure(outcome: Outcome) -> void:
	CraftingSounds.play_failure()
	if outcome.code == ErrorCodes.JEWELER_OUTPUT_FULL:
		toast_requested.emit(ui_config.output_full_text)
		return
	toast_requested.emit(outcome.message)
