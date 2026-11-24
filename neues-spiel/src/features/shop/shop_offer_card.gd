class_name ShopOfferCard
extends PanelContainer
## Die Kachel einer Ware im Shop (PRD Gold 4): Symbol, Name, Wirkung, Besitz, Preis und der Knopf
## "Kaufen (400 Gold)". Geht der Kauf nicht, ist der Knopf gesperrt, und der Grund steht darunter.
## Die Kachel liest den `GameState`; den Kauf führt die Seite aus (`buy_requested`).

## Der Spieler will diese Ware kaufen.
signal buy_requested(offer: ShopOfferDef)

## Texte und Maße der Shop-Seite.
@export var ui_config: ShopUiConfig
## Format eines Goldbetrags.
@export var sale_ui_config: SaleUiConfig

var _offer: ShopOfferDef = null

@onready var _item_icon: ItemIcon = %ItemIcon
@onready var _consumable_icon: ConsumableIcon = %ConsumableIcon
@onready var _name_label: Label = %NameLabel
@onready var _owned_label: Label = %OwnedLabel
@onready var _description_label: Label = %DescriptionLabel
@onready var _buy_button: Button = %BuyButton
@onready var _blocked_label: Label = %BlockedLabel


func _ready() -> void:
	custom_minimum_size.x = ui_config.card_width_px
	_item_icon.set_icon_size(ui_config.icon_size_px)
	_buy_button.pressed.connect(func() -> void: buy_requested.emit(_offer))


## Zeigt diese Ware (nach dem Einhängen in den Baum).
func show_offer(offer: ShopOfferDef) -> void:
	_offer = offer
	var game_content := GameState.game_content
	_name_label.text = get_offer_name(offer, ui_config)
	_item_icon.visible = not offer.is_consumable()
	_consumable_icon.visible = offer.is_consumable()
	if offer.is_consumable():
		var consumable := game_content.consumables.get_consumable(offer.consumable_id)
		_consumable_icon.setup(consumable, ui_config.icon_size_px)
		_description_label.text = consumable.describe()
	else:
		var item := game_content.get_item(offer.item_id)
		_item_icon.show_item(item, true)
		_description_label.text = _describe_item(item)
	_buy_button.text = ui_config.buy_button_format.format(
		{"gold": sale_ui_config.format_gold(offer.price)}
	)
	refresh()


## Besitz, Knopf und Grund neu lesen.
func refresh() -> void:
	if _offer == null or not GameState.has_game():
		return
	var owned := ShopPurchase.count_owned(GameState.save_data, _offer, GameState.game_content)
	var template := (
		ui_config.owned_format if _offer.owned_limit == 0 else ui_config.owned_limit_format
	)
	_owned_label.text = template.format({"owned": owned, "limit": _offer.owned_limit})
	var check := GameState.check_purchase(_offer)
	_buy_button.disabled = not check.is_ok
	_blocked_label.text = check.message


## Der Name der Ware, mit Stückzahl, wenn es mehrere sind.
static func get_offer_name(offer: ShopOfferDef, texts: ShopUiConfig) -> String:
	var game_content := GameState.game_content
	var offer_name := game_content.get_display_name(offer.item_id)
	if offer.is_consumable():
		offer_name = game_content.consumables.get_consumable(offer.consumable_id).display_name
	if offer.quantity == 1:
		return offer_name
	return texts.quantity_format.format({"count": offer.quantity, "name": offer_name})


func _describe_item(item: ItemDef) -> String:
	var bag := item as BagItemDef
	if bag == null or bag.container_def == null:
		return item.description
	var inner := bag.container_def.size
	return (
		"%s %s"
		% [item.description, ui_config.bag_format.format({"width": inner.x, "height": inner.y})]
	)
