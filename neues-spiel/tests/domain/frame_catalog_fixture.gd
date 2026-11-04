class_name FrameCatalogFixture
extends RefCounted
## Der Rahmenkatalog aus PRD_Rahmenkatalog.md als feste Tabelle für die Tests: Name, Gruppe,
## sort_order, Zahl der Rahmen- und Bonusfelder und eine Beispiel-Füllung, die alle Bonusfelder
## belegt. Die Erwartungen stammen aus dem PRD (Übersichtstabelle, Abschnitt 4), nicht aus dem Code.
## Eine Füllung ist eine Liste von [Form, Spalte, Zeile, Vierteldrehungen, gespiegelt]; die Formen
## stehen in `item_shapes()`. Die Lagen sind per Suche gefunden (Rahmen-Raster oben links bei 0, 0).


## Eine Zeile je Rahmen: ID, Name, Gruppe, sort_order, Rahmenfelder, Bonusfelder.
static func catalog() -> Array[Array]:
	return [
		["copper_crystal_frame", "Kristall", FrameDef.CatalogGroup.LARGE, 1, 10, 8],
		["copper_stairs_frame", "Treppe", FrameDef.CatalogGroup.LARGE, 2, 12, 10],
		["copper_lightning_frame", "Blitz", FrameDef.CatalogGroup.LARGE, 3, 12, 9],
		["copper_bar_frame", "Riegel", FrameDef.CatalogGroup.LARGE, 4, 13, 9],
		["copper_pillar_frame", "Säulenrahmen", FrameDef.CatalogGroup.LARGE, 5, 14, 9],
		["copper_setting_frame", "Fassung", FrameDef.CatalogGroup.SMALL, 1, 4, 1],
		["copper_rail_frame", "Schiene", FrameDef.CatalogGroup.SMALL, 2, 6, 2],
		["copper_angle_frame", "Winkel", FrameDef.CatalogGroup.SMALL, 3, 7, 3],
		["copper_octagon_frame", "Achteck", FrameDef.CatalogGroup.SMALL, 4, 8, 4],
		["copper_boot_frame", "Stiefel", FrameDef.CatalogGroup.SMALL, 5, 9, 4],
		["copper_rod_frame", "Stab", FrameDef.CatalogGroup.SMALL, 6, 8, 3],
		["copper_tee_frame", "T-Stück", FrameDef.CatalogGroup.SMALL, 7, 8, 4],
		["copper_zigzag_frame", "Zickzack", FrameDef.CatalogGroup.SMALL, 8, 8, 4],
		["copper_cross_frame", "Kreuz", FrameDef.CatalogGroup.SMALL, 9, 8, 5],
		["copper_double_setting_frame", "Doppelfassung", FrameDef.CatalogGroup.SMALL, 10, 7, 2],
		["copper_triple_setting_frame", "Dreifachfassung", FrameDef.CatalogGroup.MULTI, 1, 10, 3],
		[
			"copper_diagonal_double_setting_frame",
			"Schräge Doppelfassung",
			FrameDef.CatalogGroup.MULTI,
			2,
			6,
			2
		],
		["copper_chest_and_ring_frame", "Brust und Ring", FrameDef.CatalogGroup.MULTI, 3, 11, 5],
	]


## Die Item-Formen der Beispiel-Füllungen (Name -> Form).
static func item_shapes() -> Dictionary[String, ItemShape]:
	var shapes: Dictionary[String, ItemShape] = {
		"chest2x2": ItemShape.from_rows(PackedStringArray(["XX", "XX"])),
		"chest2x3": ItemShape.from_rows(PackedStringArray(["XX", "XX", "XX"])),
		"boot": ItemShape.from_rows(PackedStringArray(["X.", "X.", "XX"])),
		"bar": ItemShape.from_rows(PackedStringArray(["X", "X"])),
		"dot": ItemShape.from_rows(PackedStringArray(["X"])),
	}
	return shapes


## Die Beispiel-Füllung je Rahmen-ID.
static func fillings() -> Dictionary[String, Array]:
	var result: Dictionary[String, Array] = {
		"copper_crystal_frame":
		[
			["boot", 2, 1, 0, false],
			["bar", 1, 2, 0, false],
			["dot", 3, 2, 0, false],
			["dot", 2, 4, 0, false]
		],
		"copper_stairs_frame":
		[
			["chest2x2", 1, 1, 0, false],
			["boot", 3, 2, 0, false],
			["dot", 2, 3, 0, false],
			["dot", 4, 3, 0, false]
		],
		"copper_lightning_frame":
		[
			["boot", 1, 1, 3, true],
			["dot", 2, 2, 0, false],
			["dot", 4, 2, 0, false],
			["dot", 3, 3, 0, false],
			["bar", 4, 3, 1, false]
		],
		"copper_bar_frame":
		[["chest2x3", 1, 1, 1, false], ["bar", 4, 1, 0, false], ["dot", 5, 1, 0, false]],
		"copper_pillar_frame":
		[["chest2x2", 1, 1, 0, false], ["chest2x2", 4, 1, 0, false], ["dot", 3, 2, 0, false]],
		"copper_setting_frame": [["dot", 1, 1, 0, false]],
		"copper_rail_frame": [["bar", 1, 1, 1, false]],
		"copper_angle_frame": [["bar", 1, 1, 0, false], ["dot", 2, 2, 0, false]],
		"copper_octagon_frame": [["chest2x2", 1, 1, 0, false]],
		"copper_boot_frame": [["boot", 1, 1, 0, false]],
		"copper_rod_frame": [["bar", 1, 1, 1, false], ["dot", 3, 1, 0, false]],
		"copper_tee_frame":
		[["bar", 1, 1, 1, false], ["dot", 3, 1, 0, false], ["dot", 2, 2, 0, false]],
		"copper_zigzag_frame": [["bar", 1, 1, 1, false], ["bar", 2, 2, 1, false]],
		"copper_cross_frame":
		[
			["bar", 2, 1, 0, false],
			["dot", 1, 2, 0, false],
			["dot", 3, 2, 0, false],
			["dot", 2, 3, 0, false]
		],
		"copper_double_setting_frame": [["dot", 1, 1, 0, false], ["dot", 3, 1, 0, false]],
		"copper_triple_setting_frame":
		[["dot", 1, 1, 0, false], ["dot", 3, 1, 0, false], ["dot", 5, 1, 0, false]],
		"copper_diagonal_double_setting_frame": [["dot", 1, 1, 0, false], ["dot", 2, 2, 0, false]],
		"copper_chest_and_ring_frame": [["chest2x2", 1, 1, 0, false], ["dot", 4, 1, 0, false]],
	}
	return result
