class_name DevLootSection
extends VBoxContainer
## Der Beute-Teil des Dev-Panels (PRD_Beute_Fortschrittskette 15, F7, nur im Debug-Build):
## Schatz-Goblin sofort, Truhe je Stufe, Eisen geben, Pech-Ausgleich sehen und zurücksetzen,
## Dummy-Dungeon zeigen, Beute-Simulation. Er entscheidet nichts und meldet die Wünsche
## (`DungeonLootDevTools` führt aus). Texte in `DungeonDevConfig`.

signal goblin_requested
signal chest_requested(tier: ChestTier.Tier)
signal iron_requested
signal pity_reset_requested
signal dummy_toggled(is_shown: bool)
signal simulation_requested

@onready var _goblin_button: Button = %GoblinButton
@onready var _chest_buttons: HBoxContainer = %ChestButtons
@onready var _iron_button: Button = %IronButton
@onready var _pity_reset_button: Button = %PityResetButton
@onready var _dummy_check: CheckBox = %DummyCheck
@onready var _simulation_button: Button = %SimulationButton
@onready var _pity_label: Label = %PityLabel


func _ready() -> void:
	_goblin_button.pressed.connect(goblin_requested.emit)
	_iron_button.pressed.connect(iron_requested.emit)
	_pity_reset_button.pressed.connect(pity_reset_requested.emit)
	_dummy_check.toggled.connect(dummy_toggled.emit)
	_simulation_button.pressed.connect(simulation_requested.emit)


## Texte und der Stand des Schalters für den Dummy-Dungeon.
func setup(texts: DungeonDevConfig) -> void:
	_goblin_button.text = texts.goblin_button_text
	_iron_button.text = texts.iron_button_text
	_pity_reset_button.text = texts.pity_reset_text
	_dummy_check.text = texts.dummy_toggle_text
	_dummy_check.set_pressed_no_signal(texts.show_dummy_dungeon)
	_simulation_button.text = texts.simulation_button_text
	for button in _chest_buttons.get_children():
		button.queue_free()
	for tier: ChestTier.Tier in ChestTier.Tier.values():
		var chest_button := Button.new()
		chest_button.text = texts.chest_button_texts[tier]
		chest_button.focus_mode = Control.FOCUS_NONE
		chest_button.pressed.connect(chest_requested.emit.bind(tier))
		_chest_buttons.add_child(chest_button)


## Die Zähler des Pech-Ausgleichs.
func show_pity(text: String) -> void:
	_pity_label.text = text


func get_pity_text() -> String:
	return _pity_label.text
