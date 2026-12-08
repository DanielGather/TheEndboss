class_name WaypointOverlay
extends Control
## Das Fenster einer Wegmarke (PRD Karten, Builds und Entwicklungen 10.1): ein eigener Rahmen in der
## Akzentfarbe der `WaypointConfig` mit Schein, darüber Level und Titel, darin die Optionen als
## Level-up-Karten (`LevelUpCard`, je Option in ihrer Akzentfarbe). Ablehnen, Neu-Würfeln und
## Verbannen gibt es nicht. Die Folgeschritte der Pakte (Opfer, Erzwungene Verschmelzung,
## Zauberbund) zeigt dasselbe Fenster mit neuer Aufforderung und neuen Karten.
##
## Bedienung wie beim Level-up: Maus, `ui_left`/`ui_right`, `ui_accept`, Zifferntasten
## (`level_up_choice_1` ...); die erste Karte hat den Fokus, direkt nach dem Erscheinen sind die
## Karten kurz gesperrt (`level_up_input_lock_ms`). Es entscheidet nichts: Es meldet die Wahl
## (`option_chosen`), `DungeonWaypoints` führt sie aus.

## Der Spieler hat diese Option (oder Karte des Folgeschritts) gewählt.
signal option_chosen(option_id: String)

## Texte, Farben und Rahmen der Wegmarke.
@export var config: WaypointConfig
## Texte und Maße der Karten (wie beim Level-up).
@export var ui_config: DungeonUiConfig
## Die Szene einer Karte.
@export var card_scene: PackedScene
## Farben der Seltenheiten.
@export var upgrade_pool: UpgradePoolConfig

var _lock_remaining_ms: float = 0.0

@onready var _margin: MarginContainer = %Margin
@onready var _frame: PanelContainer = %Frame
@onready var _kicker_label: Label = %KickerLabel
@onready var _title_label: Label = %TitleLabel
@onready var _prompt_label: Label = %PromptLabel
@onready var _card_margin: MarginContainer = %CardMargin
@onready var _cards: GridContainer = %Cards
@onready var _hint_label: Label = %HintLabel


func _ready() -> void:
	visible = false
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		_margin.add_theme_constant_override(side, ui_config.level_up_screen_margin_px)
	_cards.add_theme_constant_override(&"h_separation", ui_config.level_up_card_gap_px)
	_cards.add_theme_constant_override(&"v_separation", ui_config.level_up_card_gap_px)
	# Rand im Bildlauf, damit der Fokus-Rahmen der Karten nicht abgeschnitten wird.
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		_card_margin.add_theme_constant_override(side, ui_config.level_up_card_gap_px / 2)
	_frame.add_theme_stylebox_override(&"panel", _build_frame_style())
	_kicker_label.add_theme_color_override(&"font_color", config.accent_color)


func _process(delta: float) -> void:
	advance(delta * 1000.0)


## Die Eingabesperre läuft ab (das Delta in Millisekunden); danach hat die erste Karte den Fokus.
func advance(delta_ms: float) -> void:
	if _lock_remaining_ms <= 0.0:
		return
	_lock_remaining_ms = maxf(0.0, _lock_remaining_ms - delta_ms)
	if _lock_remaining_ms <= 0.0:
		_unlock_cards()


## Wie lange die Karten noch gesperrt sind, in Millisekunden.
func get_lock_remaining_ms() -> float:
	return _lock_remaining_ms


## Zifferntasten wählen die Karte mit dieser Nummer, sobald die Sperre vorbei ist.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or _lock_remaining_ms > 0.0:
		return
	var cards := get_cards()
	for card_index in cards.size():
		var action := _choice_action(card_index + 1)
		# Zifferntasten gibt es nicht für jede Karte (Opfer mit vielen Karten).
		if not InputMap.has_action(action):
			return
		if event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			_on_card_chosen(cards[card_index].get_option_id())
			return


## Zeigt einen Schritt der Wegmarke: Level, Titel, Aufforderung und je Option eine Karte;
## `pick_counts` (Option-ID → wie oft gewählt) zeigt bei den Karten eines Folgeschritts ihre
## Stufe. Beim ersten Schritt (Fenster war zu) erklingt der Ton der Wegmarke. Ohne Pause
## (`pauses_world` falsch) liefe das Fenster sonst nicht (`PROCESS_MODE_WHEN_PAUSED`) und nähme
## keine Wahl.
func show_step(
	level: int,
	title: String,
	prompt: String,
	options: Array[AbilityUpgradeOption],
	pauses_world: bool,
	pick_counts: Dictionary[String, int] = {}
) -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED if pauses_world else Node.PROCESS_MODE_ALWAYS
	var is_opening := not visible
	_clear()
	_kicker_label.text = config.kicker_format.format({"level": str(level)})
	_title_label.text = title.to_upper()
	_prompt_label.text = prompt
	# Mehr Karten, als in eine Reihe passen (Opfer), brechen in Reihen um; es lässt sich scrollen.
	_cards.columns = clampi(options.size(), 1, ui_config.level_up_cards_at_full_width)
	for option in options:
		var card := card_scene.instantiate() as LevelUpCard
		_cards.add_child(card)
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.show_option(option, ui_config, pick_counts.get(option.id, 0), upgrade_pool)
		if option is WaypointOption:
			card.show_waypoint((option as WaypointOption).accent_color)
		card.chosen.connect(_on_card_chosen)
	_link_focus()
	_hint_label.text = _build_hint(options.size())
	visible = true
	AudioService.set_paused_ducking(true)
	_lock_remaining_ms = ui_config.level_up_input_lock_ms
	for card in get_cards():
		card.set_locked(_lock_remaining_ms > 0.0)
	if _lock_remaining_ms <= 0.0:
		_unlock_cards()
	if is_opening:
		AudioService.play(SoundEvent.Id.WAYPOINT_OPENED)


func hide_step() -> void:
	visible = false
	AudioService.set_paused_ducking(false)
	_clear()


## Die Aufforderung, die gerade zu sehen ist.
func get_prompt() -> String:
	return _prompt_label.text


## Die Karten, die gerade zu sehen sind, in der Reihenfolge der Auswahl.
func get_cards() -> Array[LevelUpCard]:
	var cards: Array[LevelUpCard] = []
	for child in _cards.get_children():
		cards.append(child as LevelUpCard)
	return cards


func _on_card_chosen(option_id: String) -> void:
	AudioService.play(SoundEvent.Id.UI_POP)
	option_chosen.emit(option_id)


func _unlock_cards() -> void:
	var cards := get_cards()
	for card in cards:
		card.set_locked(false)
	if not cards.is_empty():
		cards[0].get_button().grab_focus()


## Der Rahmen: dunkle Fläche, Rand und Schein in der Akzentfarbe.
func _build_frame_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = config.frame_background_color
	style.border_color = config.accent_color
	style.set_border_width_all(config.frame_border_px)
	style.set_corner_radius_all(config.frame_border_px * 2)
	style.shadow_color = Color(config.accent_color, 0.35)
	style.shadow_size = config.frame_glow_px
	style.set_content_margin_all(ui_config.level_up_card_gap_px)
	return style


## Der Hinweis zur Bedienung mit den Tasten aus der InputMap (Regel 3).
func _choice_action(number: int) -> StringName:
	return StringName("level_up_choice_%d" % number)


func _build_hint(card_count: int) -> String:
	# Zifferntasten gibt es nicht für jede Karte (Opfer mit vielen Karten): bis zur letzten belegten.
	var last_number := maxi(card_count, 1)
	while last_number > 1 and not InputMap.has_action(_choice_action(last_number)):
		last_number -= 1
	var last_action := _choice_action(last_number)
	var numbers := (
		"%s-%s"
		% [
			InputActionText.get_key_text(&"level_up_choice_1"),
			InputActionText.get_key_text(last_action),
		]
	)
	return (
		config
		. hint_format
		. format(
			{
				"previous": InputActionText.get_key_text(&"ui_left"),
				"next": InputActionText.get_key_text(&"ui_right"),
				"accept": InputActionText.get_key_text(&"ui_accept"),
				"numbers": numbers,
			}
		)
	)


## Die Tastatur bleibt bei den Karten (wie im `LevelUpOverlay`): links und rechts der Reihe nach,
## hoch und runter eine Reihe weiter, wenn die Karten umbrechen (der Bildlauf folgt dem Fokus).
func _link_focus() -> void:
	var cards := get_cards()
	var columns := _cards.columns
	for card_index in cards.size():
		var button := cards[card_index].get_button()
		var left_button := cards[maxi(card_index - 1, 0)].get_button()
		var right_button := cards[mini(card_index + 1, cards.size() - 1)].get_button()
		var up_button := cards[card_index - columns if card_index >= columns else card_index]
		var down_index := card_index + columns
		var down_button := cards[down_index if down_index < cards.size() else card_index]
		button.focus_neighbor_left = button.get_path_to(left_button)
		button.focus_neighbor_right = button.get_path_to(right_button)
		button.focus_neighbor_top = button.get_path_to(up_button.get_button())
		button.focus_neighbor_bottom = button.get_path_to(down_button.get_button())
		button.focus_next = button.get_path_to(right_button)
		button.focus_previous = button.get_path_to(left_button)


## `remove_child` vor `queue_free`: Der Klick einer Karte löst das Schließen aus, die Karte liegt
## dabei noch auf dem Stack.
func _clear() -> void:
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
