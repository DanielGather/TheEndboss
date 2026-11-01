class_name LevelUpOverlay
extends Control
## Das Level-up-Overlay (LevelUpOverlay.tsx in TheIdle): "Level Up!" über dem abgedunkelten Lauf
## mit einer Karte je angebotenem Upgrade (`LevelUpCard`: Art, Name, Stärke und Beschreibung aus
## der Config), nebeneinander mit Abstand und so hoch, wie der Bildschirm es zulässt. Wie viele es
## sind, entscheidet die Welt mit `LevelUpChoices.select` (`upgrade_choices_per_level_up`); das
## Overlay zeigt, was es bekommt.
##
## Es läuft nur, solange der Baum pausiert (`PROCESS_MODE_WHEN_PAUSED`, in der Szene), denn die Welt
## pausiert beim Level-up (`pause_on_level_up`). Bedienung mit der Maus (Klick auf eine Karte) und
## mit der Tastatur: Die erste Karte hat den Fokus, `ui_left`/`ui_right` wechseln (ohne aus der
## Reihe zu laufen), `ui_accept` wählt. Es entscheidet nichts: Es meldet die Wahl
## (`upgrade_chosen`), die Welt wendet sie an.

## Der Spieler hat dieses Upgrade gewählt.
signal upgrade_chosen(option_id: String)

## Überschrift, Texte, Stärke der Upgrades und Breite der Karten.
@export var ui_config: DungeonUiConfig
## Die Szene einer Karte.
@export var card_scene: PackedScene

@onready var _margin: MarginContainer = %Margin
@onready var _title_label: Label = %TitleLabel
@onready var _prompt_label: Label = %PromptLabel
@onready var _cards: HBoxContainer = %Cards
@onready var _hint_label: Label = %HintLabel


func _ready() -> void:
	visible = false
	_title_label.text = ui_config.level_up_title.to_upper()
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		_margin.add_theme_constant_override(side, ui_config.level_up_screen_margin_px)
	_cards.add_theme_constant_override(&"separation", ui_config.level_up_card_gap_px)
	var keys: Dictionary[String, String] = {
		"previous": InputActionText.get_key_text(&"ui_left"),
		"next": InputActionText.get_key_text(&"ui_right"),
		"accept": InputActionText.get_key_text(&"ui_accept"),
	}
	_hint_label.text = ui_config.level_up_hint_format.format(keys)


## Zeigt je Option eine Karte; `level` ist das erreichte Level, `pick_counts` (Option-ID → wie oft
## in diesem Lauf gewählt) füllt die Anzeige, wie oft eine Option noch geht. Die erste Karte
## bekommt den Fokus.
func show_choices(
	options: Array[AbilityUpgradeOption], level: int, pick_counts: Dictionary[String, int] = {}
) -> void:
	_clear()
	_prompt_label.text = ui_config.level_up_prompt_format.format({"level": str(level)})
	for option in options:
		var card := card_scene.instantiate() as LevelUpCard
		_cards.add_child(card)
		card.show_option(option, ui_config, pick_counts.get(option.id, 0))
		card.chosen.connect(upgrade_chosen.emit)
	_link_focus()
	visible = true
	var cards := get_cards()
	if not cards.is_empty():
		cards[0].get_button().grab_focus()


func hide_choices() -> void:
	visible = false
	_clear()


## Die Karten, die gerade zu sehen sind, in der Reihenfolge der Auswahl.
func get_cards() -> Array[LevelUpCard]:
	var cards: Array[LevelUpCard] = []
	for child in _cards.get_children():
		cards.append(child as LevelUpCard)
	return cards


## Die Tastatur bleibt in der Reihe der Karten: links und rechts der Nachbar (am Rand die Karte
## selbst), oben und unten die Karte selbst. Sonst liefe der Fokus aus dem Overlay heraus.
func _link_focus() -> void:
	var cards := get_cards()
	for card_index in cards.size():
		var button := cards[card_index].get_button()
		var left_button := cards[maxi(card_index - 1, 0)].get_button()
		var right_button := cards[mini(card_index + 1, cards.size() - 1)].get_button()
		button.focus_neighbor_left = button.get_path_to(left_button)
		button.focus_neighbor_right = button.get_path_to(right_button)
		button.focus_neighbor_top = NodePath(".")
		button.focus_neighbor_bottom = NodePath(".")
		button.focus_next = button.get_path_to(right_button)
		button.focus_previous = button.get_path_to(left_button)


## `remove_child` vor `queue_free`: Der Klick einer Karte löst über die Welt das Schließen aus,
## die Karte liegt dabei noch auf dem Stack.
func _clear() -> void:
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
