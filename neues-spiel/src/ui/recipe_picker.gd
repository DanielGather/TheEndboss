class_name RecipePicker
extends PopupPanel
## Die Rezeptübersicht von Schmiede und Juwelier: ein großes Fenster mit allen Rezepten als Karten,
## nach Gruppen geordnet (je Gruppe eine Überschrift, darunter die Karten, die bei Platzmangel in
## die nächste Zeile umbrechen). Jede Karte zeigt die Form des Stücks, so dass man sieht, wie viele
## Felder es belegt. Ein Klick auf eine Karte wählt das Rezept und schließt das Fenster. Der
## Baustein kennt den Spielstand nicht: Die Station gibt ihm die `RecipeChoice`-Liste.
##
## Tastatur (PRD GUI-Untermenüs 4.6): Beim Öffnen hat das gewählte Rezept den Fokus (sonst die erste
## wählbare Karte), die Pfeiltasten wandern über die wählbaren Karten, die Liste rollt mit, Enter
## wählt.

## Der Spieler hat dieses Rezept gewählt (die Übersicht schließt sich).
signal recipe_chosen(recipe_id: String)

const CardScene = preload("res://src/ui/recipe_card.tscn")

## Maße und Texte.
@export var ui_config: RecipePickerUiConfig

@onready var _title_label: Label = %TitleLabel
@onready var _close_button: Button = %CloseButton
@onready var _groups: VBoxContainer = %Groups


func _ready() -> void:
	_title_label.text = ui_config.picker_title
	_close_button.text = ui_config.close_button_text
	_close_button.pressed.connect(hide)


## Baut die Karten für diese Rezepte neu auf und öffnet die Übersicht in der Mitte des Bildschirms.
## Die Rezepte stehen in der Reihenfolge, in der sie gezeigt werden; wechselt `group_title`,
## beginnt eine neue Gruppe. Die Karte von `selected_recipe_id` bekommt den Fokus.
func open_with(choices: Array[RecipeChoice], selected_recipe_id: String = "") -> void:
	_rebuild(choices)
	var screen_size := Vector2(get_tree().root.get_visible_rect().size)
	popup_centered(Vector2i(screen_size * ui_config.popup_screen_ratio))
	_focus_card.call_deferred(selected_recipe_id)


## Die Karten, die gerade gezeigt werden (zum Prüfen).
func get_cards() -> Array[RecipeCard]:
	var cards: Array[RecipeCard] = []
	for card: RecipeCard in _groups.find_children("*", "RecipeCard", true, false):
		cards.append(card)
	return cards


## Die Überschriften der Gruppen, die gerade gezeigt werden (zum Prüfen).
func get_group_titles() -> Array[String]:
	var titles: Array[String] = []
	for group_child in _groups.get_children():
		if group_child is Label:
			titles.append((group_child as Label).text)
	return titles


func _rebuild(choices: Array[RecipeChoice]) -> void:
	for old_child in _groups.get_children():
		_groups.remove_child(old_child)
		old_child.queue_free()
	var current_group_title := ""
	var current_flow: HFlowContainer = null
	for choice in choices:
		if current_flow == null or choice.group_title != current_group_title:
			current_group_title = choice.group_title
			var heading := Label.new()
			heading.theme_type_variation = &"InventoryDimLabel"
			heading.text = current_group_title.to_upper()
			_groups.add_child(heading)
			current_flow = HFlowContainer.new()
			current_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			current_flow.add_theme_constant_override(&"h_separation", 8)
			current_flow.add_theme_constant_override(&"v_separation", 8)
			_groups.add_child(current_flow)
		var card := CardScene.instantiate() as RecipeCard
		current_flow.add_child(card)
		card.show_choice(choice, ui_config.card_width_px, ui_config.locked_alpha)
		card.chosen.connect(_on_card_chosen)


## Fokus auf die Karte dieses Rezepts, sonst auf die erste wählbare.
func _focus_card(recipe_id: String) -> void:
	if not visible:
		return
	var first_choosable: RecipeCard = null
	for card in get_cards():
		if not card.is_choosable():
			continue
		if card.get_recipe_id() == recipe_id:
			card.grab_focus()
			return
		if first_choosable == null:
			first_choosable = card
	if first_choosable != null:
		first_choosable.grab_focus()


func _on_card_chosen(recipe_id: String) -> void:
	hide()
	recipe_chosen.emit(recipe_id)
