class_name BossLootCard
extends PanelContainer
## Eine angebotene Beute (die Karte in BossLootChoice.tsx in TheIdle): Symbol, Name, Ausrüstungsart
## ("Kopf", "Ring"), die Werte als `ItemStatList` und ein Knopf "Auswählen". Der Baustein kennt
## weder `GameState` noch das Angebot: Er zeigt das Item, das er bekommt, und meldet den Klick mit
## `chosen(item_id)`. Ob gewählt werden darf, sagt ihm die Auswahl (`is_enabled`).

## Der Knopf wurde gedrückt: Der Spieler wählt dieses Item.
signal chosen(item_id: String)

## Beschriftung des Knopfes und Größe des Symbols.
@export var ui_config: BossEncounterUiConfig

var _item_id: String = ""

@onready var _icon: ItemIcon = %Icon
@onready var _name_label: Label = %NameLabel
@onready var _slot_label: Label = %SlotLabel
@onready var _stat_list: ItemStatList = %StatList
@onready var _choose_button: Button = %ChooseButton


func _ready() -> void:
	_icon.set_icon_size(ui_config.loot_icon_size_px)
	_choose_button.text = ui_config.choose_button
	_choose_button.pressed.connect(_on_choose_pressed)


## Zeigt dieses Item. `is_enabled` false sperrt den Knopf (während das Item abgeholt wird). Mit
## einer Qualität über Normal (Boss-Stufe) stehen Name mit Stufe, ihre Farbe und die Werte samt
## Zuschlag da, wie das Item ins Lager kommt. `item_affixes` sind die gewürfelten Werte des
## angebotenen Stücks (PRD Item-Affixe 4.7); ihre Charakterwerte stehen in der Liste.
func show_item(
	item: GridEquipmentItemDef,
	is_enabled: bool,
	quality: ItemQuality.Tier = ItemQuality.Tier.NORMAL,
	game_content: GameContent = null,
	item_affixes: ItemAffixes = null
) -> void:
	_item_id = item.id
	_icon.show_item(item)
	_name_label.text = item.display_name
	_name_label.remove_theme_color_override(&"font_color")
	_slot_label.text = EquipmentSlotLabels.get_label(item.equipment_slot)
	var look: QualityLook = null
	if game_content != null:
		look = QualityLook.create(item, quality, "", game_content)
	if look != null:
		_name_label.text = look.name_text
		_name_label.add_theme_color_override(&"font_color", look.color)
	if game_content == null:
		_stat_list.show_stats(item.stats)
	else:
		# Die gewürfelten Charakterwerte des Stücks mal Qualität, wie es ins Lager kommt.
		_stat_list.show_stats(
			CharacterStats.compute_item_stats(
				item.id,
				0,
				game_content,
				null,
				game_content.quality_config.get_stat_factor(quality),
				null,
				item_affixes
			)
		)
	_choose_button.disabled = not is_enabled


func _on_choose_pressed() -> void:
	if _item_id.is_empty():
		return
	chosen.emit(_item_id)
