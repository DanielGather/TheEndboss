class_name ArtworkEffectSet
extends RefCounted
## Die Kunstwerk-Effekte, die in einem Lauf gelten (PRD Crafting-Qualität 5.1): die Effekte der
## Kunstwerke im übergebenen Raster (das aktive), jeder höchstens einmal ("Gleicher Effekt stapelt
## nicht"), in der Reihenfolge des Pools. Reine Daten (Regel 5): `GameState` baut das Set zu
## Laufbeginn, Dungeon und Boss-Arena bekommen es wie die Endwerte; während eines Laufs ändert es
## sich nicht.

var _effects: Array[ArtworkEffectDef] = []


## Das Set für dieses Raster. `item_artwork_effects` ordnet der Instanz-ID einen Effekt zu;
## Instanzen außerhalb des Rasters und unbekannte Effekt-IDs zählen nicht. `forge_pool` ist der
## Pool der Schmiede (PRD Schmiede-Kunstwerke 2); seine Effekte folgen auf die des Juweliers.
static func from_grid(
	grid: Array[GridItemEntry],
	item_artwork_effects: Dictionary[String, String],
	pool: ArtworkEffectPool,
	forge_pool: ArtworkEffectPool = null
) -> ArtworkEffectSet:
	var present_ids: Dictionary[String, bool] = {}
	for grid_entry in grid:
		if item_artwork_effects.has(grid_entry.instance_id):
			present_ids[item_artwork_effects[grid_entry.instance_id]] = true

	var effect_set := ArtworkEffectSet.new()
	var pool_entries: Array[ArtworkEffectPoolEntry] = pool.entries.duplicate()
	if forge_pool != null:
		pool_entries.append_array(forge_pool.entries)
	for pool_entry in pool_entries:
		if present_ids.has(pool_entry.effect.id):
			effect_set._effects.append(pool_entry.effect)
	return effect_set


func is_empty() -> bool:
	return _effects.is_empty()


func has_effect(effect_id: String) -> bool:
	return get_effect_ids().has(effect_id)


## Die Effekte in der Reihenfolge des Pools.
func get_effects() -> Array[ArtworkEffectDef]:
	return _effects


func get_effect_ids() -> Array[String]:
	var effect_ids: Array[String] = []
	for effect in _effects:
		effect_ids.append(effect.id)
	return effect_ids
