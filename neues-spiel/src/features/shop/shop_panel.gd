class_name ShopPanel
extends VBoxContainer
## Die Shop-Seite (PRD Gold 4): im Kopf der Goldstand, darunter die Reiter "Kaufen" (eine Kachel je
## Ware), "Verkaufen" (dieselbe Wahl wie beim Massen-Einschmelzen) und "Platz" (Lager und Taschen
## vergrößern). Nach einem Kauf steht da, was er gebracht hat. Die Seite liest nur den
## `GameState` und hält außer dem Reiter nichts.
##
## PRD GUI-Untermenüs P2: Die Waren stehen in Gruppen mit Überschrift (`Group`, aus der Art der
## Ware) nebeneinander im Fluss, jeder Reiter hat seinen Einleitungssatz, Goldstand und
## Enzyklopädie-Knopf stehen in der Kopfzeile, und Karten in einer Zeile sind gleich hoch.
##
## Shop-Umbau (07.12.): Über den Waren steht eine Kategorie-Leiste (`CategoryTabs`, ein Reiter je
## Gruppe mit Waren); sichtbar ist nur die gewählte Gruppe.

## Die Gruppen des Reiters Kaufen, in dieser Reihenfolge.
enum Group { BAGS, RUN, FORGE, SKILLS }

const CardScene = preload("res://src/features/shop/shop_offer_card.tscn")
const SpaceCardScene = preload("res://src/features/shop/space_card.tscn")

## Texte, Farbe und Maße.
@export var ui_config: ShopUiConfig
## Format eines Goldbetrags.
@export var sale_ui_config: SaleUiConfig

@onready var _panel: TitledPanel = %Panel
@onready var _tabs: UiTabs = %Tabs
@onready var _buy_page: VBoxContainer = %BuyPage
@onready var _sell_page: BulkSalvageContent = %SellPage
@onready var _space_page: VBoxContainer = %SpacePage
@onready var _spaces: HFlowContainer = %Spaces
@onready var _intro_label: Label = %IntroLabel
@onready var _groups: Control = %Groups
@onready var _category_tabs: UiTabs = %CategoryTabs
@onready var _message_label: Label = %MessageLabel


func _ready() -> void:
	_panel.title = ui_config.panel_title
	_sell_page.custom_minimum_size.x = ui_config.sell_width_px
	_show_message("")
	_tabs.set_tabs([ui_config.buy_tab, ui_config.sell_tab, ui_config.space_tab] as Array[String])
	_tabs.set_marker_color(ui_config.accent_color)
	_tabs.tab_selected.connect(_show_page)
	_category_tabs.set_marker_color(ui_config.accent_color)
	_category_tabs.tab_selected.connect(_show_category)
	_build_cards()
	_refresh_spaces()
	_show_page(_tabs.get_selected())
	GameState.gold_changed.connect(refresh)
	GameState.grid_changed.connect(refresh)
	GameState.consumables_changed.connect(refresh)
	GameState.load_state_changed.connect(refresh.unbind(1))


func refresh() -> void:
	for card in get_cards():
		card.refresh()
	_refresh_spaces()


## Alle Karten des Reiters Kaufen, Gruppe für Gruppe (auch die der verdeckten Kategorien).
func get_cards() -> Array[ShopOfferCard]:
	var cards: Array[ShopOfferCard] = []
	for group_index in _groups.get_child_count():
		cards.append_array(get_group_cards(group_index))
	return cards


## Die Karten einer Gruppe (Index in der Kategorie-Leiste).
func get_group_cards(group_index: int) -> Array[ShopOfferCard]:
	var cards: Array[ShopOfferCard] = []
	for card in _groups.get_child(group_index).get_children():
		cards.append(card as ShopOfferCard)
	return cards


## Die Namen der Kategorien in der Leiste, von links nach rechts.
func get_group_titles() -> Array[String]:
	var titles: Array[String] = []
	for button in _category_tabs.get_tab_buttons():
		titles.append(button.text)
	return titles


## Die Gruppe einer Ware aus ihrer Art: Tasche, Verbrauchsgut, Rune oder sonst ein Material.
static func get_group(offer: ShopOfferDef, game_content: GameContent) -> Group:
	if offer.is_consumable():
		return Group.RUN
	var item := game_content.get_item(offer.item_id)
	if item is BagItemDef:
		return Group.BAGS
	if item is RuneItemDef or item is TriggerRuneItemDef:
		return Group.SKILLS
	return Group.FORGE


func get_space_cards() -> Array[SpaceCard]:
	var cards: Array[SpaceCard] = []
	for card in _spaces.get_children():
		cards.append(card as SpaceCard)
	return cards


## Die Kacheln der Ausbauten; neu gebaut nur, wenn Taschen dazukamen oder wegfielen (eine Kachel
## darf nicht verschwinden, während ihr Knopf noch sein Signal sendet).
func _refresh_spaces() -> void:
	if not GameState.has_game() or SpaceUpgrade.get_config(GameState.game_content) == null:
		return
	var container_ids := SpaceUpgrade.list_container_ids(
		GameState.save_data, GameState.game_content
	)
	var shown_ids: Array[String] = []
	for card in get_space_cards():
		shown_ids.append(card.container_id)
	if shown_ids == container_ids:
		for card in get_space_cards():
			card.refresh()
		return
	for old_card in get_space_cards():
		_spaces.remove_child(old_card)
		old_card.queue_free()
	for container_id in container_ids:
		var card := SpaceCardScene.instantiate() as SpaceCard
		_spaces.add_child(card)
		card.show_container(container_id)
		card.upgrade_requested.connect(_on_upgrade_requested)


func _build_cards() -> void:
	if GameState.game_content == null or GameState.game_content.shop_config == null:
		return
	var headings: Dictionary[Group, String] = {
		Group.BAGS: ui_config.bags_heading,
		Group.RUN: ui_config.run_heading,
		Group.FORGE: ui_config.forge_heading,
		Group.SKILLS: ui_config.skills_heading,
	}
	var titles: Array[String] = []
	for group: Group in Group.values():
		var offers := GameState.game_content.shop_config.offers.filter(
			func(offer: ShopOfferDef) -> bool:
				return get_group(offer, GameState.game_content) == group
		)
		if offers.is_empty():
			continue
		titles.append(headings[group])
		var cards := _add_group(offers.size())
		for offer: ShopOfferDef in offers:
			var card := CardScene.instantiate() as ShopOfferCard
			cards.add_child(card)
			card.show_offer(offer)
			card.buy_requested.connect(_on_buy_requested)
	_category_tabs.set_tabs(titles)
	_show_category(_category_tabs.get_selected())


## Die Karten einer Gruppe nebeneinander; mehr als `ShopUiConfig.max_cards_per_row` Karten brechen
## in die nächste Zeile um.
func _add_group(card_count: int) -> HFlowContainer:
	var cards := HFlowContainer.new()
	cards.theme_type_variation = &"TileFlow"
	_groups.add_child(cards)
	var columns := mini(card_count, ui_config.max_cards_per_row)
	cards.custom_minimum_size.x = (
		columns * ui_config.card_width_px
		+ (columns - 1) * cards.get_theme_constant(&"h_separation")
	)
	return cards


## Zeigt nur die Gruppe dieser Kategorie.
func _show_category(category_index: int) -> void:
	for group: Control in _groups.get_children():
		group.visible = group.get_index() == category_index


func _show_page(tab_index: int) -> void:
	_buy_page.visible = tab_index == 0
	_sell_page.visible = tab_index == 1
	_space_page.visible = tab_index == 2
	_intro_label.text = [ui_config.buy_intro, ui_config.sell_intro, ui_config.space_intro][tab_index]
	_show_message("")


func _on_upgrade_requested(container_id: String) -> void:
	var outcome := GameState.upgrade_space(container_id)
	AudioService.play(SoundEvent.Id.GOLD_SPENT if outcome.is_ok else SoundEvent.Id.UI_DENY)
	if not outcome.is_ok:
		_show_message(outcome.message)
		return
	_show_message(
		ui_config.space_done_format.format(
			{
				"name": SpaceCard.get_container_name(container_id, ui_config),
				"gold": sale_ui_config.format_gold((outcome as SpaceUpgradePlan).price)
			}
		)
	)


func _on_buy_requested(offer: ShopOfferDef) -> void:
	var outcome := GameState.buy_offer(offer)
	AudioService.play(SoundEvent.Id.GOLD_SPENT if outcome.is_ok else SoundEvent.Id.UI_DENY)
	if not outcome.is_ok:
		_show_message(outcome.message)
		return
	_show_message(
		ui_config.done_format.format(
			{
				"name": ShopOfferCard.get_offer_name(offer, ui_config),
				"gold": sale_ui_config.format_gold(offer.price)
			}
		)
	)


## Die Meldung unter der Kopfzeile; ohne Text nimmt sie keinen Platz weg.
func _show_message(text: String) -> void:
	_message_label.text = text
	_message_label.visible = not text.is_empty()
