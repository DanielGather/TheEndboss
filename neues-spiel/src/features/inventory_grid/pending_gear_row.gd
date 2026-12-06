class_name PendingGearRow
extends HBoxContainer
## Gefundene Ausrüstung, die beim Buchen keinen Platz im Lager hatte (PRD Item-Affixe 4.6): eine
## Zeile „2 gefundene Ausrüstungsteile warten auf Platz im Lager“ mit dem Knopf „Ins Lager legen“.
## Ohne Wartendes unsichtbar. Nichts geht verloren; der Knopf legt so viele ab, wie Platz ist. Nach
## dem Muster von `PendingRelicsRow`.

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
	GameState.grid_changed.connect(refresh)
	GameState.load_state_changed.connect(func(_state: int) -> void: refresh())
	refresh()


func refresh() -> void:
	var count := 0
	if GameState.has_game() and GameState.game_content.gear_affixes != null:
		count = GameState.save_data.meta_progression.gear.pending.size()
	visible = count > 0
	if count == 0:
		return
	var texts := GameState.game_content.gear_affixes
	var pending_format := CountText.pick(count, texts.pending_one_format, texts.pending_format)
	_label.text = pending_format.format({"count": str(count)})
	_button.text = texts.pending_button_text


func get_text() -> String:
	return _label.text if visible else ""


func _on_place_pressed() -> void:
	var outcome := GameState.place_pending_gear()
	AudioService.play(SoundEvent.Id.UI_ITEM_PLACED if outcome.is_ok else SoundEvent.Id.UI_DENY)
