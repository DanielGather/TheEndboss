extends GutTest

# Neu (PRD Stäbe/Runen/Passivbaum 8, Etappe 8): die Formbilder der Ausrüstung. Jedes
# Ausrüstungsteil, jeder Stab und jede Rune hat ein eigenes Bild, das die ganze Form füllt (88 Pixel
# je Zelle) und leere Zellen der Form frei lässt.

const ICON_CONFIG_PATH: String = "res://src/config/item_icon_config.tres"
## Pixel je Zelle im Bild (doppelte Zellgröße des Rasters).
const CELL_PX: int = 88
## Ab dieser Deckkraft gilt ein Pixel als gezeichnet.
const OPAQUE_ALPHA: float = 0.05

var _content: GameContent
var _icons: ItemIconConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_icons = load(ICON_CONFIG_PATH) as ItemIconConfig


## Ausrüstung mit eigener Form: alles außer Rahmen, Taschen und Stationen.
func _equipment() -> Array[GridEquipmentItemDef]:
	var equipment: Array[GridEquipmentItemDef] = []
	for item in _content.items:
		var grid_item := item as GridEquipmentItemDef
		if grid_item == null or grid_item.frame != null:
			continue
		if item is BagItemDef or item is StationItemDef:
			continue
		equipment.append(grid_item)
	return equipment


## Anteil der gezeichneten Pixel in dieser Zelle des Bilds (0 bis 1).
func _opaque_share(image: Image, cell: Vector2i) -> float:
	var opaque := 0
	for y in CELL_PX:
		for x in CELL_PX:
			if image.get_pixel(cell.x * CELL_PX + x, cell.y * CELL_PX + y).a > OPAQUE_ALPHA:
				opaque += 1
	return float(opaque) / (CELL_PX * CELL_PX)


func test_the_icon_config_is_valid_with_the_art() -> void:
	assert_eq(_icons.validate(), [] as Array[String])
	assert_not_null(_icons.equipment_art)


func test_there_are_28_pieces_of_equipment_and_8_staffs() -> void:
	var staffs := 0
	for item in _equipment():
		if item is StaffItemDef:
			staffs += 1

	assert_eq(staffs, 8)
	assert_eq(
		_equipment().size() - staffs,
		28,
		"10 Warlock-, 8 Deathknight-, die 8 neutralen Teile und zwei Unikate"
	)


func test_every_piece_of_equipment_has_its_own_picture_in_the_size_of_its_shape() -> void:
	var seen_refs: Dictionary[String, bool] = {}
	for item in _equipment():
		assert_eq(item.icon_ref, "equip-%s" % item.id, item.id)
		assert_false(seen_refs.has(item.icon_ref), "%s teilt sein Bild" % item.id)
		seen_refs[item.icon_ref] = true
		var icon_def := _icons.get_icon(item.icon_ref)
		assert_not_null(icon_def, item.id)
		if icon_def == null or icon_def.texture == null:
			fail_test("%s hat kein Bild" % item.id)
			continue
		assert_true(icon_def.spans_shape, item.id)
		var bounds := GridGeometry.get_shape_bounds(item.get_shape().get_cells())
		assert_eq(Vector2i(icon_def.texture.get_size()), bounds * CELL_PX, item.id)


func test_every_rune_has_a_picture_of_one_cell() -> void:
	var rune_ids := _content.runes.get_item_ids()

	# 4 Fertigkeits-Runen (seit PRD Kettenblitz/Pulsschlag 5.1 und 5.2 Kettenblitz und Pulsschlag, seit
	# PRD Zauber, Auslöser, Runenwörter 4.1 die Frostlanze) und 24 Unterstützungs-Runen (seit PRD
	# Elemente und Zustände 7 mit den zwei Wechsel-Runen, seit PRD Kettenblitz/Pulsschlag 6 mit den
	# 15 Runen für Kette, Geschosse, Flächen und Tausch) in je 3 Stufen.
	# Seit Etappe 2 der Glutstrahl und die zwei Kanal-Runen, seit Etappe 3 die Glutgeister und die zwei
	# Begleiter-Runen, seit Etappe 4 die Runenmine, Kettenzündung, Sog und Zeitzünder, seit Etappe 11
	# Widerhall, Todesfunke und Überladung.
	assert_eq(rune_ids.size(), 7 + 34 * 3)
	for rune_item_id in rune_ids:
		var icon_def := _icons.get_icon(_content.runes.get_item(rune_item_id).icon_ref)
		assert_not_null(icon_def, rune_item_id)
		if icon_def != null:
			assert_true(icon_def.spans_shape, rune_item_id)
			assert_eq(
				Vector2i(icon_def.texture.get_size()), Vector2i(CELL_PX, CELL_PX), rune_item_id
			)


func test_empty_cells_of_a_shape_stay_transparent() -> void:
	# In Zellen mit "." sind mindestens 98 % der Pixel durchsichtig; in belegten ist gezeichnet.
	var checked_empty_cells := 0
	for item in _equipment():
		var icon_def := _icons.get_icon(item.icon_ref)
		if icon_def == null or icon_def.texture == null:
			continue
		var image := icon_def.texture.get_image()
		var cells := item.get_shape().get_cells()
		var bounds := GridGeometry.get_shape_bounds(cells)
		for y in bounds.y:
			for x in bounds.x:
				var cell := Vector2i(x, y)
				if cells.has(cell):
					assert_gt(_opaque_share(image, cell), 0.02, "%s %s ist leer" % [item.id, cell])
				else:
					checked_empty_cells += 1
					assert_lte(
						_opaque_share(image, cell), 0.02, "%s %s ist bemalt" % [item.id, cell]
					)
	# Die L-Formen der Stiefel und das T des Knochenzepters.
	assert_gt(checked_empty_cells, 4)


func test_materials_keep_their_small_symbol() -> void:
	for item_id: String in ["raw_ore_copper", "ingot_iron", "essence_small"]:
		var icon_def := _icons.get_icon(_content.get_item(item_id).icon_ref)
		assert_false(icon_def.spans_shape, item_id)


func test_a_missing_entry_and_a_double_entry_are_named() -> void:
	var config := ItemIconConfig.new()
	var first := ItemIconDef.new()
	first.icon_ref = "a"
	config.icons = [first] as Array[ItemIconDef]
	config.equipment_art = ItemIconConfig.new()
	var double := ItemIconDef.new()
	double.icon_ref = "a"
	config.equipment_art.icons = [double] as Array[ItemIconDef]

	assert_eq(
		config.validate(), ['icon_ref "a" steht in icons und in equipment_art.'] as Array[String]
	)
	assert_eq(config.get_icon("a"), first, "der eigene Eintrag gewinnt")
