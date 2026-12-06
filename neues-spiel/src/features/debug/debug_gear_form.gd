class_name DebugGearForm
extends VBoxContainer
## Das Formular „Stück mit Werten“ im Debug-Item-Geber (Item-Umbau Teil 1, Etappe 11): Item,
## Qualität und Sockel wählen, dazu Grundwert und zwei Affixe je mit Tier und Wurf, dann ins Lager.
## Die Auswahl der Affixe kommt aus dem Pool der gewählten Item-Art; ein Stückzahl-Affix hat kein
## Tier, seine Tier-Auswahl ist dann gesperrt. Ob die Wahl gültig ist, entscheidet
## `GameState.add_debug_gear_piece` (`DebugGearPiece.plan`); die Antwort steht gleich unter dem
## Knopf. Nur im Debug-Build: Der Geber, der das Formular anlegt, entfernt sich sonst selbst.

## Meldet das Ergebnis eines Klicks (Erfolg oder Grund), z. B. für Tests.
signal piece_given(message: String)

## Die Bezeichnungen der drei Plätze, in dieser Reihenfolge (Grundwert zuerst).
const PLACE_LABELS: Array[String] = ["Grundwert", "Affix 1", "Affix 2"]

var _item_option := OptionButton.new()
var _quality_option := OptionButton.new()
var _socket_spin := SpinBox.new()
## Je Platz: Affix, Tier und Wurf (in Prozent).
var _affix_options: Array[OptionButton] = []
var _tier_options: Array[OptionButton] = []
var _roll_spins: Array[SpinBox] = []
var _status_label := Label.new()


func _ready() -> void:
	var content := GameState.game_content
	var head_row := HFlowContainer.new()
	_add_labeled(head_row, "Stück mit Werten", _item_option)
	for item in content.items:
		var equipment := item as GridEquipmentItemDef
		if equipment == null or not GearAffixConfig.GEAR_SLOTS.has(equipment.equipment_slot):
			continue
		if GearOrigin.find_for_item(equipment.id, content) == null:
			continue
		_item_option.add_item(equipment.display_name)
		_item_option.set_item_metadata(_item_option.item_count - 1, equipment.id)
	_item_option.item_selected.connect(func(_index: int) -> void: _fill_affix_options())
	_add_labeled(head_row, "Qualität", _quality_option)
	for tier: ItemQuality.Tier in ItemQuality.Tier.values():
		var tier_def := content.quality_config.get_tier_def(tier)
		_quality_option.add_item(
			tier_def.display_name if tier_def != null else ItemQuality.get_key_name(tier), tier
		)
	_socket_spin.max_value = content.socket_config.max_sockets
	_add_labeled(head_row, "Sockel", _socket_spin)
	add_child(head_row)

	for place_label in PLACE_LABELS:
		add_child(_create_place_row(place_label))

	var give_button := Button.new()
	give_button.text = "[Ausrüstung] mit diesen Werten ins Lager"
	give_button.theme_type_variation = &"SecondaryButton"
	give_button.pressed.connect(_on_give_pressed)
	add_child(give_button)
	_status_label.theme_type_variation = &"DimLabel"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.visible = false
	add_child(_status_label)
	_fill_affix_options()


## Wählt ein Item nach ID und füllt die Affixe neu (für Tests und den Start).
func select_item(item_id: String) -> void:
	for item_index in _item_option.item_count:
		if _item_option.get_item_metadata(item_index) == item_id:
			_item_option.select(item_index)
			_fill_affix_options()
			return


## Setzt einen Platz (0 = Grundwert): Affix nach ID, Tier (wird bei Stückzahl-Affixen ignoriert)
## und Wurf in Prozent.
func set_place(place_index: int, affix_id: StringName, tier: int, roll_percent: float) -> void:
	var affix_option := _affix_options[place_index]
	for option_index in affix_option.item_count:
		if affix_option.get_item_metadata(option_index) == affix_id:
			affix_option.select(option_index)
	_update_tier_lock(place_index)
	if not _tier_options[place_index].disabled:
		_tier_options[place_index].select(_tier_options[place_index].get_item_index(tier))
	_roll_spins[place_index].value = roll_percent


## Setzt Qualität und Sockel.
func set_quality_and_sockets(quality: ItemQuality.Tier, socket_count: int) -> void:
	_quality_option.select(_quality_option.get_item_index(quality))
	_socket_spin.value = socket_count


## Gibt das Stück wie ein Klick auf den Knopf.
func give() -> void:
	_on_give_pressed()


func _create_place_row(place_label: String) -> HFlowContainer:
	var row := HFlowContainer.new()
	var affix_option := OptionButton.new()
	var tier_option := OptionButton.new()
	for tier in range(1, GearAffixDef.TIER_COUNT + 1):
		tier_option.add_item("T%d" % tier, tier)
	var roll_spin := SpinBox.new()
	roll_spin.max_value = 100.0
	roll_spin.value = 50.0
	roll_spin.suffix = "%"
	var place_index := _affix_options.size()
	affix_option.item_selected.connect(func(_index: int) -> void: _update_tier_lock(place_index))
	_add_labeled(row, place_label, affix_option)
	_add_labeled(row, "Tier", tier_option)
	_add_labeled(row, "Wurf", roll_spin)
	_affix_options.append(affix_option)
	_tier_options.append(tier_option)
	_roll_spins.append(roll_spin)
	return row


func _add_labeled(row: Container, caption: String, field: Control) -> void:
	var caption_label := Label.new()
	caption_label.text = caption
	row.add_child(caption_label)
	row.add_child(field)


## Füllt die Affix-Auswahl aus dem Pool des gewählten Items: Platz 0 die Grundwerte, die anderen die
## Affixe, vorbelegt mit verschiedenen Einträgen.
func _fill_affix_options() -> void:
	var content := GameState.game_content
	var pool: GearAffixPoolDef = null
	if _item_option.item_count > 0:
		var equipment := (
			content.get_item(_item_option.get_selected_metadata()) as GridEquipmentItemDef
		)
		pool = content.gear_affixes.get_pool(equipment.equipment_slot)
	for place_index in _affix_options.size():
		var affix_option := _affix_options[place_index]
		affix_option.clear()
		if pool == null:
			continue
		var entries := pool.base_values if place_index == 0 else pool.affixes
		for entry in entries:
			var affix := content.gear_affixes.get_affix(entry.affix_id)
			affix_option.add_item(affix.display_name if affix != null else String(entry.affix_id))
			affix_option.set_item_metadata(affix_option.item_count - 1, entry.affix_id)
		if place_index > 0 and affix_option.item_count > place_index:
			affix_option.select(place_index)
		_update_tier_lock(place_index)


## Ein Stückzahl-Affix hat kein Tier: Dann ist die Tier-Auswahl gesperrt.
func _update_tier_lock(place_index: int) -> void:
	var affix_option := _affix_options[place_index]
	var affix: GearAffixDef = null
	if affix_option.item_count > 0:
		affix = GameState.game_content.gear_affixes.get_affix(affix_option.get_selected_metadata())
	_tier_options[place_index].disabled = affix != null and not affix.has_tiers()


func _read_place(place_index: int) -> RolledAffix:
	var affix_id: StringName = _affix_options[place_index].get_selected_metadata()
	if _tier_options[place_index].disabled:
		return RolledAffix.create(affix_id, RolledAffix.NO_TIER, 0.0)
	return RolledAffix.create(
		affix_id,
		_tier_options[place_index].get_selected_id(),
		_roll_spins[place_index].value / 100.0
	)


func _on_give_pressed() -> void:
	if _item_option.item_count == 0:
		return
	var item_id: String = _item_option.get_selected_metadata()
	var affixes: Array[RolledAffix] = []
	for place_index in range(1, _affix_options.size()):
		affixes.append(_read_place(place_index))
	var outcome := GameState.add_debug_gear_piece(
		item_id,
		_quality_option.get_selected_id() as ItemQuality.Tier,
		_read_place(0),
		affixes,
		int(_socket_spin.value)
	)
	_status_label.text = (
		"%s mit diesen Werten ins Lager gelegt." % _item_option.get_item_text(_item_option.selected)
		if outcome.is_ok
		else outcome.message
	)
	_status_label.visible = true
	piece_given.emit(_status_label.text)
