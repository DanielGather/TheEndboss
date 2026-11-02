class_name LevelUpOverlay
extends Control
## Das Level-up-Overlay (LevelUpOverlay.tsx in TheIdle): "Level Up!" über dem abgedunkelten Lauf
## mit einer Karte je angebotenem Upgrade (`LevelUpCard`: Art, Name, Stärke und Beschreibung aus
## der Config), nebeneinander mit Abstand und so hoch, wie der Bildschirm es zulässt. Wie viele es
## sind, entscheidet die Welt mit dem `UpgradeRoller` (`choices_per_level_up`); das
## Overlay zeigt, was es bekommt.
##
## Es läuft nur, solange der Baum pausiert (`PROCESS_MODE_WHEN_PAUSED`, in der Szene), denn die Welt
## pausiert beim Level-up (`pause_on_level_up`). Bedienung mit der Maus (Klick auf eine Karte) und
## mit der Tastatur: Die erste Karte hat den Fokus, `ui_left`/`ui_right` wechseln (ohne aus der
## Reihe zu laufen), `ui_accept` wählt, die Zifferntasten (`level_up_choice_1` ...) wählen die Karte
## direkt. Direkt nach dem Erscheinen sind die Karten kurz gesperrt (`level_up_input_lock_ms`),
## damit kein Klick im Gefecht versehentlich wählt. Es entscheidet nichts: Es meldet die Wahl
## (`upgrade_chosen`), die Welt wendet sie an.

## Der Spieler hat dieses Upgrade gewählt.
signal upgrade_chosen(option_id: String)

## Überschrift, Texte, Stärke der Upgrades und Breite der Karten.
@export var ui_config: DungeonUiConfig
## Die Szene einer Karte.
@export var card_scene: PackedScene
## Farben der Seltenheiten und der Sound für legendäre Karten.
@export var upgrade_pool: UpgradePoolConfig

var _lock_remaining_ms: float = 0.0

@onready var _margin: MarginContainer = %Margin
@onready var _title_label: Label = %TitleLabel
@onready var _prompt_label: Label = %PromptLabel
@onready var _cards: HBoxContainer = %Cards
@onready var _hint_label: Label = %HintLabel
@onready var _legendary_sound_player: AudioStreamPlayer = %LegendarySoundPlayer


func _ready() -> void:
	visible = false
	_title_label.text = ui_config.level_up_title.to_upper()
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		_margin.add_theme_constant_override(side, ui_config.level_up_screen_margin_px)
	_cards.add_theme_constant_override(&"separation", ui_config.level_up_card_gap_px)


func _process(delta: float) -> void:
	advance(delta * 1000.0)


## Die Eingabesperre läuft ab (das Delta in Millisekunden); danach reagieren die Karten, und die
## erste hat den Fokus.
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
		if event.is_action_pressed(StringName("level_up_choice_%d" % (card_index + 1))):
			get_viewport().set_input_as_handled()
			upgrade_chosen.emit(cards[card_index].get_option_id())
			return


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
		card.show_option(option, ui_config, pick_counts.get(option.id, 0), upgrade_pool)
		card.chosen.connect(upgrade_chosen.emit)
	_link_focus()
	_hint_label.text = _build_hint(options.size())
	visible = true
	_lock_remaining_ms = ui_config.level_up_input_lock_ms
	if _lock_remaining_ms > 0.0:
		for card in get_cards():
			card.set_locked(true)
	else:
		_unlock_cards()
	_play_legendary_sound(options)


func hide_choices() -> void:
	visible = false
	_clear()


## Gibt die Karten frei; die erste hat den Fokus.
func _unlock_cards() -> void:
	var cards := get_cards()
	for card in cards:
		card.set_locked(false)
	if not cards.is_empty():
		cards[0].get_button().grab_focus()


## Der Hinweis zur Bedienung mit den Tasten aus der InputMap (Regel 3).
func _build_hint(card_count: int) -> String:
	var last_action := StringName("level_up_choice_%d" % maxi(card_count, 1))
	var keys: Dictionary[String, String] = {
		"previous": InputActionText.get_key_text(&"ui_left"),
		"next": InputActionText.get_key_text(&"ui_right"),
		"accept": InputActionText.get_key_text(&"ui_accept"),
		"numbers":
		(
			"%s-%s"
			% [
				InputActionText.get_key_text(&"level_up_choice_1"),
				InputActionText.get_key_text(last_action)
			]
		),
	}
	return ui_config.level_up_hint_format.format(keys)


## Eine legendäre Karte oder Verschmelzung kündigt sich mit dem Sound des Pools an (falls gesetzt).
func _play_legendary_sound(options: Array[AbilityUpgradeOption]) -> void:
	if upgrade_pool == null or upgrade_pool.legendary_sound == null:
		return
	for option in options:
		if option.rarity >= UpgradeRarity.Rarity.LEGENDARY:
			_legendary_sound_player.stream = upgrade_pool.legendary_sound
			_legendary_sound_player.play()
			return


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
