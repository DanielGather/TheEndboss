class_name ShopPanel
extends VBoxContainer
## Die Shop-Seite (PRD Gold 4): im Kopf der Goldstand, darunter die Reiter "Kaufen" (eine Kachel je
## Ware) und "Verkaufen" (dieselbe Wahl wie beim Massen-Einschmelzen). Nach einem Kauf steht da,
## was er gebracht hat. Die Seite liest nur den `GameState` und hält außer dem Reiter nichts.

const CardScene = preload("res://src/features/shop/shop_offer_card.tscn")

## Texte, Farbe und Maße.
@export var ui_config: ShopUiConfig
## Format eines Goldbetrags.
@export var sale_ui_config: SaleUiConfig

@onready var _panel: TitledPanel = %Panel
@onready var _tabs: UiTabs = %Tabs
@onready var _buy_page: VBoxContainer = %BuyPage
@onready var _sell_page: BulkSalvageContent = %SellPage
@onready var _intro_label: Label = %IntroLabel
@onready var _offers: HFlowContainer = %Offers
@onready var _message_label: Label = %MessageLabel


func _ready() -> void:
	_panel.title = ui_config.panel_title
	_intro_label.text = ui_config.buy_intro
	_sell_page.custom_minimum_size.x = ui_config.sell_width_px
	_message_label.text = ""
	_tabs.set_tabs([ui_config.buy_tab, ui_config.sell_tab] as Array[String])
	_tabs.set_marker_color(ui_config.accent_color)
	_tabs.tab_selected.connect(_show_page)
	_build_cards()
	_show_page(_tabs.get_selected())
	GameState.gold_changed.connect(refresh)
	GameState.grid_changed.connect(refresh)
	GameState.consumables_changed.connect(refresh)
	GameState.load_state_changed.connect(refresh.unbind(1))


func refresh() -> void:
	for card in get_cards():
		card.refresh()


func get_cards() -> Array[ShopOfferCard]:
	var cards: Array[ShopOfferCard] = []
	for card in _offers.get_children():
		cards.append(card as ShopOfferCard)
	return cards


func _build_cards() -> void:
	if GameState.game_content == null or GameState.game_content.shop_config == null:
		return
	for offer in GameState.game_content.shop_config.offers:
		var card := CardScene.instantiate() as ShopOfferCard
		_offers.add_child(card)
		card.show_offer(offer)
		card.buy_requested.connect(_on_buy_requested)


func _show_page(tab_index: int) -> void:
	_buy_page.visible = tab_index == 0
	_sell_page.visible = tab_index == 1
	_message_label.text = ""


func _on_buy_requested(offer: ShopOfferDef) -> void:
	var outcome := GameState.buy_offer(offer)
	AudioService.play(SoundEvent.Id.GOLD_SPENT if outcome.is_ok else SoundEvent.Id.UI_DENY)
	if not outcome.is_ok:
		_message_label.text = outcome.message
		return
	_message_label.text = ui_config.done_format.format(
		{
			"name": ShopOfferCard.get_offer_name(offer, ui_config),
			"gold": sale_ui_config.format_gold(offer.price)
		}
	)
