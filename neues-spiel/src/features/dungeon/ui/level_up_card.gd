class_name LevelUpCard
extends MarginContainer
## Eine Karte der Level-up-Auswahl (ein `<button className="dungeon-level-up__choice">` in
## LevelUpOverlay.tsx in TheIdle): Art (neue Fähigkeit, Verbesserung oder nur Werte, farbig
## gekennzeichnet), Name, Stärke und Beschreibung eines Upgrades aus der Config. Die
## ganze Karte ist ein Knopf (`%Frame`, fokussierbar: Pfeiltasten und Enter wie die Maus); der
## Inhalt liegt darüber und fängt keine Klicks. Sie entscheidet nichts, sie meldet die Wahl.

## Der Spieler hat dieses Upgrade gewählt (Klick oder Enter).
signal chosen(option_id: String)

var _option_id: String = ""
var _kind: UpgradeKind.Kind = UpgradeKind.Kind.IMPROVEMENT

@onready var _frame: Button = %Frame
@onready var _kind_badge: PanelContainer = %KindBadge
@onready var _kind_label: Label = %KindLabel
@onready var _name_label: Label = %NameLabel
@onready var _strength_label: Label = %StrengthLabel
@onready var _description_label: Label = %DescriptionLabel
@onready var _picks_label: Label = %PicksLabel


func _ready() -> void:
	_frame.pressed.connect(_on_frame_pressed)


## Zeigt diese Option; die Stärke kommt aus ihrem Effekt (`describe_strength`), die Art ebenfalls
## (`get_kind`), Texte und Farben der Art aus der `ui_config`. `picks_taken` ist, wie oft die
## Option in diesem Lauf schon gewählt wurde (für die Anzeige, wie oft sie noch geht).
func show_option(
	option: AbilityUpgradeOption, ui_config: DungeonUiConfig, picks_taken: int = 0
) -> void:
	_option_id = option.id
	var stack_effect := option.get_effect_for_stack(picks_taken + 1)
	_kind = stack_effect.get_kind()
	var kind_color := ui_config.get_kind_color(_kind)
	_name_label.text = option.label
	_strength_label.text = stack_effect.describe_strength(ui_config.strength_texts)
	_strength_label.add_theme_color_override(&"font_color", kind_color)
	_description_label.text = option.description
	_picks_label.text = ui_config.get_picks_text(option, picks_taken)
	_kind_label.text = ui_config.get_kind_text(_kind)
	_kind_label.add_theme_color_override(&"font_color", ui_config.upgrade_kind_badge_text_color)
	_kind_badge.add_theme_stylebox_override(&"panel", _build_badge_style(kind_color))
	_tint_frame(kind_color)
	custom_minimum_size.x = ui_config.level_up_card_min_width_px


## Die Art der gezeigten Option.
func get_kind() -> UpgradeKind.Kind:
	return _kind


func get_option_id() -> String:
	return _option_id


## Der Knopf der Karte (für Fokus und Nachbarn der Tastatur).
func get_button() -> Button:
	return _frame


## Das Kennzeichen: ein Streifen in der Farbe der Art über die ganze Breite der Karte.
func _build_badge_style(kind_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = kind_color
	style.set_corner_radius_all(4)
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style


## Der Rahmen der Karte nimmt die Farbe der Art an: ruhig dünn, beim Darüberfahren dicker.
func _tint_frame(kind_color: Color) -> void:
	for state: StringName in [&"normal", &"hover", &"hover_pressed", &"pressed"]:
		var tinted := _frame.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		tinted.border_color = kind_color
		tinted.set_border_width_all(2 if state == &"normal" else 4)
		_frame.add_theme_stylebox_override(state, tinted)


func _on_frame_pressed() -> void:
	chosen.emit(_option_id)
