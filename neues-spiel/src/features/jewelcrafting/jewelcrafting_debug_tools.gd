class_name JewelcraftingDebugTools
extends VBoxContainer
## Die Dev-Werkzeuge der Crafting-Qualität im Juwelier-Fenster (PRD Crafting-Qualität 8): die
## nächste Qualität erzwingen (bei Kunstwerk mit Wahl des Effekts), "1.000x würfeln" (die
## Verteilung des gewählten Schmuck-Rezepts in Meldung und Konsole, ohne Material und ohne
## Speichern) und der
## Mitleids-Zähler mit Zurücksetzen. Alles läuft über `GameState`.
##
## Nur im Debug-Build (Regel 10): In einem Release-Build entfernt sich der Bereich selbst.
## Die Werkzeuge liegen in einem Popup hinter dem Knopf "Dev: Qualität". Der Bereich besteht aus
## Code statt aus einer Szene, weil er nur ein Dev-Werkzeug ist; die Knoten haben eindeutige
## Namen (`%TierOption` usw.), damit Tests sie finden.

## Wie oft "würfeln" würfelt.
const ROLL_COUNT: int = 1000
## Breite des Popups in Pixeln.
const POPUP_WIDTH_PX: int = 760

var _selected_recipe_id: String = ""
var _tier_option: OptionButton
var _effect_option: OptionButton
var _pity_label: Label
var _message_label: Label
var _popup: PopupPanel


## Ist der Bereich verfügbar? Nur im Debug-Build. Der Parameter erlaubt einen Test des
## Release-Zweigs.
static func is_available(is_debug_build: bool = OS.is_debug_build()) -> bool:
	return is_debug_build


func _ready() -> void:
	if not is_available():
		queue_free()
		return

	name = "DebugTools"
	_popup = PopupPanel.new()
	var popup_content := VBoxContainer.new()
	_popup.add_child(popup_content)
	add_child(_popup)
	var toggle_button := Button.new()
	toggle_button.text = "Dev: Qualität"
	toggle_button.theme_type_variation = &"SecondaryButton"
	toggle_button.pressed.connect(_on_toggle_pressed)
	_name_and_add(self, toggle_button, "ToggleButton")
	var row := HFlowContainer.new()
	popup_content.add_child(row)
	_tier_option = _add_option(row, "TierOption")
	_effect_option = _add_option(row, "EffectOption")
	_add_button(row, "ForceButton", "Nächste Qualität erzwingen", _on_force_pressed)
	_add_button(row, "RollButton", "%s× würfeln" % _format_thousands(ROLL_COUNT), _on_roll_pressed)
	_pity_label = _add_label(row, "PityLabel")
	_add_button(row, "ResetPityButton", "Mitleid zurücksetzen", _on_reset_pity_pressed)
	_message_label = _add_label(popup_content, "MessageLabel")
	_message_label.visible = false
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_tier_option.item_selected.connect(_on_tier_selected)
	GameState.load_state_changed.connect(_on_game_changed)
	GameState.grid_changed.connect(refresh)
	GameState.skill_changed.connect(_on_skill_changed)
	refresh()


## Das Rezept, dessen Verteilung "würfeln" zeigt (das gewählte in der Liste; leer = keins).
func show_recipe(recipe_id: String) -> void:
	_selected_recipe_id = recipe_id


## Füllt die Auswahlen aus der Config und zeigt den Mitleids-Zähler.
func refresh() -> void:
	if not GameState.has_game():
		return
	if _tier_option.item_count == 0:
		_fill_options()
	var quality_config := GameState.game_content.quality_config
	_pity_label.text = (
		"Mitleid: %d / %d"
		% [
			GameState.get_quality_pity(Skills.SkillType.JEWELCRAFTING),
			quality_config.pity_threshold_masterwork
		]
	)


func _fill_options() -> void:
	var game_content := GameState.game_content
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		_tier_option.add_item(game_content.quality_config.get_tier_def(tier).display_name, tier)
	for entry_index in game_content.artwork_effect_pool.entries.size():
		var effect := game_content.artwork_effect_pool.entries[entry_index].effect
		_effect_option.add_item(effect.display_name, entry_index)
	_update_effect_option()


## Öffnet oder schließt die Werkzeuge. Sie liegen in einem Popup, damit sie das Layout des Fensters
## nicht verändern (die Liste steht in einer schmalen Spalte).
func _on_toggle_pressed() -> void:
	if _popup.visible:
		_popup.hide()
		return
	_popup.popup_centered(Vector2i(POPUP_WIDTH_PX, 0))


func _on_tier_selected(_item_index: int) -> void:
	_update_effect_option()


## Ein Effekt ist nur bei einem Kunstwerk wählbar.
func _update_effect_option() -> void:
	_effect_option.disabled = _get_selected_tier() != ItemQuality.Tier.ARTWORK


func _get_selected_tier() -> ItemQuality.Tier:
	return _tier_option.get_selected_id() as ItemQuality.Tier


func _get_selected_effect_id() -> String:
	if _get_selected_tier() != ItemQuality.Tier.ARTWORK:
		return ""
	var pool_entry := GameState.game_content.artwork_effect_pool.entries[
		_effect_option.get_selected_id()
	]
	return pool_entry.effect.id


func _on_force_pressed() -> void:
	var outcome := GameState.debug_force_next_quality(
		_get_selected_tier(), _get_selected_effect_id()
	)
	if not outcome.is_ok:
		_show_message(outcome.message)
		return
	var tier_name := _tier_option.get_item_text(_tier_option.selected)
	_show_message("Nächste Herstellung von Schmuck: %s." % tier_name)


func _on_roll_pressed() -> void:
	var counts := GameState.debug_roll_distribution(_selected_recipe_id, ROLL_COUNT)
	if counts.is_empty():
		_show_message("Wähle zuerst ein Schmuckstück in der Liste.")
		return

	var recipe := GameState.game_content.get_jewelcrafting_recipe(_selected_recipe_id)
	var output_item := GameState.game_content.get_item(recipe.output_item_id)
	var summary_parts: Array[String] = []
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		var tier_name := _tier_option.get_item_text(_tier_option.get_item_index(tier))
		var tier_count: int = counts.get(tier, 0)
		var percent := 100.0 * tier_count / ROLL_COUNT
		summary_parts.append("%s %s %%" % [tier_name, ("%.1f" % percent).replace(".", ",")])
	var summary := (
		"%d Würfe (%s, Juwelier-Level %d): %s"
		% [
			ROLL_COUNT,
			output_item.display_name,
			GameState.save_data.skills.jewelcrafting.level,
			" · ".join(summary_parts)
		]
	)
	print(summary)
	_show_message(summary)


func _on_reset_pity_pressed() -> void:
	var outcome := GameState.debug_reset_quality_pity(Skills.SkillType.JEWELCRAFTING)
	_show_message("Mitleids-Zähler zurückgesetzt." if outcome.is_ok else outcome.message)
	refresh()


func _on_game_changed(_new_state: int) -> void:
	refresh()


func _on_skill_changed(_skill_type: Skills.SkillType) -> void:
	refresh()


func _show_message(message: String) -> void:
	_message_label.text = message
	_message_label.visible = true


func _add_option(parent: Control, node_name: String) -> OptionButton:
	var option := OptionButton.new()
	_name_and_add(parent, option, node_name)
	return option


func _add_button(
	parent: Control, node_name: String, button_text: String, on_pressed: Callable
) -> void:
	var button := Button.new()
	button.text = button_text
	button.theme_type_variation = &"SecondaryButton"
	button.pressed.connect(on_pressed)
	_name_and_add(parent, button, node_name)


func _add_label(parent: Control, node_name: String) -> Label:
	var label := Label.new()
	_name_and_add(parent, label, node_name)
	return label


## Hängt den Knoten ein und macht ihn über `%Name` erreichbar.
func _name_and_add(parent: Control, child: Control, node_name: String) -> void:
	child.name = node_name
	parent.add_child(child)
	child.owner = self
	child.unique_name_in_owner = true


static func _format_thousands(number: int) -> String:
	return "%d.%03d" % [floori(number / 1000.0), number % 1000]
