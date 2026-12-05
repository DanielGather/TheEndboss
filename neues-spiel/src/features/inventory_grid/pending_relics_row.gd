class_name PendingRelicsRow
extends HBoxContainer
## Gefundene Relikte, die beim Buchen keinen Platz im Lager hatten (PRD_Sockel_Praegen 4.5): eine
## Zeile „2 Relikte warten auf Platz im Lager“ mit dem Knopf „Ins Lager legen“. Ohne wartende
## Relikte unsichtbar. Nichts geht verloren; der Knopf legt so viele ab, wie Platz ist.

var _label: Label = null
var _button: Button = null


func _ready() -> void:
	_label = Label.new()
	_label.theme_type_variation = &"AccentLabel"
	add_child(_label)
	_button = Button.new()
	_button.focus_mode = Control.FOCUS_NONE
	_button.pressed.connect(_on_place_pressed)
	add_child(_button)
	GameState.relics_changed.connect(refresh)
	GameState.load_state_changed.connect(func(_state: int) -> void: refresh())
	refresh()


func refresh() -> void:
	var count := GameState.get_relics().pending.size() if GameState.has_game() else 0
	visible = count > 0
	if count == 0:
		return
	var visual := GameState.game_content.relics.visual
	var pending_format := CountText.pick(count, visual.pending_one_format, visual.pending_format)
	_label.text = pending_format.format({"count": str(count)})
	_button.text = visual.pending_button_text


func get_text() -> String:
	return _label.text if visible else ""


func _on_place_pressed() -> void:
	var outcome := GameState.place_pending_relics()
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED if outcome.is_ok else SoundEvent.Id.UI_DENY)
