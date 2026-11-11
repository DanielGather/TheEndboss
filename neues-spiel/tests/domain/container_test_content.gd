class_name ContainerTestContent
extends RefCounted
## Ein kleiner `GameContent` für die Tests der Container, unabhängig von den echten Configs:
## ore (Material, Stapel 50), bar (Material, Stapel 20), hat (Ausrüstung 2x2), shoulders
## (Ausrüstung 3x1), ring (Schmuck 1x1), bag (Tasche 2x2, innen 5x4, nur Material).


static func build() -> GameContent:
	var content := GameContent.new()
	var test_items: Array[ItemDef] = [
		_stackable("ore", 50),
		_stackable("bar", 20),
		_equipment("hat", GridEquipmentItemDef.EquipmentSlot.HEAD, ["XX", "XX"]),
		_equipment("shoulders", GridEquipmentItemDef.EquipmentSlot.SHOULDERS, ["XXX"]),
		_equipment("ring", GridEquipmentItemDef.EquipmentSlot.RING, ["X"]),
		_bag("bag", ["XX", "XX"], build_def(Vector2i(5, 4), [ItemCategory.Kind.MATERIAL])),
	]
	content.items = test_items
	return content


static func build_def(
	size: Vector2i,
	categories: Array[ItemCategory.Kind] = [],
	item_ids: Array[String] = [],
	accepts_bags: bool = false
) -> ContainerDef:
	var def := ContainerDef.new()
	def.size = size
	def.accepted_categories = categories
	def.accepted_item_ids = item_ids
	def.accepts_bags_and_stations = accepts_bags
	return def


static func _stackable(item_id: String, stack_max: int) -> StackableItemDef:
	var item := StackableItemDef.new()
	item.id = item_id
	item.stack_max = stack_max
	return item


static func _equipment(
	item_id: String, slot: GridEquipmentItemDef.EquipmentSlot, rows: Array[String]
) -> GridEquipmentItemDef:
	var item := GridEquipmentItemDef.new()
	item.id = item_id
	item.equipment_slot = slot
	item.shape = ItemShape.from_rows(PackedStringArray(rows))
	return item


static func _bag(item_id: String, rows: Array[String], def: ContainerDef) -> BagItemDef:
	var item := BagItemDef.new()
	item.id = item_id
	item.shape = ItemShape.from_rows(PackedStringArray(rows))
	item.container_def = def
	return item
