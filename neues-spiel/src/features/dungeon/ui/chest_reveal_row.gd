class_name ChestRevealRow
extends VBoxContainer
## Das Öffnen der Truhen im Ergebnisfenster (PRD_Beute_Fortschrittskette 8.3): oben „Truhen: 2
## eingesammelt, 1 verloren“, darunter die eingesammelten Truhen in einer Reihe (das Original-Bild
## groß, dahinter ein Leuchten in der Farbe der Stufe). Nacheinander wackelt jede Truhe (Gold
## länger), springt auf, und ihr Inhalt erscheint darunter; dann die nächste. `skip` öffnet alle
## übrigen sofort. Nur Darstellung: Die Beute ist schon gebucht (8.4). Ohne Truhen bleibt die Reihe
## weg. Alle Werte aus `ChestRevealConfig`, Farben aus `ChestPickupConfig`.

## Die Szene des Symbols eines Items (für die Inhalte).
@export var item_icon_scene: PackedScene

var _cards: Array[ChestRevealCard] = []
var _reveal: Tween = null

@onready var _summary_label: Label = %SummaryLabel
@onready var _card_row: HBoxContainer = %CardRow
@onready var _skip_hint_label: Label = %SkipHintLabel


## Zeigt die Truhen des Laufs und beginnt das Öffnen. `entry_format` ist das der Beuteliste.
func show_chests(
	chest_log: ChestRunLog, config: ChestConfig, game_content: GameContent, entry_format: String
) -> void:
	_clear()
	visible = not chest_log.collected.is_empty() or chest_log.lost_count > 0
	_summary_label.text = config.reveal.summary_format.format(
		{"collected": str(chest_log.collected.size()), "lost": str(chest_log.lost_count)}
	)
	_skip_hint_label.text = config.reveal.skip_hint_text
	for chest in chest_log.collected:
		var card := ChestRevealCard.new()
		_card_row.add_child(card)
		card.setup(chest, config, game_content, item_icon_scene, entry_format)
		_cards.append(card)
	_skip_hint_label.visible = not _cards.is_empty()
	if not _cards.is_empty():
		_start_reveal(config.reveal)


## Läuft das Öffnen noch?
func is_revealing() -> bool:
	return _reveal != null and _reveal.is_running()


## Öffnet alle übrigen Truhen sofort (Klick oder Leertaste); waren noch welche zu, klingt das
## Öffnen einmal, war Seltenes darin, auch die seltene Beute (und es blitzt).
func skip() -> void:
	if _reveal != null:
		_reveal.kill()
		_reveal = null
	var is_any_closed := false
	var is_any_rare := false
	for card in _cards:
		if not card.is_open() and card.has_rare_content():
			is_any_rare = true
			card.flash_rare_content()
		is_any_closed = is_any_closed or not card.is_open()
		card.open()
	if is_any_closed:
		AudioService.play(SoundEvent.Id.CHEST_OPEN)
	if is_any_rare:
		AudioService.play(SoundEvent.Id.RARE_DROP)
	_skip_hint_label.visible = false


func get_cards() -> Array[ChestRevealCard]:
	return _cards


func _start_reveal(reveal: ChestRevealConfig) -> void:
	_reveal = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for card in _cards:
		card.append_reveal(_reveal, reveal)
		_reveal.tween_interval(reveal.delay_between_s)
	_reveal.tween_callback(skip)


func _clear() -> void:
	skip()
	for card in _cards:
		card.queue_free()
	_cards.clear()
