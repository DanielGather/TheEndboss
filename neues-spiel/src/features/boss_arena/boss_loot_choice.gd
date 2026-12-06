class_name BossLootChoice
extends VBoxContainer
## Die Auswahl nach einem Boss-Sieg (`BossLootChoice` in BossLootChoice.tsx in TheIdle): die
## angebotenen Items als Karten (`BossLootCard`), ein Klick wählt eines davon. Der Baustein zeigt
## den Zustand eines `BossLootOffer` und kennt den `GameState` nicht (Regel 10): Er meldet die Wahl
## mit `item_chosen(item_id)`, wer ihn einsetzt (`BossResultScreen`) holt das Item ab und zeigt
## danach den neuen Zustand.
##
## Je Zustand: `CHOOSING` die Karten; `CLAIMING` dieselben Karten, die Knöpfe gesperrt; `FAILED`
## die Karten wieder wählbar, darüber die Meldung der Domain (z. B. "Im Lager ist kein Platz mehr
## für dieses Item.", BOSS_LOOT_NO_STORAGE_SPACE) und ein Hinweis, wie lange die Auswahl offen
## bleibt; `CLAIMED` nur noch, welches Item im Lager liegt.

## Der Spieler hat dieses Item gewählt.
signal item_chosen(item_id: String)

## Texte der Auswahl und Größe der Symbole.
@export var ui_config: BossEncounterUiConfig
## Die Szene einer Karte (`BossLootCard`).
@export var card_scene: PackedScene

@onready var _prompt_label: Label = %PromptLabel
@onready var _cards: HBoxContainer = %Cards
@onready var _claimed_label: Label = %ClaimedLabel
@onready var _error_label: Label = %ErrorLabel
@onready var _note_label: Label = %NoteLabel


func _ready() -> void:
	_prompt_label.text = ui_config.loot_prompt


## Zeigt den Zustand dieses Angebots; die Karten werden jedes Mal neu aufgebaut (die Auswahl hat
## höchstens ein paar Items). Die Items schlägt `game_content` nach.
func show_offer(offer: BossLootOffer, game_content: GameContent) -> void:
	_clear_cards()
	var is_claimed := offer.get_phase() == BossLootOffer.Phase.CLAIMED
	var failure := offer.get_failure()
	_prompt_label.visible = not is_claimed
	_claimed_label.visible = is_claimed
	_error_label.visible = failure != null
	_note_label.visible = failure != null

	if is_claimed:
		_claimed_label.text = (
			ui_config.claimed_format % _get_item_name(offer.get_claimed_item_id(), game_content)
		)
		return
	if failure != null:
		_error_label.text = failure.message
		_note_label.text = ui_config.claim_failed_note
	_build_cards(offer, game_content)


func _build_cards(offer: BossLootOffer, game_content: GameContent) -> void:
	var is_enabled := offer.is_choosable()
	for item_id in offer.offered_item_ids:
		var item := game_content.get_item(item_id) as GridEquipmentItemDef
		if item == null:
			push_error(
				(
					"%s: Beute-Auswahl: %s ist keine Ausrüstung, es gibt keine Karte dafür."
					% [ErrorCodes.GRID_UNKNOWN_ITEM, item_id]
				)
			)
			continue
		var card := card_scene.instantiate() as BossLootCard
		_cards.add_child(card)
		var gear_drop := offer.get_gear(item_id)
		card.show_item(
			item,
			is_enabled,
			offer.get_quality_of(item_id),
			game_content,
			gear_drop.affixes if gear_drop != null else null
		)
		card.chosen.connect(_on_card_chosen)


## `remove_child` vor `queue_free`: Der Klick einer Karte löst das Neuaufbauen aus, die Karte darf
## also nicht mitten in ihrem eigenen Signal freigegeben werden.
func _clear_cards() -> void:
	for card in _cards.get_children():
		_cards.remove_child(card)
		card.queue_free()


## Der Name des Items, sonst seine ID (`?.name ?? itemId` der Referenz).
func _get_item_name(item_id: String, game_content: GameContent) -> String:
	var item := game_content.get_item(item_id)
	return item.display_name if item != null else item_id


func _on_card_chosen(item_id: String) -> void:
	item_chosen.emit(item_id)
