class_name ShopOfferCard
extends PanelContainer
## Die Kachel einer Ware im Shop (PRD Gold 4): Symbol, Name, Wirkung, Besitz und der Knopf
## "Kaufen · 400 Gold". Geht der Kauf nicht, ist der Knopf gesperrt, und statt des Preises steht der
## Grund darin ("Es fehlen 120 Gold"; PRD GUI-Untermenüs P2). Eine Unterstützungs-Rune heißt nach
## ihrer Wirkung, die Stufe steht als Plakette daneben. Die Kachel liest den `GameState`; den Kauf
## führt die Seite aus (`buy_requested`).
##
## Shop-Umbau (07.12.): Die Kachel einer Unterstützungs- oder Auslöser-Rune zeigt keinen Text; was
## sie auf jeder Stufe tut, steht im Infokasten (`ItemTooltip`) beim Darüberfahren.

## Der Spieler will diese Ware kaufen.
signal buy_requested(offer: ShopOfferDef)

## Texte und Maße der Shop-Seite.
@export var ui_config: ShopUiConfig
## Format eines Goldbetrags.
@export var sale_ui_config: SaleUiConfig
## Der Infokasten einer Rune (`ItemTooltip`).
@export var tooltip_scene: PackedScene

var _offer: ShopOfferDef = null
var _item: ItemDef = null
## Die Zeilen des Infokastens einer Rune; leer = kein Infokasten.
var _tooltip_lines: Array[String] = []

@onready var _item_icon: ItemIcon = %ItemIcon
@onready var _consumable_icon: ConsumableIcon = %ConsumableIcon
@onready var _name_label: Label = %NameLabel
@onready var _owned_label: Label = %OwnedLabel
@onready var _description_label: Label = %DescriptionLabel
@onready var _buy_button: Button = %BuyButton
@onready var _level_badge: Label = %LevelBadge


func _ready() -> void:
	custom_minimum_size.x = ui_config.card_width_px
	_item_icon.set_icon_size(ui_config.icon_size_px)
	_buy_button.pressed.connect(func() -> void: buy_requested.emit(_offer))


## Zeigt diese Ware (nach dem Einhängen in den Baum).
func show_offer(offer: ShopOfferDef) -> void:
	_offer = offer
	var game_content := GameState.game_content
	_name_label.text = get_offer_name(offer, ui_config)
	_level_badge.visible = false
	_item = null
	_tooltip_lines = []
	_item_icon.visible = not offer.is_consumable()
	_consumable_icon.visible = offer.is_consumable()
	if offer.is_consumable():
		var consumable := game_content.consumables.get_consumable(offer.consumable_id)
		_consumable_icon.setup(consumable, ui_config.icon_size_px)
		_description_label.text = consumable.describe()
	else:
		_item = game_content.get_item(offer.item_id)
		_item_icon.show_item(_item, true)
		_description_label.text = _describe_item(_item)
		_show_rune_level(_item)
		_tooltip_lines = build_rune_lines(_item, game_content)
	_description_label.visible = _tooltip_lines.is_empty()
	tooltip_text = "" if _tooltip_lines.is_empty() else _name_label.text
	refresh()


## Die Zeilen im Infokasten einer Rune: ihre Art, jede Stufe mit Wirkung und der Hinweis zum
## Verschmelzen (wie im Lager). Leer für alles, was keine Unterstützungs- oder Auslöser-Rune ist.
static func build_rune_lines(item: ItemDef, game_content: GameContent) -> Array[String]:
	var ui := game_content.runes.ui
	if item is TriggerRuneItemDef:
		return RuneTexts.build_trigger_item_lines(item as TriggerRuneItemDef, game_content, ui)
	var rune := item as RuneItemDef
	if rune == null or rune.is_skill_rune():
		return []
	return RuneTexts.build_item_lines(rune, game_content, ui)


func _make_custom_tooltip(_for_text: String) -> Object:
	if _tooltip_lines.is_empty():
		return null
	var tooltip := tooltip_scene.instantiate() as ItemTooltip
	tooltip.show_item(_item, StatBlock.new(), _tooltip_lines)
	return tooltip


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
	_buy_button.text = ui_config.buy_button_format.format(
		{"gold": sale_ui_config.format_gold(_offer.price)}
	)
	if not check.is_ok:
		_buy_button.text = describe_block(check, _offer.price, ui_config, sale_ui_config)


## Der Text im gesperrten Knopf: fehlendes Gold wie ein Preis formatiert ("Es fehlen 1.000 Gold"),
## sonst die Meldung ohne Schlusspunkt.
static func describe_block(
	check: Outcome, price: int, texts: ShopUiConfig, gold_texts: SaleUiConfig
) -> String:
	if check.code == ErrorCodes.SHOP_NOT_ENOUGH_GOLD:
		var missing_gold := price - GameState.get_gold_amount()
		return texts.missing_gold_format.format({"gold": gold_texts.format_gold(missing_gold)})
	return check.message.trim_suffix(".")


## Der Name der Ware, mit Stückzahl, wenn es mehrere sind.
static func get_offer_name(offer: ShopOfferDef, texts: ShopUiConfig) -> String:
	var game_content := GameState.game_content
	var offer_name := game_content.get_display_name(offer.item_id)
	if offer.is_consumable():
		offer_name = game_content.consumables.get_consumable(offer.consumable_id).display_name
	if offer.quantity == 1:
		return offer_name
	return texts.quantity_format.format({"count": offer.quantity, "name": offer_name})


## Eine Unterstützungs- oder Auslöser-Rune heißt nach ihrer Wirkung; die Stufe steht als Plakette
## daneben.
func _show_rune_level(item: ItemDef) -> void:
	if _offer.quantity != 1:
		return
	var rune := item as RuneItemDef
	var trigger := item as TriggerRuneItemDef
	if rune != null and rune.support_rune != null:
		_show_level_badge(rune.support_rune.display_name, rune.level)
	elif trigger != null:
		_show_level_badge(trigger.trigger_rune.display_name, trigger.level)


func _show_level_badge(rune_name: String, level: int) -> void:
	_name_label.text = rune_name
	_level_badge.visible = true
	_level_badge.text = ui_config.level_badge_format.format({"level": level})


func _describe_item(item: ItemDef) -> String:
	var bag := item as BagItemDef
	if bag == null or bag.container_def == null:
		return item.description
	var inner := bag.container_def.size
	return (
		"%s %s"
		% [item.description, ui_config.bag_format.format({"width": inner.x, "height": inner.y})]
	)
