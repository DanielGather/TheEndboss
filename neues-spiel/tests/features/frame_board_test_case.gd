class_name FrameBoardTestCase
extends ItemGridBoardTestCase
## Gemeinsame Hilfen der Tests von Rahmen im Raster (`ItemGridBoard`).
# Neu, ohne TS-Vorlage (PRD Juwelier 9.1 bis 9.3 und 13): Rahmen im Raster. Erwartet (von Hand aus
# den Configs): Der Kupferne Keilrahmen hat 9 Bonusfelder (Spalte, Zeile): (1,1) (2,1) (3,1) /
# (1,2) (2,2) (3,2) (4,2) / (2,3) (3,3). Beide Keilrahmen haben den Typ Leben
# (PRD_Rahmen_Umrandung): +25 % Leben für Items in der Fläche, weitere +10 % bei voller Fläche.
# gear_head (2x2; hat-1 würfelt `SaveFixture.hat_values`, 9 Leben) bei (1,1) belegt 4 Bonusfelder:
# "4 / 9", +25 %, also 9 * 1,25 = 11,25 Leben; im vollen Rahmen +35 %: 9 * 1,35 = 12,15 Leben.
# Voller Rahmen: gear_head bei (1,1), gear_shoulders (3x1) einmal gedreht bei (3,1) auf den Feldern
# (3,1) (3,2) (3,3), warlock_ring bei (4,2) und warlock_necklace bei (2,3): zusammen 4+3+1+1 = 9.
# Die Rahmenfarbe, die Dämpfung im Lager und die Texte stehen in `FrameUiConfig`.

const FRAME_UI_CONFIG_PATH: String = "res://src/config/frame_ui_config.tres"
const FRAME: String = "frame-1"
const STORAGE_FRAME: String = "frame-2"
const STORAGE_HAT: String = "hat-2"

var frame_ui_config: FrameUiConfig


func before_all() -> void:
	super.before_all()
	frame_ui_config = load(FRAME_UI_CONFIG_PATH) as FrameUiConfig


func _frame_entry() -> GridItemEntry:
	return GridItemEntry.create(FRAME, "copper_wedge_frame", 0, 0, 0)


func _start_with(active: Array[GridItemEntry], storage: Array[GridItemEntry]) -> void:
	var base := new_character_with_inventory({})
	var life_types: Dictionary[String, String] = {FRAME: "leben", STORAGE_FRAME: "leben"}
	var save_data := base.with_active_grid(active).with_storage_grid(storage).with_meta_progression(
		base.meta_progression.with_frame_types(life_types)
	)
	if find_entry(active, HAT) != null:
		save_data = SaveFixture.with_affixes(save_data, HAT, SaveFixture.hat_values())
	start_game_with(save_data)


func _start_with_hat_in_the_frame() -> void:
	_start_with(
		[_frame_entry(), GridItemEntry.create(HAT, "gear_head", 1, 1, 0)] as Array[GridItemEntry],
		[GridItemEntry.create(STORAGE_FRAME, "copper_wedge_frame", 0, 0, 0)] as Array[GridItemEntry]
	)


func _start_with_the_frame_full() -> void:
	_start_with(
		(
			[
				_frame_entry(),
				GridItemEntry.create(HAT, "gear_head", 1, 1, 0),
				GridItemEntry.create(SHOULDERS, "gear_shoulders", 3, 1, 1),
				GridItemEntry.create("ring-1", "warlock_ring", 4, 2, 0),
				GridItemEntry.create("neck-1", "warlock_necklace", 2, 3, 0),
			]
			as Array[GridItemEntry]
		),
		[] as Array[GridItemEntry]
	)


func _start_with_a_free_frame_and_items_in_the_storage() -> void:
	_start_with(
		[] as Array[GridItemEntry],
		(
			[
				GridItemEntry.create(STORAGE_FRAME, "copper_wedge_frame", 0, 0, 0),
				GridItemEntry.create(STORAGE_HAT, "gear_head", 0, 6, 0),
			]
			as Array[GridItemEntry]
		)
	)


func _start_with_a_frame_and_a_hat_in_the_storage() -> void:
	_start_with(
		[_frame_entry()] as Array[GridItemEntry],
		[GridItemEntry.create(STORAGE_HAT, "gear_head", 0, 6, 0)] as Array[GridItemEntry]
	)


func _tooltip_text(view: GridItemView) -> String:
	var tooltip := view._make_custom_tooltip("") as ItemTooltip
	add_child_autofree(tooltip)
	var texts: Array[String] = []
	for label: Label in tooltip.find_children("*", "Label", true, false):
		texts.append(label.text)
	return "\n".join(texts)
