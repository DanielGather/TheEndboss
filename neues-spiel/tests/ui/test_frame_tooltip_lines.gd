extends GutTest

# Neu (PRD Elemente und Zustände 8, Etappe 5): Der Infokasten eines Rahmens vom Typ Weite oder
# Nachwirkung nennt den Bonus je belegtem Feld statt "für Items in der Fläche", ein Item darin den
# Bonus, den der ganze Rahmen gerade gibt. Formate aus frame_ui_config.tres, Werte aus
# frame_types.tres (Weite 2,5 % je Feld; 4 Felder belegt = 10 %).

const TYPES_PATH: String = "res://src/config/frames/frame_types.tres"
const UI_PATH: String = "res://src/config/frame_ui_config.tres"
const WEDGE_PATH: String = "res://src/config/items/copper_wedge_frame.tres"

var _types: FrameTypeConfig
var _ui: FrameUiConfig


func before_all() -> void:
	_types = load(TYPES_PATH) as FrameTypeConfig
	_ui = load(UI_PATH) as FrameUiConfig


func test_a_weite_frame_names_its_bonus_per_cell() -> void:
	var shape := (load(WEDGE_PATH) as GridEquipmentItemDef).shape

	var lines := FrameTooltipLines.for_frame(_types.get_type("weite"), shape, null, _types, _ui)

	assert_eq(
		lines[2],
		_ui.tooltip_type_flat_format.format({"stats": "Wirkungsbereich", "percent": "2,5"})
	)
	assert_eq(lines[3], _ui.tooltip_complete_flat_format.format({"percent": "10"}))


func test_a_normal_frame_keeps_its_lines() -> void:
	var shape := (load(WEDGE_PATH) as GridEquipmentItemDef).shape

	var lines := FrameTooltipLines.for_frame(_types.get_type("leben"), shape, null, _types, _ui)

	assert_eq(lines[2], _ui.tooltip_type_bonus_format.format({"stats": "Leben", "percent": "25"}))
	assert_eq(lines[3], _ui.tooltip_complete_bonus_format.format({"percent": "10"}))


func test_an_item_in_a_weite_frame_shows_what_the_frame_gives() -> void:
	var status := FrameStatus.create("frame-1", 9, _types.get_type("weite"))
	status.filled_count = 4

	var line := FrameTooltipLines.for_item_in_frame("Keilrahmen", status, _types, _ui)

	assert_eq(
		line,
		_ui.tooltip_in_frame_format.format(
			{"frame": "Keilrahmen", "type": "Weite", "stats": "Wirkungsbereich", "percent": "10"}
		)
	)


# Neu (PRD Barriere, Schwarzglut und Verderben 4.2, Etappe 1): Schutz gibt eine Zahl (+5 Barriere
# je belegtem Feld), kein Prozent. 4 belegte Felder = 20, volle Fläche (9) = 45 x 1,1 = 49,5.
func test_a_schutz_frame_names_its_barrier_per_cell_as_a_number() -> void:
	var shape := (load(WEDGE_PATH) as GridEquipmentItemDef).shape

	var lines := FrameTooltipLines.for_frame(_types.get_type("schutz"), shape, null, _types, _ui)

	assert_eq(lines[2], "Barriere +5 je belegtes Feld der Fläche")
	assert_eq(lines[3], _ui.tooltip_complete_flat_format.format({"percent": "10"}))


func test_an_item_in_a_schutz_frame_shows_the_barrier_of_the_frame() -> void:
	var status := FrameStatus.create("frame-1", 9, _types.get_type("schutz"))
	status.filled_count = 4

	var line := FrameTooltipLines.for_item_in_frame("Keilrahmen", status, _types, _ui)

	assert_eq(line, "Keilrahmen (Schutz): Barriere +20")
	status.filled_count = 9
	status.is_complete = true
	assert_eq(
		FrameTooltipLines.for_item_in_frame("Keilrahmen", status, _types, _ui),
		"Keilrahmen (Schutz): Barriere +49,5 (voll)"
	)
