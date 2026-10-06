class_name LevelUpCard
extends MarginContainer
## Eine Karte der Level-up-Auswahl (ein `<button className="dungeon-level-up__choice">` in
## LevelUpOverlay.tsx in TheIdle): Name, Stärke und Beschreibung eines Upgrades aus der Config. Die
## ganze Karte ist ein Knopf (`%Frame`, fokussierbar: Pfeiltasten und Enter wie die Maus); der
## Inhalt liegt darüber und fängt keine Klicks. Sie entscheidet nichts, sie meldet die Wahl.

## Der Spieler hat dieses Upgrade gewählt (Klick oder Enter).
signal chosen(option_id: String)

var _option_id: String = ""

@onready var _frame: Button = %Frame
@onready var _name_label: Label = %NameLabel
@onready var _strength_label: Label = %StrengthLabel
@onready var _description_label: Label = %DescriptionLabel


func _ready() -> void:
	_frame.pressed.connect(_on_frame_pressed)


## Zeigt diese Option; die Stärke kommt aus ihrem Effekt (`describe_strength`).
func show_option(
	option: AbilityUpgradeOption, strength_texts: UpgradeStrengthTexts, min_width_px: int
) -> void:
	_option_id = option.id
	_name_label.text = option.label
	_strength_label.text = option.effect.describe_strength(strength_texts)
	_description_label.text = option.description
	custom_minimum_size.x = min_width_px


func get_option_id() -> String:
	return _option_id


## Der Knopf der Karte (für Fokus und Nachbarn der Tastatur).
func get_button() -> Button:
	return _frame


func _on_frame_pressed() -> void:
	chosen.emit(_option_id)
